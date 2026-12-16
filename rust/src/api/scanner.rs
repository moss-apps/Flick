use crate::audio::dsd_engine::format::dsdiff;
use crate::frb_generated::StreamSink;
use dff_meta::DffFile;
use dsf_meta::DsfFile;
use id3::TagLike;
use lofty::config::ParseOptions;
use lofty::file::FileType;
use lofty::picture::{Picture, PictureType};
use lofty::prelude::*;
use lofty::probe::Probe;
use rayon::prelude::*;
use std::collections::{HashMap, HashSet};
use std::path::{Path, PathBuf};
use walkdir::WalkDir;

const SCAN_BATCH_SIZE: usize = 500;

/// How many walked files between progress chunks during the directory walk.
const WALK_PROGRESS_INTERVAL: usize = 500;

#[derive(Debug, Clone)]
pub struct ScanOptions {
    pub filter_non_music_files_and_folders: bool,
    /// Re-read metadata for every file instead of only new/modified ones.
    pub force_full_rescan: bool,
    /// Maximum extraction threads for this scan (admitted by Dart scheduler).
    /// Clamped to 1..=8; never derived from CPU core count.
    pub max_workers: u32,
}

#[derive(Debug, Clone)]
pub struct AudioFileMetadata {
    pub path: String,
    pub title: Option<String>,
    pub artist: Option<String>,
    /// Every artist value present in native multi-value tags, in tag order.
    /// Empty when the container stores a single artist or no tags were read.
    pub artists: Vec<String>,
    pub album: Option<String>,
    pub duration_ms: Option<u64>,
    pub format: String,
    pub last_modified: i64,
    pub bit_depth: Option<u8>,
    pub sample_rate: Option<u32>,
    pub bitrate: Option<u32>,
    pub track_number: Option<u32>,
    pub track_total: Option<u32>,
    pub disc_number: Option<u32>,
    pub disc_total: Option<u32>,
    pub genre: Option<String>,
    pub year: Option<u32>,
    pub file_size: u64,
    /// ReplayGain loudness gain for the track (dB).
    pub replaygain_track_gain: Option<f64>,
    /// ReplayGain track peak (linear, e.g. 0.977125).
    pub replaygain_track_peak: Option<f64>,
    /// ReplayGain loudness gain for the whole album (dB).
    pub replaygain_album_gain: Option<f64>,
    /// ReplayGain album peak (linear).
    pub replaygain_album_peak: Option<f64>,
}

#[derive(Debug, Clone)]
pub struct ScanResult {
    pub new_or_modified: Vec<AudioFileMetadata>,
    pub deleted_paths: Vec<String>,
    pub total_files: u32,
}

#[derive(Debug, Clone)]
pub struct ScanChunk {
    pub new_or_modified: Vec<AudioFileMetadata>,
    pub deleted_paths: Vec<String>,
    pub total_files: u32,
    /// Files walked so far while the directory walk is still running. Zero
    /// once `total_files` is known.
    pub files_walked: u32,
    /// Files fully accounted for: unchanged files plus metadata batches
    /// already streamed. Reaches `total_files` on the final chunk.
    pub files_processed: u32,
    pub is_complete: bool,
}

#[derive(Debug, Clone)]
struct FileScanEntry {
    path: String,
    last_modified: i64,
    file_size: u64,
}

fn is_supported_audio_path(path: &Path) -> bool {
    let ext = path
        .extension()
        .and_then(|s| s.to_str())
        .unwrap_or("")
        .to_ascii_lowercase();

    matches!(
        ext.as_str(),
        "mp3"
            | "flac"
            | "ogg"
            | "oga"
            | "ogx"
            | "opus"
            | "m4a"
            | "wav"
            | "aif"
            | "aiff"
            | "alac"
            | "dsf"
            | "dff"
            | "wv"
    )
}

fn extract_entries_bounded(
    entries: &[FileScanEntry],
    max_workers: u32,
) -> Vec<AudioFileMetadata> {
    let workers = max_workers.clamp(1, 8) as usize;
    if workers <= 1 || entries.len() <= 1 {
        return entries
            .iter()
            .filter_map(extract_text_metadata_only)
            .collect();
    }
    match rayon::ThreadPoolBuilder::new().num_threads(workers).build() {
        Ok(pool) => pool.install(|| {
            entries
                .par_iter()
                .filter_map(extract_text_metadata_only)
                .collect()
        }),
        Err(err) => {
            log::warn!("scanner: failed to create extraction pool: {}", err);
            entries
                .iter()
                .filter_map(extract_text_metadata_only)
                .collect()
        }
    }
}

pub fn scan_root_dir(
    root_path: String,
    known_files: HashMap<String, i64>,
    scan_options: ScanOptions,
) -> ScanResult {
    let (files_on_disk, walk_complete) =
        collect_scan_file_entries_with_status(&root_path, &scan_options);
    let total_files = files_on_disk.len() as u32;
    let (to_process, mut deleted_paths, _) = classify_scan_work(
        files_on_disk,
        &known_files,
        scan_options.force_full_rescan,
    );
    if !walk_complete {
        deleted_paths.clear();
    }

    let new_or_modified =
        extract_entries_bounded(&to_process, scan_options.max_workers);

    ScanResult {
        new_or_modified,
        deleted_paths,
        total_files,
    }
}

pub async fn scan_music_library(
    root_path: String,
    known_files: HashMap<String, i64>,
    scan_options: ScanOptions,
    sink: StreamSink<ScanChunk>,
) -> anyhow::Result<()> {
    let aborted = std::cell::Cell::new(false);
    let (files_on_disk, walk_complete) = collect_scan_file_entries_with_progress(
        &root_path,
        &scan_options,
        |walked| {
            let ok = sink
                .add(ScanChunk {
                    new_or_modified: Vec::new(),
                    deleted_paths: Vec::new(),
                    total_files: 0,
                    files_walked: walked as u32,
                    files_processed: 0,
                    is_complete: false,
                })
                .is_ok();
            if !ok {
                aborted.set(true);
            }
            ok
        },
    );

    // The stream was cancelled mid-walk (Dart stopped consuming); bail without
    // classifying or sending more chunks.
    if aborted.get() {
        return Ok(());
    }

    let total_files = files_on_disk.len() as u32;
    let (to_process, mut deleted_paths, _) = classify_scan_work(
        files_on_disk,
        &known_files,
        scan_options.force_full_rescan,
    );
    if !walk_complete {
        // A partially readable tree is not authoritative: never report
        // deletions that might just be hidden behind a walk/stat error.
        deleted_paths.clear();
    }

    // Everything that is not in to_process is already settled: unchanged files
    // plus deletions. Reporting them up front keeps the bar honest on rescans
    // where almost nothing needs re-reading.
    let mut files_processed = total_files - to_process.len() as u32;

    sink.add(ScanChunk {
        new_or_modified: Vec::new(),
        deleted_paths,
        total_files,
        files_walked: 0,
        files_processed,
        is_complete: false,
    })
    .map_err(|err| anyhow::anyhow!(err.to_string()))?;

    for chunk in to_process.chunks(SCAN_BATCH_SIZE) {
        let new_or_modified =
            extract_entries_bounded(chunk, scan_options.max_workers);

        files_processed += chunk.len() as u32;

        if new_or_modified.is_empty() {
            continue;
        }

        sink.add(ScanChunk {
            new_or_modified,
            deleted_paths: Vec::new(),
            total_files,
            files_walked: 0,
            files_processed,
            is_complete: false,
        })
        .map_err(|err| anyhow::anyhow!(err.to_string()))?;
    }

    sink.add(ScanChunk {
        new_or_modified: Vec::new(),
        deleted_paths: Vec::new(),
        total_files,
        files_walked: 0,
        files_processed: total_files,
        // Only an authoritative walk completes a scan that may remove rows.
        is_complete: walk_complete,
    })
    .map_err(|err| anyhow::anyhow!(err.to_string()))?;

    Ok(())
}

pub fn discover_playlist_files(root_path: String, scan_options: ScanOptions) -> Vec<String> {
    collect_playlist_file_entries(&root_path, &scan_options)
        .into_iter()
        .map(|entry| entry.path)
        .collect()
}

pub fn check_deleted_paths(
    root_path: String,
    known_files: HashMap<String, i64>,
    scan_options: ScanOptions,
) -> Vec<String> {
    let (files_on_disk, walk_complete) =
        collect_scan_file_entries_with_status(&root_path, &scan_options);
    if !walk_complete {
        return Vec::new();
    }
    let (_, deleted_paths, _) = classify_scan_work(
        files_on_disk,
        &known_files,
        scan_options.force_full_rescan,
    );
    deleted_paths
}

/// Extract metadata for a single file on demand (used by the Dart metadata
/// fallback for formats MediaMetadataRetriever cannot decode). Returns None
/// when the file cannot be read or parsed.
pub fn extract_file_metadata(path: String) -> Option<AudioFileMetadata> {
    let p = PathBuf::from(&path);
    let metadata = std::fs::metadata(&p).ok()?;
    let last_modified = metadata
        .modified()
        .ok()
        .and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok())
        .map(|d| d.as_millis() as i64)
        .unwrap_or(0);

    extract_text_metadata_only(&FileScanEntry {
        path,
        last_modified,
        file_size: metadata.len(),
    })
}

pub fn extract_embedded_artwork(path: String) -> Option<Vec<u8>> {
    let p = PathBuf::from(&path);
    let ext = p
        .extension()
        .and_then(|s| s.to_str())
        .unwrap_or("")
        .to_ascii_lowercase();

    match ext.as_str() {
        "dsf" => extract_dsf_artwork(&p),
        "dff" => extract_dff_artwork(&p),
        _ => extract_lofty_artwork(&p),
    }
}

/// Artist/performer portrait pictures, strongest first. Album covers are
/// deliberately excluded: they belong to the album-artwork path.
const ARTIST_PICTURE_PRIORITY: [PictureType; 3] = [
    PictureType::LeadArtist,
    PictureType::Artist,
    PictureType::Band,
];

fn artist_picture_rank(kind: PictureType) -> Option<usize> {
    ARTIST_PICTURE_PRIORITY
        .iter()
        .position(|wanted| *wanted == kind)
}

fn pick_artist_picture<'a>(pictures: impl Iterator<Item = &'a Picture>) -> Option<&'a Picture> {
    let mut best: Option<(usize, &Picture)> = None;
    for picture in pictures {
        let Some(rank) = artist_picture_rank(picture.pic_type()) else {
            continue;
        };
        if best.map_or(true, |(best_rank, _)| rank < best_rank) {
            best = Some((rank, picture));
            if rank == 0 {
                break;
            }
        }
    }
    best.map(|(_, picture)| picture)
}

fn pick_artist_id3_picture(tag: &id3::Tag) -> Option<&id3::frame::Picture> {
    use id3::frame::PictureType as Id3PictureType;
    const PRIORITY: [Id3PictureType; 3] = [
        Id3PictureType::LeadArtist,
        Id3PictureType::Artist,
        Id3PictureType::Band,
    ];
    for wanted in PRIORITY {
        if let Some(picture) = tag.pictures().find(|p| p.picture_type == wanted) {
            return Some(picture);
        }
    }
    None
}

/// Extract an explicitly tagged artist portrait (ID3/APE picture types 7, 8
/// or 10). Returns None when the file only has album artwork.
pub fn extract_artist_artwork(path: String) -> Option<Vec<u8>> {
    let p = PathBuf::from(&path);
    let ext = p
        .extension()
        .and_then(|s| s.to_str())
        .unwrap_or("")
        .to_ascii_lowercase();

    match ext.as_str() {
        "dsf" => extract_dsf_artist_artwork(&p),
        "dff" => extract_dff_artist_artwork(&p),
        _ => extract_lofty_artist_artwork(&p),
    }
}

fn extract_lofty_artist_artwork(path: &Path) -> Option<Vec<u8>> {
    let parse_options = ParseOptions::new().read_properties(false);
    let tagged_file = Probe::open(path)
        .ok()?
        .options(parse_options.clone())
        .guess_file_type()
        .ok()?
        .read()
        .ok()?;
    let tag = tagged_file
        .primary_tag()
        .or_else(|| tagged_file.first_tag())?;
    if let Some(picture) = pick_artist_picture(tag.pictures().iter()) {
        return Some(picture.data().to_vec());
    }
    if tagged_file.file_type() == FileType::WavPack {
        return extract_ape_artist_artwork(path, parse_options);
    }
    None
}

fn extract_ape_artist_artwork(path: &Path, parse_options: ParseOptions) -> Option<Vec<u8>> {
    use lofty::ape::APE_PICTURE_TYPES;
    use lofty::tag::ItemValue;
    use lofty::wavpack::WavPackFile;

    let mut file = std::fs::File::open(path).ok()?;
    let wavpack = WavPackFile::read_from(&mut file, parse_options).ok()?;
    let ape = wavpack.ape()?;

    let mut best: Option<(usize, Vec<u8>)> = None;
    for key in APE_PICTURE_TYPES {
        let Some(item) = ape.get(key) else {
            continue;
        };
        let ItemValue::Binary(bytes) = item.value() else {
            continue;
        };
        let Ok(picture) = Picture::from_ape_bytes(key, bytes.as_slice()) else {
            continue;
        };
        let Some(rank) = artist_picture_rank(picture.pic_type()) else {
            continue;
        };
        if best
            .as_ref()
            .map_or(true, |(best_rank, _)| rank < *best_rank)
        {
            best = Some((rank, picture.into_data()));
        }
    }
    best.map(|(_, data)| data)
}

fn extract_dsf_artist_artwork(path: &Path) -> Option<Vec<u8>> {
    let dsf = DsfFile::open(path).ok()?;
    let tag = dsf.id3_tag().as_ref()?;
    Some(pick_artist_id3_picture(tag)?.data.clone())
}

fn extract_dff_artist_artwork(path: &Path) -> Option<Vec<u8>> {
    let tag = find_dff_id3_tag(path)?;
    Some(pick_artist_id3_picture(&tag)?.data.clone())
}

fn extract_lofty_artwork(path: &Path) -> Option<Vec<u8>> {
    let parse_options = ParseOptions::new().read_properties(false);
    let tagged_file = Probe::open(path)
        .ok()?
        .options(parse_options.clone())
        .guess_file_type()
        .ok()?
        .read()
        .ok()?;
    let tag = tagged_file
        .primary_tag()
        .or_else(|| tagged_file.first_tag())?;
    if let Some(picture) = tag
        .get_picture_type(PictureType::CoverFront)
        .or_else(|| tag.pictures().first())
    {
        return Some(picture.data().to_vec());
    }
    if tagged_file.file_type() == FileType::WavPack {
        return extract_ape_artwork(path, parse_options);
    }
    None
}

/// WavPack stores cover art as APEv2 binary items under keys like
/// "Cover Art (Front)", which lofty does not surface as pictures when a
/// raw APE tag is converted into a generic `Tag`. Read the APE tag
/// directly and decode its picture items.
fn extract_ape_artwork(path: &Path, parse_options: ParseOptions) -> Option<Vec<u8>> {
    use lofty::ape::APE_PICTURE_TYPES;
    use lofty::tag::ItemValue;
    use lofty::wavpack::WavPackFile;

    let mut file = std::fs::File::open(path).ok()?;
    let wavpack = WavPackFile::read_from(&mut file, parse_options).ok()?;
    let ape = wavpack.ape()?;

    let mut fallback = None;
    for key in APE_PICTURE_TYPES {
        let Some(item) = ape.get(key) else {
            continue;
        };
        let ItemValue::Binary(bytes) = item.value() else {
            continue;
        };
        let Ok(picture) = lofty::picture::Picture::from_ape_bytes(key, bytes.as_slice()) else {
            continue;
        };
        if picture.pic_type() == PictureType::CoverFront {
            return Some(picture.into_data());
        }
        if fallback.is_none() {
            fallback = Some(picture.into_data());
        }
    }
    fallback
}

fn extract_dsf_artwork(path: &Path) -> Option<Vec<u8>> {
    let dsf = DsfFile::open(path).ok()?;
    let tag = dsf.id3_tag().as_ref()?;
    let cover = tag
        .pictures()
        .find(|p| p.picture_type == id3::frame::PictureType::CoverFront)
        .or_else(|| tag.pictures().next())?;
    Some(cover.data.clone())
}

/// Tolerant DSDIFF (DFF) chunk walker that locates the trailing "ID3 "
/// chunk. Unlike `dff_meta::DffFile`, it survives unexpected chunk ordering
/// and keeps partially parsed ID3 tags.
pub(crate) fn find_dff_id3_tag(path: &Path) -> Option<id3::Tag> {
    use std::io::{Read, Seek, SeekFrom};

    let mut file = std::fs::File::open(path).ok()?;
    let mut container = [0u8; 12];
    file.read_exact(&mut container).ok()?;
    if &container[..4] != b"FRM8" {
        return None;
    }
    let mut form_type = [0u8; 4];
    file.read_exact(&mut form_type).ok()?;
    if &form_type != b"DSD " {
        return None;
    }

    const MAX_ID3_CHUNK_BYTES: u64 = 64 * 1024 * 1024;
    loop {
        let mut chunk = [0u8; 12];
        if file.read_exact(&mut chunk).is_err() {
            return None;
        }
        let size = u64::from_be_bytes(chunk[4..].try_into().ok()?);
        if &chunk[..4] == b"ID3 " {
            if size > MAX_ID3_CHUNK_BYTES {
                return None;
            }
            let mut buf = vec![0u8; size as usize];
            if file.read_exact(&mut buf).is_err() {
                return None;
            }
            return match id3::Tag::read_from2(std::io::Cursor::new(buf)) {
                Ok(tag) => Some(tag),
                Err(err) => err.partial_tag,
            };
        }
        let skip = size.checked_add(size & 1)?;
        file.seek(SeekFrom::Current(skip as i64)).ok()?;
    }
}

fn extract_dff_artwork(path: &Path) -> Option<Vec<u8>> {
    // dff-meta aborts the whole open() when the trailing ID3 chunk fails to
    // parse, so read artwork through the tolerant walker instead.
    let tag = find_dff_id3_tag(path)?;
    let cover = tag
        .pictures()
        .find(|p| p.picture_type == id3::frame::PictureType::CoverFront)
        .or_else(|| tag.pictures().next())?;
    Some(cover.data.clone())
}

fn collect_scan_file_entries(root_path: &str, scan_options: &ScanOptions) -> Vec<FileScanEntry> {
    collect_scan_file_entries_with_status(root_path, scan_options).0
}

fn collect_scan_file_entries_with_status(
    root_path: &str,
    scan_options: &ScanOptions,
) -> (Vec<FileScanEntry>, bool) {
    collect_scan_file_entries_with_progress(root_path, scan_options, |_| true)
}

/// Like [collect_scan_file_entries], but calls [on_walked] every
/// [WALK_PROGRESS_INTERVAL] included files. Returning false from the callback
/// aborts the walk and returns the partial result. The bool is false when any
/// directory entry or file metadata could not be read (or the walk aborted),
/// marking the result non-authoritative for deletion decisions.
fn collect_scan_file_entries_with_progress<F>(
    root_path: &str,
    scan_options: &ScanOptions,
    on_walked: F,
) -> (Vec<FileScanEntry>, bool)
where
    F: FnMut(usize) -> bool,
{
    collect_file_entries(
        root_path,
        scan_options,
        |path| {
            if scan_options.filter_non_music_files_and_folders {
                is_supported_audio_path(path)
            } else {
                true
            }
        },
        on_walked,
    )
}

fn collect_playlist_file_entries(
    root_path: &str,
    scan_options: &ScanOptions,
) -> Vec<FileScanEntry> {
    collect_file_entries(
        root_path,
        scan_options,
        is_supported_playlist_path,
        |_| true,
    )
    .0
}

fn collect_file_entries<F, P>(
    root_path: &str,
    scan_options: &ScanOptions,
    should_include: F,
    mut on_walked: P,
) -> (Vec<FileScanEntry>, bool)
where
    F: Fn(&Path) -> bool,
    P: FnMut(usize) -> bool,
{
    let mut nomedia_cache = HashMap::new();
    let respect_nomedia = scan_options.filter_non_music_files_and_folders;
    let mut entries = Vec::new();
    let mut walked = 0usize;
    let mut complete = true;

    for result in WalkDir::new(root_path)
        .follow_links(false)
        .max_open(64)
        .into_iter()
    {
        let entry = match result {
            Ok(entry) => entry,
            Err(err) => {
                log::warn!("scanner: failed to read directory entry: {}", err);
                complete = false;
                continue;
            }
        };
        if !entry.file_type().is_file() {
            continue;
        }

        let path = entry.path();
        if respect_nomedia && is_in_nomedia_subtree(path, &mut nomedia_cache) {
            continue;
        }
        if !should_include(path) {
            continue;
        }

        let metadata = match std::fs::metadata(path) {
            Ok(meta) => meta,
            Err(err) => {
                log::warn!(
                    "scanner: failed to read metadata for {}: {}",
                    path.display(),
                    err
                );
                complete = false;
                continue;
            }
        };
        let last_modified = metadata
            .modified()
            .ok()
            .and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok())
            .map(|d| d.as_millis() as i64)
            .unwrap_or(0);

        entries.push(FileScanEntry {
            path: path.to_string_lossy().to_string(),
            last_modified,
            file_size: metadata.len(),
        });

        walked += 1;
        if walked % WALK_PROGRESS_INTERVAL == 0 && !on_walked(walked) {
            complete = false;
            break;
        }
    }

    (entries, complete)
}

fn is_supported_playlist_path(path: &Path) -> bool {
    let ext = path
        .extension()
        .and_then(|s| s.to_str())
        .unwrap_or("")
        .to_ascii_lowercase();

    matches!(ext.as_str(), "m3u" | "m3u8")
}

fn is_in_nomedia_subtree(path: &Path, cache: &mut HashMap<PathBuf, bool>) -> bool {
    path.parent()
        .map(|parent| directory_is_nomedia_blocked(parent, cache))
        .unwrap_or(false)
}

fn directory_is_nomedia_blocked(dir: &Path, cache: &mut HashMap<PathBuf, bool>) -> bool {
    if let Some(cached) = cache.get(dir) {
        return *cached;
    }

    let blocked = dir.join(".nomedia").is_file()
        || dir
            .parent()
            .map(|parent| directory_is_nomedia_blocked(parent, cache))
            .unwrap_or(false);

    cache.insert(dir.to_path_buf(), blocked);
    blocked
}

fn classify_scan_work(
    files_on_disk: Vec<FileScanEntry>,
    known_files: &HashMap<String, i64>,
    force_full_rescan: bool,
) -> (Vec<FileScanEntry>, Vec<String>, HashSet<String>) {
    let mut found_paths = HashSet::with_capacity(files_on_disk.len());
    let mut to_process = Vec::new();

    for file in files_on_disk {
        let path = file.path.clone();
        let needs_processing = force_full_rescan
            || known_files
                .get(&path)
                .map_or(true, |known_timestamp| *known_timestamp != file.last_modified);

        found_paths.insert(path);

        if needs_processing {
            to_process.push(file);
        }
    }

    let deleted_paths = known_files
        .keys()
        .filter(|path| !found_paths.contains(*path))
        .cloned()
        .collect::<Vec<_>>();

    (to_process, deleted_paths, found_paths)
}

/// Parse a ReplayGain tag value like "-6.53 dB" (or a bare "-6.53" / "-6.53dB").
/// Returns None for anything that isn't a finite float.
fn parse_rg_db(value: Option<&str>) -> Option<f64> {
    let raw = value?.trim();
    let id3 = raw.strip_suffix("dB").or_else(|| {
        raw.strip_suffix(" dB")
    });
    let number = id3.map(str::trim).unwrap_or(raw);
    number.parse::<f64>().ok().filter(|v| v.is_finite())
}

/// Parse a ReplayGain peak value like "0.977125" (bare float).
fn parse_rg_peak(value: Option<&str>) -> Option<f64> {
    let raw = value?.trim();
    raw.parse::<f64>().ok().filter(|v| v.is_finite())
}

/// ReplayGain values from a lofty tag. Falls back to the first tag when the
/// primary has no ReplayGain frames (some taggers write them only to tag
/// versions a reader prefers incidentally).
fn lofty_replaygains(
    tag: Option<&lofty::tag::Tag>,
) -> (Option<f64>, Option<f64>, Option<f64>, Option<f64>) {
    let value = |key: ItemKey| tag.and_then(|t| t.get_string(key));
    (
        parse_rg_db(value(ItemKey::ReplayGainTrackGain)),
        parse_rg_peak(value(ItemKey::ReplayGainTrackPeak)),
        parse_rg_db(value(ItemKey::ReplayGainAlbumGain)),
        parse_rg_peak(value(ItemKey::ReplayGainAlbumPeak)),
    )
}

/// ReplayGain values from an ID3 tag's extended text frames (used by DSD
/// files, which carry ID3 tags).
fn id3_replaygains(tag: Option<&id3::Tag>) -> (Option<f64>, Option<f64>, Option<f64>, Option<f64>) {
    let find = |description: &str| {
        tag.and_then(|t| {
            t.extended_texts()
                .find(|xt| xt.description.eq_ignore_ascii_case(description))
                .map(|xt| xt.value.as_str())
        })
    };
    (
        parse_rg_db(find("REPLAYGAIN_TRACK_GAIN")),
        parse_rg_peak(find("REPLAYGAIN_TRACK_PEAK")),
        parse_rg_db(find("REPLAYGAIN_ALBUM_GAIN")),
        parse_rg_peak(find("REPLAYGAIN_ALBUM_PEAK")),
    )
}

fn extract_text_metadata_only(entry: &FileScanEntry) -> Option<AudioFileMetadata> {
    let path = PathBuf::from(&entry.path);
    let format = path
        .extension()
        .and_then(|s| s.to_str())
        .unwrap_or("")
        .to_ascii_lowercase();

    match format.as_str() {
        "dsf" => extract_dsf_metadata(entry, &path, format),
        "dff" => extract_dff_metadata(entry, &path, format),
        "wv" => extract_wavpack_metadata(entry, &path, format),
        _ => extract_lofty_metadata(entry, &path, format),
    }
}

fn extract_lofty_metadata(
    entry: &FileScanEntry,
    path: &Path,
    format: String,
) -> Option<AudioFileMetadata> {
    let parse_options = ParseOptions::new().read_cover_art(false);
    let tagged_file = Probe::open(path)
        .ok()?
        .options(parse_options)
        .guess_file_type()
        .ok()?
        .read()
        .ok()?;
    let tag = tagged_file
        .primary_tag()
        .or_else(|| tagged_file.first_tag());
    let properties = tagged_file.properties();
    let duration_ms = properties.duration().as_millis().min(u128::from(u64::MAX)) as u64;
    let (rg_track_gain, rg_track_peak, rg_album_gain, rg_album_peak) = lofty_replaygains(tag);
    let artists = artist_values(tag.into_iter().flat_map(|t| t.get_strings(ItemKey::TrackArtist)));
    let artist = artist_credit(&artists, || tag.and_then(|t| t.artist().map(|s| s.to_string())));

    Some(AudioFileMetadata {
        path: entry.path.clone(),
        title: tag.and_then(|t| t.title().map(|s| s.to_string())),
        artist,
        artists,
        album: tag.and_then(|t| t.album().map(|s| s.to_string())),
        duration_ms: Some(duration_ms),
        format,
        last_modified: entry.last_modified,
        bit_depth: properties.bit_depth(),
        sample_rate: properties.sample_rate(),
        bitrate: properties.audio_bitrate(),
        track_number: tag.and_then(|t| t.track()),
        track_total: tag.and_then(|t| t.track_total()),
        disc_number: tag.and_then(|t| t.disk()),
        disc_total: tag.and_then(|t| t.disk_total()),
        genre: tag.and_then(|t| t.genre().map(|s| s.to_string())),
        year: tag
            .and_then(|t| t.date())
            .map(|d| d.year as u32)
            .filter(|y| *y > 0),
        file_size: entry.file_size,
        replaygain_track_gain: rg_track_gain,
        replaygain_track_peak: rg_track_peak,
        replaygain_album_gain: rg_album_gain,
        replaygain_album_peak: rg_album_peak,
    })
}

fn artist_values<'a>(values: impl IntoIterator<Item = &'a str>) -> Vec<String> {
    values
        .into_iter()
        .filter(|value| !value.trim().is_empty())
        .map(str::to_owned)
        .collect()
}

fn artist_credit(
    artists: &[String],
    single_credit: impl FnOnce() -> Option<String>,
) -> Option<String> {
    // Multi-value tags have no single display credit. Render the names in tag order.
    if artists.len() > 1 {
        Some(artists.join(", "))
    } else {
        artists.first().cloned().or_else(single_credit)
    }
}

fn extract_wavpack_metadata(
    entry: &FileScanEntry,
    path: &Path,
    format: String,
) -> Option<AudioFileMetadata> {
    let lofty_meta = extract_lofty_metadata(entry, path, format);

    // lofty misreports DSD wv properties; wavpack-sys is authoritative
    let dsd_props = wavpack_dsd_properties(path);

    match dsd_props {
        Some((native_rate, duration_ms)) => {
            let bitrate = duration_ms.and_then(|ms| {
                if ms > 0 {
                    Some((entry.file_size * 8 * 1000 / ms) as u32)
                } else {
                    None
                }
            });
            let mut meta = lofty_meta.unwrap_or_else(|| AudioFileMetadata {
                path: entry.path.clone(),
                title: None,
                artist: None,
                artists: Vec::new(),
                album: None,
                duration_ms: None,
                format: String::new(),
                last_modified: entry.last_modified,
                bit_depth: None,
                sample_rate: None,
                bitrate: None,
                track_number: None,
                track_total: None,
                disc_number: None,
                disc_total: None,
                genre: None,
                year: None,
                file_size: entry.file_size,
                replaygain_track_gain: None,
                replaygain_track_peak: None,
                replaygain_album_gain: None,
                replaygain_album_peak: None,
            });
            meta.format = "wv-dsd".to_string();
            meta.sample_rate = Some(native_rate);
            meta.bit_depth = Some(1);
            meta.duration_ms = duration_ms;
            meta.bitrate = bitrate;
            Some(meta)
        }
        None => lofty_meta,
    }
}

/// DSD detection + core properties via libwavpack itself.
/// Returns (native DSD bit rate, duration_ms) for DSD files, None otherwise.
fn wavpack_dsd_properties(path: &Path) -> Option<(u32, Option<u64>)> {
    use std::ffi::CString;
    use std::os::raw::c_char;
    use wavpack_sys::{
        WavpackCloseFile, WavpackGetNativeSampleRate, WavpackGetNumSamples64,
        WavpackGetQualifyMode, WavpackOpenFileInput, OPEN_DSD_NATIVE, QMODE_DSD_AUDIO,
    };

    let path_str = path.to_str()?;
    let c_path = CString::new(path_str).ok()?;
    let mut error_buf = [0u8; 256];
    let context = unsafe {
        WavpackOpenFileInput(
            c_path.as_ptr(),
            error_buf.as_mut_ptr() as *mut c_char,
            OPEN_DSD_NATIVE as i32,
            0,
        )
    };
    if context.is_null() {
        return None;
    }

    let qmode = unsafe { WavpackGetQualifyMode(context) } as u32;
    let props = if qmode & QMODE_DSD_AUDIO != 0 {
        let native_rate = unsafe { WavpackGetNativeSampleRate(context) };
        let total_bytes = unsafe { WavpackGetNumSamples64(context) } as u64;
        let duration_ms = if native_rate > 0 {
            Some(total_bytes * 8 * 1000 / native_rate as u64)
        } else {
            None
        };
        Some((native_rate, duration_ms))
    } else {
        None
    };

    unsafe { WavpackCloseFile(context) };
    props
}

fn extract_dsf_metadata(
    entry: &FileScanEntry,
    path: &Path,
    format: String,
) -> Option<AudioFileMetadata> {
    let dsf = DsfFile::open(path).ok()?;
    let fmt = dsf.fmt_chunk();
    let sample_rate = fmt.sampling_frequency();
    let sample_count = fmt.sample_count();
    let duration_ms = if sample_rate > 0 {
        Some((sample_count * 1000 / sample_rate as u64) as u64)
    } else {
        None
    };
    let bit_depth = if fmt.bits_per_sample() == 1 {
        Some(1u8)
    } else {
        Some(fmt.bits_per_sample() as u8)
    };
    let bitrate = duration_ms.and_then(|ms| {
        if ms > 0 {
            Some((entry.file_size * 8 * 1000 / ms) as u32)
        } else {
            None
        }
    });

    let tag = dsf.id3_tag().as_ref();
    let artists = artist_values(tag.and_then(|t| t.artists()).into_iter().flatten());
    let artist = artist_credit(&artists, || tag.and_then(|t| t.artist().map(str::to_owned)));
    let (rg_track_gain, rg_track_peak, rg_album_gain, rg_album_peak) =
        id3_replaygains(tag);
    Some(AudioFileMetadata {
        path: entry.path.clone(),
        title: tag.and_then(|t| t.title().map(|s| s.to_string())),
        artist,
        artists,
        album: tag.and_then(|t| t.album().map(|s| s.to_string())),
        duration_ms,
        format,
        last_modified: entry.last_modified,
        bit_depth,
        sample_rate: Some(sample_rate),
        bitrate,
        track_number: tag.and_then(|t| t.track()),
        track_total: tag.and_then(|t| t.total_tracks()),
        disc_number: tag.and_then(|t| t.disc()),
        disc_total: tag.and_then(|t| t.total_discs()),
        genre: tag.and_then(|t| t.genre_parsed().map(|s| s.to_string())),
        year: tag
            .and_then(|t| t.year())
            .filter(|y| *y > 0)
            .map(|y| y as u32),
        file_size: entry.file_size,
        replaygain_track_gain: rg_track_gain,
        replaygain_track_peak: rg_track_peak,
        replaygain_album_gain: rg_album_gain,
        replaygain_album_peak: rg_album_peak,
    })
}

fn extract_dff_metadata(
    entry: &FileScanEntry,
    path: &Path,
    format: String,
) -> Option<AudioFileMetadata> {
    // dff-meta requires a strict chunk order and fails the whole open() on
    // ID3 parse errors, so tolerate an unusable file object and recover text
    // tags through the tolerant walker.
    let dff = DffFile::open(path).ok();
    let mut sample_rate = dff.as_ref().and_then(|d| d.get_sample_rate().ok());
    let mut duration_ms = sample_rate.and_then(|rate| {
        if rate == 0 {
            return None;
        }
        let dff = dff.as_ref()?;
        let num_channels = dff.get_num_channels().ok()?;
        if num_channels == 0 {
            return None;
        }
        let total_samples = dff.get_audio_length() * 8 / num_channels as u64;
        Some((total_samples * 1000 / rate as u64) as u64)
    });

    // `dff-meta` rejects DST at the CMPR chunk. The tolerant DSDIFF probe can
    // still supply the audio format for playback and library metadata.
    if sample_rate.is_none() || duration_ms.is_none() {
        if let Ok(info) = dsdiff::probe(path) {
            if sample_rate.is_none() {
                sample_rate = Some(info.sample_rate);
            }
            if duration_ms.is_none() && info.sample_rate > 0 {
                duration_ms = Some(info.total_samples * 1000 / info.sample_rate as u64);
            }
        }
    }

    let bitrate = duration_ms.and_then(|ms| {
        if ms > 0 {
            Some((entry.file_size * 8 * 1000 / ms) as u32)
        } else {
            None
        }
    });

    let recovered_tag;
    let tag = match dff.as_ref().and_then(|d| d.id3_tag().as_ref()) {
        Some(tag) => Some(tag),
        None => {
            recovered_tag = find_dff_id3_tag(path);
            recovered_tag.as_ref()
        }
    };
    let artists = artist_values(tag.and_then(|t| t.artists()).into_iter().flatten());
    let artist = artist_credit(&artists, || tag.and_then(|t| t.artist().map(str::to_owned)));
    let (rg_track_gain, rg_track_peak, rg_album_gain, rg_album_peak) =
        id3_replaygains(tag);
    Some(AudioFileMetadata {
        path: entry.path.clone(),
        title: tag.and_then(|t| t.title().map(|s| s.to_string())),
        artist,
        artists,
        album: tag.and_then(|t| t.album().map(|s| s.to_string())),
        duration_ms,
        format,
        last_modified: entry.last_modified,
        bit_depth: Some(1),
        sample_rate,
        bitrate,
        track_number: tag.and_then(|t| t.track()),
        track_total: tag.and_then(|t| t.total_tracks()),
        disc_number: tag.and_then(|t| t.disc()),
        disc_total: tag.and_then(|t| t.total_discs()),
        genre: tag.and_then(|t| t.genre_parsed().map(|s| s.to_string())),
        year: tag
            .and_then(|t| t.year())
            .filter(|y| *y > 0)
            .map(|y| y as u32),
        file_size: entry.file_size,
        replaygain_track_gain: rg_track_gain,
        replaygain_track_peak: rg_track_peak,
        replaygain_album_gain: rg_album_gain,
        replaygain_album_peak: rg_album_peak,
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use lofty::file::FileType;
    use std::fs;
    use std::time::{SystemTime, UNIX_EPOCH};

    struct TestDir {
        path: PathBuf,
    }

    impl TestDir {
        fn new(label: &str) -> Self {
            let unique_suffix = SystemTime::now()
                .duration_since(UNIX_EPOCH)
                .unwrap()
                .as_nanos();
            let path = std::env::temp_dir().join(format!(
                "flick-player-scanner-{label}-{}-{unique_suffix}",
                std::process::id()
            ));
            fs::create_dir_all(&path).unwrap();
            Self { path }
        }

        fn path(&self) -> &Path {
            &self.path
        }
    }

    impl Drop for TestDir {
        fn drop(&mut self) {
            let _ = fs::remove_dir_all(&self.path);
        }
    }

    fn write_bytes(path: &Path, contents: &[u8]) {
        fs::write(path, contents).unwrap();
    }

    #[test]
    fn extract_file_metadata_missing_file_is_none() {
        assert!(extract_file_metadata("/nonexistent/track.wv".to_string()).is_none());
    }

    #[test]
    fn extract_file_metadata_reads_minimal_wav() {
        let dir = TestDir::new("single-meta");
        let path = dir.path().join("track.wav");
        // Canonical WAV header with a tiny data chunk (lofty rejects files
        // with no audio data at all).
        let mut bytes = Vec::new();
        bytes.extend_from_slice(b"RIFF");
        bytes.extend_from_slice(&40u32.to_le_bytes());
        bytes.extend_from_slice(b"WAVE");
        bytes.extend_from_slice(b"fmt ");
        bytes.extend_from_slice(&16u32.to_le_bytes());
        bytes.extend_from_slice(&1u16.to_le_bytes());
        bytes.extend_from_slice(&1u16.to_le_bytes());
        bytes.extend_from_slice(&44100u32.to_le_bytes());
        bytes.extend_from_slice(&44100u32.to_le_bytes());
        bytes.extend_from_slice(&2u16.to_le_bytes());
        bytes.extend_from_slice(&16u16.to_le_bytes());
        bytes.extend_from_slice(b"data");
        bytes.extend_from_slice(&4u32.to_le_bytes());
        bytes.extend_from_slice(&[0u8; 4]);
        write_bytes(&path, &bytes);

        let meta = extract_file_metadata(path.to_string_lossy().to_string());

        assert!(meta.is_some());
        let meta = meta.unwrap();
        assert_eq!(meta.format, "wav");
        assert_eq!(meta.sample_rate, Some(44100));
        assert_eq!(meta.bit_depth, Some(16));
        assert_eq!(meta.track_total, None);
        assert_eq!(meta.disc_total, None);
        assert!(meta.artists.is_empty());

        let mut tag = id3::Tag::new();
        tag.set_track(4);
        tag.set_total_tracks(12);
        tag.set_disc(2);
        tag.set_total_discs(3);
        tag.set_text_values("TPE1", ["Tyler, The Creator", "Kali Uchis"]);
        tag.write_to_path(&path, id3::Version::Id3v24).unwrap();
        let tagged = extract_file_metadata(path.to_string_lossy().to_string()).unwrap();
        assert_eq!(tagged.track_number, Some(4));
        assert_eq!(tagged.track_total, Some(12));
        assert_eq!(tagged.disc_number, Some(2));
        assert_eq!(tagged.disc_total, Some(3));
        assert_eq!(tagged.artists, ["Tyler, The Creator", "Kali Uchis"]);
        assert_eq!(tagged.artist.as_deref(), Some("Tyler, The Creator, Kali Uchis"));
    }

    #[test]
    fn guess_file_type_detects_vorbis_for_oga_extension() {
        let dir = TestDir::new("oga");
        let path = dir.path().join("sample.oga");
        let mut bytes = [0_u8; 36];
        bytes[..4].copy_from_slice(b"OggS");
        bytes[29..35].copy_from_slice(b"vorbis");
        write_bytes(&path, &bytes);

        let probe = Probe::open(&path).unwrap().guess_file_type().unwrap();

        assert_eq!(probe.file_type(), Some(FileType::Vorbis));
    }

    #[test]
    fn guess_file_type_detects_opus_for_ogx_extension() {
        let dir = TestDir::new("ogx");
        let path = dir.path().join("sample.ogx");
        let mut bytes = [0_u8; 36];
        bytes[..4].copy_from_slice(b"OggS");
        bytes[28..36].copy_from_slice(b"OpusHead");
        write_bytes(&path, &bytes);

        let probe = Probe::open(&path).unwrap().guess_file_type().unwrap();

        assert_eq!(probe.file_type(), Some(FileType::Opus));
    }

    fn write_dummy_mp3(path: &Path) {
        // Enough bytes for the scanner to treat this as a regular file. We use
        // the extension to decide inclusion, so content can be arbitrary.
        fs::write(path, &[0u8; 16]).unwrap();
    }

    #[test]
    fn hidden_files_and_folders_are_scanned() {
        let dir = TestDir::new("hidden");
        let hidden_dir = dir.path().join(".hidden_albums");
        fs::create_dir_all(&hidden_dir).unwrap();
        write_dummy_mp3(&hidden_dir.join("track1.mp3"));
        write_dummy_mp3(&dir.path().join(".hidden_track.mp3"));
        write_dummy_mp3(&dir.path().join("visible.mp3"));

        let entries = collect_scan_file_entries(
            dir.path().to_str().unwrap(),
            &ScanOptions {
                filter_non_music_files_and_folders: true,
                force_full_rescan: false,
                max_workers: 2,
            },
        );
        let paths: HashSet<_> = entries.into_iter().map(|e| e.path).collect();

        assert!(paths.contains(hidden_dir.join("track1.mp3").to_str().unwrap()));
        assert!(paths.contains(dir.path().join(".hidden_track.mp3").to_str().unwrap()));
        assert!(paths.contains(dir.path().join("visible.mp3").to_str().unwrap()));
    }

    #[test]
    fn nomedia_folder_is_skipped() {
        let dir = TestDir::new("nomedia");
        let normal = dir.path().join("normal");
        let blocked = dir.path().join("blocked");
        fs::create_dir_all(&normal).unwrap();
        fs::create_dir_all(&blocked).unwrap();
        fs::write(blocked.join(".nomedia"), "").unwrap();
        write_dummy_mp3(&normal.join("track.mp3"));
        write_dummy_mp3(&blocked.join("track.mp3"));

        let entries = collect_scan_file_entries(
            dir.path().to_str().unwrap(),
            &ScanOptions {
                filter_non_music_files_and_folders: true,
                force_full_rescan: false,
                max_workers: 2,
            },
        );
        let paths: Vec<_> = entries.into_iter().map(|e| e.path).collect();

        assert!(paths
            .iter()
            .any(|p| p == normal.join("track.mp3").to_str().unwrap()));
        assert!(!paths
            .iter()
            .any(|p| p == blocked.join("track.mp3").to_str().unwrap()));
    }

    #[test]
    fn deep_tree_is_collected() {
        let dir = TestDir::new("deep");
        let mut current = dir.path().to_path_buf();
        for i in 0..64 {
            current = current.join(format!("level{i:02}"));
        }
        fs::create_dir_all(&current).unwrap();
        write_dummy_mp3(&current.join("deep_track.mp3"));

        let entries = collect_scan_file_entries(
            dir.path().to_str().unwrap(),
            &ScanOptions {
                filter_non_music_files_and_folders: true,
                force_full_rescan: false,
                max_workers: 2,
            },
        );

        assert_eq!(entries.len(), 1);
    }

    /// Minimal DSDIFF container: FRM8 header, one DSD chunk, one ID3 chunk.
    /// Deliberately omits the FVER/PROP chunks dff-meta requires so the
    /// tolerant walker paths are exercised.
    fn build_dff_bytes(id3_bytes: &[u8]) -> Vec<u8> {
        let body_len = 4 + (12 + 4) + (12 + id3_bytes.len());
        let mut bytes = Vec::new();
        bytes.extend_from_slice(b"FRM8");
        bytes.extend_from_slice(&(body_len as u64).to_be_bytes());
        bytes.extend_from_slice(b"DSD ");
        bytes.extend_from_slice(b"DSD ");
        bytes.extend_from_slice(&4u64.to_be_bytes());
        bytes.extend_from_slice(&[0u8; 4]);
        bytes.extend_from_slice(b"ID3 ");
        bytes.extend_from_slice(&(id3_bytes.len() as u64).to_be_bytes());
        bytes.extend_from_slice(id3_bytes);
        bytes
    }

    fn dff_chunk(id: &[u8; 4], body: &[u8]) -> Vec<u8> {
        let mut bytes = Vec::new();
        bytes.extend_from_slice(id);
        bytes.extend_from_slice(&(body.len() as u64).to_be_bytes());
        bytes.extend_from_slice(body);
        if body.len() & 1 != 0 {
            bytes.push(0);
        }
        bytes
    }

    fn build_dst_dff_bytes() -> Vec<u8> {
        let sample_rate = 2_822_400u32;
        let channels = 2u16;
        let frame_length = 4704usize;
        let mut prop = b"SND ".to_vec();
        prop.extend_from_slice(&dff_chunk(b"FS  ", &sample_rate.to_be_bytes()));
        prop.extend_from_slice(&dff_chunk(b"CHNL", &channels.to_be_bytes()));

        let mut frte = Vec::new();
        frte.extend_from_slice(&1u32.to_be_bytes());
        frte.extend_from_slice(&75u16.to_be_bytes());
        let mut dst = dff_chunk(b"FRTE", &frte);
        let mut frame = vec![0u8];
        frame.resize(1 + frame_length * channels as usize, 0);
        dst.extend_from_slice(&dff_chunk(b"DSTF", &frame));

        let mut bytes = Vec::new();
        bytes.extend_from_slice(b"FRM8");
        bytes.extend_from_slice(&0u64.to_be_bytes());
        bytes.extend_from_slice(b"DSD ");
        bytes.extend_from_slice(&dff_chunk(b"PROP", &prop));
        bytes.extend_from_slice(&dff_chunk(b"DST ", &dst));
        let size = bytes.len() as u64 - 12;
        bytes[4..12].copy_from_slice(&size.to_be_bytes());
        bytes
    }

    #[test]
    fn extract_dst_dff_metadata_uses_tolerant_probe() {
        let dir = TestDir::new("dst-meta");
        let path = dir.path().join("track.dff");
        write_bytes(&path, &build_dst_dff_bytes());

        let meta = extract_file_metadata(path.to_string_lossy().to_string())
            .expect("DST DFF metadata");
        assert_eq!(meta.sample_rate, Some(2_822_400));
        assert_eq!(meta.duration_ms, Some(13));
        assert_eq!(meta.bit_depth, Some(1));
        assert!(meta.bitrate.is_some());
    }

    #[test]
    fn extract_artwork_from_dff_id3_chunk() {
        let dir = TestDir::new("dff-art");
        let path = dir.path().join("track.dff");
        let cover_data = b"\x89PNG\r\n\x1a\nfake-cover-bytes".to_vec();
        let artist_data = b"\x89PNG\r\n\x1a\nfake-artist-bytes".to_vec();
        let mut tag = id3::Tag::new();
        tag.set_title("Dff Title");
        tag.set_text_values("TPE1", ["Artist One", "Artist Two"]);
        tag.set_track(4);
        tag.set_total_tracks(12);
        tag.set_disc(2);
        tag.set_total_discs(3);
        tag.set_genre("Jazz");
        tag.set_year(2024);
        tag.add_frame(id3::frame::Picture {
            mime_type: "image/png".to_string(),
            picture_type: id3::frame::PictureType::CoverFront,
            description: String::new(),
            data: cover_data.clone(),
        });
        tag.add_frame(id3::frame::Picture {
            mime_type: "image/png".to_string(),
            picture_type: id3::frame::PictureType::Artist,
            description: String::new(),
            data: artist_data.clone(),
        });
        let mut id3_bytes = Vec::new();
        tag.write_to(&mut id3_bytes, id3::Version::Id3v24).unwrap();
        write_bytes(&path, &build_dff_bytes(&id3_bytes));

        let artwork = extract_embedded_artwork(path.to_string_lossy().to_string());
        assert_eq!(artwork.as_deref(), Some(cover_data.as_slice()));
        let artist_art = extract_artist_artwork(path.to_string_lossy().to_string());
        assert_eq!(artist_art.as_deref(), Some(artist_data.as_slice()));

        // dff-meta cannot open this fixture (no FVER/PROP), so the metadata
        // result only carries tags through the recovery walker.
        let meta = extract_file_metadata(path.to_string_lossy().to_string());
        assert!(meta.is_some());
        let meta = meta.unwrap();
        assert_eq!(meta.title.as_deref(), Some("Dff Title"));
        assert_eq!(meta.artists, ["Artist One", "Artist Two"]);
        assert_eq!(meta.artist.as_deref(), Some("Artist One, Artist Two"));
        assert_eq!(meta.track_number, Some(4));
        assert_eq!(meta.track_total, Some(12));
        assert_eq!(meta.disc_number, Some(2));
        assert_eq!(meta.disc_total, Some(3));
        assert_eq!(meta.genre.as_deref(), Some("Jazz"));
        assert_eq!(meta.year, Some(2024));
        assert_eq!(meta.sample_rate, None);
    }

    #[test]
    fn extract_artist_artwork_from_mp3_id3() {
        let dir = TestDir::new("mp3-artist-art");
        let path = dir.path().join("track.mp3");
        let cover_data = b"\x89PNG\r\n\x1a\nmp3-cover-payload".to_vec();
        let artist_data = b"\x89PNG\r\n\x1a\nmp3-artist-payload".to_vec();

        let mut tag = id3::Tag::new();
        tag.add_frame(id3::frame::Picture {
            mime_type: "image/png".to_string(),
            picture_type: id3::frame::PictureType::CoverFront,
            description: String::new(),
            data: cover_data.clone(),
        });
        tag.add_frame(id3::frame::Picture {
            mime_type: "image/png".to_string(),
            picture_type: id3::frame::PictureType::Artist,
            description: String::new(),
            data: artist_data.clone(),
        });

        let mut bytes = Vec::new();
        tag.write_to(&mut bytes, id3::Version::Id3v24).unwrap();
        // One silent MPEG-1 Layer III frame so the probe recognizes the file
        // as MP3 after the ID3 tag.
        bytes.extend_from_slice(&[0xFF, 0xFB, 0x90, 0x00]);
        bytes.extend(std::iter::repeat_n(0u8, 413));
        write_bytes(&path, &bytes);

        let artwork = extract_embedded_artwork(path.to_string_lossy().to_string());
        let artist_art = extract_artist_artwork(path.to_string_lossy().to_string());

        assert_eq!(artwork.as_deref(), Some(cover_data.as_slice()));
        assert_eq!(artist_art.as_deref(), Some(artist_data.as_slice()));
    }

    /// WavPack file with a footer-only APEv2 tag containing a binary
    /// "Cover Art (Front)" item. The wvpk prefix is padding: lofty never
    /// parses audio blocks when properties are disabled.
    fn build_wv_bytes_with_ape_items(items: &[(&str, &[u8])]) -> Vec<u8> {
        let mut bytes = vec![0u8; 32];
        bytes[..4].copy_from_slice(b"wvpk");

        let mut encoded_items = Vec::new();
        for (key, data) in items {
            let mut value = Vec::new();
            value.extend_from_slice(b"cover\x00");
            value.extend_from_slice(data);

            let mut item = Vec::new();
            item.extend_from_slice(&(value.len() as u32).to_le_bytes());
            item.extend_from_slice(&2u32.to_le_bytes());
            item.extend_from_slice(key.as_bytes());
            item.push(0);
            item.extend_from_slice(&value);
            encoded_items.extend_from_slice(&item);
        }

        let tag_size = encoded_items.len() + 32;
        let mut footer = Vec::new();
        footer.extend_from_slice(b"APETAGEX");
        footer.extend_from_slice(&2000u32.to_le_bytes());
        footer.extend_from_slice(&(tag_size as u32).to_le_bytes());
        footer.extend_from_slice(&(items.len() as u32).to_le_bytes());
        footer.extend_from_slice(&0u32.to_le_bytes());
        footer.extend_from_slice(&[0u8; 8]);

        bytes.extend_from_slice(&encoded_items);
        bytes.extend_from_slice(&footer);
        bytes
    }

    fn build_wv_bytes_with_ape_cover(cover_data: &[u8]) -> Vec<u8> {
        build_wv_bytes_with_ape_items(&[("Cover Art (Front)", cover_data)])
    }

    #[test]
    fn extract_artwork_from_wavpack_ape_cover_item() {
        let dir = TestDir::new("wv-art");
        let path = dir.path().join("track.wv");
        let cover_data = b"\x89PNG\r\n\x1a\nape-cover-payload".to_vec();
        write_bytes(&path, &build_wv_bytes_with_ape_cover(&cover_data));

        let artwork = extract_embedded_artwork(path.to_string_lossy().to_string());
        let artist_art = extract_artist_artwork(path.to_string_lossy().to_string());

        assert_eq!(artwork.as_deref(), Some(cover_data.as_slice()));
        assert_eq!(artist_art, None);
    }

    #[test]
    fn extract_artist_artwork_from_wavpack_ape_item() {
        let dir = TestDir::new("wv-artist-art");
        let path = dir.path().join("track.wv");
        let cover_data = b"\x89PNG\r\n\x1a\nape-cover-payload".to_vec();
        let artist_data = b"\x89PNG\r\n\x1a\nape-artist-payload".to_vec();
        write_bytes(
            &path,
            &build_wv_bytes_with_ape_items(&[
                ("Cover Art (Front)", &cover_data),
                ("Cover Art (Lead Artist)", &artist_data),
            ]),
        );

        let artwork = extract_embedded_artwork(path.to_string_lossy().to_string());
        let artist_art = extract_artist_artwork(path.to_string_lossy().to_string());

        assert_eq!(artwork.as_deref(), Some(cover_data.as_slice()));
        assert_eq!(artist_art.as_deref(), Some(artist_data.as_slice()));
    }

    #[test]
    fn incomplete_walk_never_authorizes_deletions() {
        let root = std::env::temp_dir().join(format!(
            "flick-player-scanner-missing-root-{}",
            std::process::id()
        ));
        let root_string = root.to_string_lossy().to_string();
        assert!(!root.exists());
        let options = ScanOptions {
            filter_non_music_files_and_folders: true,
            force_full_rescan: false,
            max_workers: 2,
        };
        let mut known = HashMap::new();
        known.insert(
            root.join("missing.mp3").to_string_lossy().to_string(),
            123,
        );

        let (entries, complete) =
            collect_scan_file_entries_with_status(&root_string, &options);
        assert!(entries.is_empty());
        assert!(!complete);
        let result = scan_root_dir(root_string.clone(), known.clone(), options.clone());
        assert!(result.deleted_paths.is_empty());
        assert!(check_deleted_paths(root_string, known, options).is_empty());
    }
}
