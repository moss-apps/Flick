use dsf_meta::DsfFile;
use lofty::config::{ParseOptions, WriteOptions};
use lofty::file::AudioFile;
use lofty::prelude::*;
use lofty::probe::Probe;
use lofty::tag::items::Timestamp;
use serde::{Deserialize, Serialize};
use std::path::Path;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TagWriteResult {
    pub success: bool,
    pub error: Option<String>,
    pub temp_path: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TagReadResult {
    pub title: Option<String>,
    pub artist: Option<String>,
    pub album: Option<String>,
    pub album_artist: Option<String>,
    pub genre: Option<String>,
    pub year: Option<u32>,
    pub track_number: Option<u32>,
    pub disc_number: Option<u32>,
    pub date: Option<String>,
    pub copyright: Option<String>,
    pub label: Option<String>,
    pub comment: Option<String>,
    pub lyrics: Option<String>,
}

/// Bounded remote metadata probe result. Audio properties are included because
/// NAS listings often contain no tags beyond filename/size/mtime.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct RemoteTagReadResult {
    pub title: Option<String>,
    pub artist: Option<String>,
    pub album: Option<String>,
    pub album_artist: Option<String>,
    pub genre: Option<String>,
    pub year: Option<u32>,
    pub track_number: Option<u32>,
    pub disc_number: Option<u32>,
    pub sample_rate: Option<u32>,
    pub bit_depth: Option<u8>,
    pub duration_ms: Option<u64>,
}

/// Parse tags from a bounded byte prefix already fetched from a remote file.
/// Formats whose headers/tags require a tail region simply return an error and
/// keep their path-derived metadata until a full original is cached/downloaded.
pub fn read_tags_from_bytes(
    data: Vec<u8>,
    extension: String,
) -> Result<RemoteTagReadResult, String> {
    let ext = extension.trim_start_matches('.').to_ascii_lowercase();
    if ext == "dsf" || ext == "dff" {
        return Err("DSD remote tag probe is not supported without container metadata".into());
    }
    let parse_options = ParseOptions::new().read_cover_art(false);
    let probe = Probe::new(std::io::Cursor::new(data));
    let tagged_file = probe
        .options(parse_options)
        .guess_file_type()
        .map_err(|e| format!("Failed to guess file type: {e}"))?
        .read()
        .map_err(|e| format!("Failed to read tags: {e}"))?;
    let properties = tagged_file.properties();
    let tag = tagged_file
        .primary_tag()
        .or_else(|| tagged_file.first_tag());
    Ok(RemoteTagReadResult {
        title: tag.and_then(|t| t.title().map(|s| s.to_string())),
        artist: tag.and_then(|t| t.artist().map(|s| s.to_string())),
        album: tag.and_then(|t| t.album().map(|s| s.to_string())),
        album_artist: tag.and_then(|t| t.get_string(ItemKey::AlbumArtist).map(|s| s.to_string())),
        genre: tag.and_then(|t| t.genre().map(|s| s.to_string())),
        year: tag.and_then(|t| t.date()).map(|d| d.year as u32).filter(|y| *y > 0),
        track_number: tag.and_then(|t| t.track()),
        disc_number: tag.and_then(|t| t.disk()),
        sample_rate: properties.sample_rate(),
        bit_depth: properties.bit_depth(),
        // A bounded prefix cannot prove a media file's full duration.
        duration_ms: None,
    })
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TagEditFields {
    pub title: Option<String>,
    pub artist: Option<String>,
    pub album: Option<String>,
    pub album_artist: Option<String>,
    pub genre: Option<String>,
    pub year: Option<u32>,
    pub track_number: Option<u32>,
    pub disc_number: Option<u32>,
    /// Plain or LRC lyrics. Null leaves the existing lyrics tag untouched.
    pub lyrics: Option<String>,
    /// True when [lyrics] contains timestamps. ID3v2 cannot preserve those, so
    /// the write is rejected unless the caller explicitly embeds plain text.
    pub lyrics_synchronized: Option<bool>,
}

pub fn read_tags(path: String) -> Result<TagReadResult, String> {
    // lofty cannot parse DSD containers (.dsf/.dff), but both carry plain
    // ID3v2 tags; read those directly so DSD tracks expose the same fields.
    if let Some(tag) = read_dsd_id3_tag(&path) {
        return Ok(tag_read_result_from_id3(&tag));
    }

    let parse_options = ParseOptions::new().read_cover_art(false);
    let tagged_file = Probe::open(&path)
        .map_err(|e| format!("Failed to open file: {e}"))?
        .options(parse_options)
        .guess_file_type()
        .map_err(|e| format!("Failed to guess file type: {e}"))?
        .read()
        .map_err(|e| format!("Failed to read file: {e}"))?;

    let tag = tagged_file
        .primary_tag()
        .or_else(|| tagged_file.first_tag());

    match tag {
        Some(t) => Ok(TagReadResult {
            title: t.title().map(|s| s.to_string()),
            artist: t.artist().map(|s| s.to_string()),
            album: t.album().map(|s| s.to_string()),
            album_artist: t.get_string(ItemKey::AlbumArtist).map(|s| s.to_string()),
            genre: t.genre().map(|s| s.to_string()),
            year: t.date().map(|d| d.year as u32),
            track_number: t.track(),
            disc_number: t.disk(),
            date: t.get_string(ItemKey::RecordingDate).map(|s| s.to_string()),
            copyright: t
                .get_string(ItemKey::CopyrightMessage)
                .map(|s| s.to_string()),
            label: t.get_string(ItemKey::Label).map(|s| s.to_string()),
            comment: join_tag_values(t.get_strings(ItemKey::Comment)),
            lyrics: read_lyrics(t),
        }),
        None => Ok(TagReadResult {
            title: None,
            artist: None,
            album: None,
            album_artist: None,
            genre: None,
            year: None,
            track_number: None,
            disc_number: None,
            date: None,
            copyright: None,
            label: None,
            comment: None,
            lyrics: None,
        }),
    }
}

fn read_lyrics(tag: &lofty::tag::Tag) -> Option<String> {
    tag.get_string(ItemKey::Lyrics)
        .or_else(|| tag.get_string(ItemKey::UnsyncLyrics))
        .map(str::trim)
        .filter(|value| !value.is_empty())
        .map(str::to_string)
}

/// Joins every non-empty value for a tag, keeping line breaks inside a value.
/// Multiple comments become separate paragraphs instead of being dropped.
fn join_tag_values<'a>(values: impl Iterator<Item = &'a str>) -> Option<String> {
    let joined = values
        .map(str::trim)
        .filter(|value| !value.is_empty())
        .collect::<Vec<_>>()
        .join("\n\n");
    (!joined.is_empty()).then_some(joined)
}

pub fn write_tags(path: String, fields: TagEditFields) -> Result<TagWriteResult, String> {
    let parse_options = ParseOptions::new().read_cover_art(true);
    let mut tagged_file = Probe::open(&path)
        .map_err(|e| format!("Failed to open file: {e}"))?
        .options(parse_options)
        .guess_file_type()
        .map_err(|e| format!("Failed to guess file type: {e}"))?
        .read()
        .map_err(|e| format!("Failed to read file: {e}"))?;

    match apply_tag_fields(&mut tagged_file, &fields) {
        Ok(()) => {}
        Err(e) => {
            return Ok(TagWriteResult {
                success: false,
                error: Some(e),
                temp_path: None,
            })
        }
    }

    match tagged_file.save_to_path(&path, WriteOptions::default()) {
        Ok(()) => Ok(TagWriteResult {
            success: true,
            error: None,
            temp_path: None,
        }),
        Err(e) => Ok(TagWriteResult {
            success: false,
            error: Some(format!("Failed to save tags: {e}")),
            temp_path: None,
        }),
    }
}

pub fn write_tags_to_temp(
    path: String,
    fields: TagEditFields,
    temp_dir: String,
) -> Result<TagWriteResult, String> {
    let parse_options = ParseOptions::new().read_cover_art(true);
    let mut tagged_file = Probe::open(&path)
        .map_err(|e| format!("Failed to open file: {e}"))?
        .options(parse_options)
        .guess_file_type()
        .map_err(|e| format!("Failed to guess file type: {e}"))?
        .read()
        .map_err(|e| format!("Failed to read file: {e}"))?;

    match apply_tag_fields(&mut tagged_file, &fields) {
        Ok(()) => {}
        Err(e) => {
            return Ok(TagWriteResult {
                success: false,
                error: Some(e),
                temp_path: None,
            })
        }
    }

    let original_path = Path::new(&path);
    let extension = original_path
        .extension()
        .and_then(|e| e.to_str())
        .unwrap_or("flac");
    let file_name = original_path
        .file_name()
        .and_then(|n| n.to_str())
        .unwrap_or("temp_audio");

    let temp_path = Path::new(&temp_dir).join(format!("{}.tmp.{}", file_name, extension));

    if let Some(parent) = temp_path.parent() {
        std::fs::create_dir_all(parent)
            .map_err(|e| format!("Failed to create temp directory: {e}"))?;
    }

    // lofty's save_to_path opens the destination read+write WITHOUT create, so
    // the file must already exist. Stage a byte-for-byte copy of the original
    // and rewrite its tags in place.
    std::fs::copy(&path, &temp_path)
        .map_err(|e| format!("Failed to stage temp copy: {e}"))?;

    tagged_file
        .save_to_path(&temp_path, WriteOptions::default())
        .map_err(|e| format!("Failed to save tags to temp file: {e}"))?;

    Ok(TagWriteResult {
        success: true,
        error: None,
        temp_path: Some(temp_path.to_string_lossy().to_string()),
    })
}

/// Returns the ID3v2 tag for DSD containers, which lofty cannot open.
fn read_dsd_id3_tag(path: &str) -> Option<id3::Tag> {
    let p = Path::new(path);
    let ext = p.extension()?.to_str()?.to_ascii_lowercase();
    match ext.as_str() {
        "dsf" => DsfFile::open(p).ok().and_then(|f| f.id3_tag().clone()),
        "dff" => crate::api::scanner::find_dff_id3_tag(p),
        _ => None,
    }
}

fn id3_text_frame(tag: &id3::Tag, id: &str) -> Option<String> {
    tag.frames()
        .find(|f| f.id() == id)
        .and_then(|f| f.content().text())
        .map(|s| s.trim().to_string())
        .filter(|s| !s.is_empty())
}

fn tag_read_result_from_id3(tag: &id3::Tag) -> TagReadResult {
    use id3::TagLike;
    TagReadResult {
        title: tag.title().map(|s| s.to_string()),
        artist: tag.artist().map(|s| s.to_string()),
        album: tag.album().map(|s| s.to_string()),
        album_artist: tag.album_artist().map(|s| s.to_string()),
        genre: tag.genre_parsed().map(|s| s.to_string()),
        year: tag.year().filter(|y| *y > 0).map(|y| y as u32),
        track_number: tag.track().map(|u| u as u32),
        disc_number: tag.disc().map(|u| u as u32),
        date: tag.date_recorded().map(|t| t.to_string()),
        copyright: id3_text_frame(tag, "TCOP"),
        label: id3_text_frame(tag, "TPUB"),
        comment: join_tag_values(tag.frames().filter(|f| f.id() == "COMM").filter_map(|f| {
            match f.content() {
                id3::Content::Comment(comment) => Some(comment.text.as_str()),
                _ => None,
            }
        })),
        lyrics: None,
    }
}

fn apply_tag_fields(
    tagged_file: &mut lofty::file::TaggedFile,
    fields: &TagEditFields,
) -> Result<(), String> {
    // Bare WAVs often have no tag chunk at all. Create the format's primary
    // tag (ID3v2 for WAV) instead of failing so tag write-back can seed them.
    if tagged_file.primary_tag().is_none() && tagged_file.first_tag().is_none() {
        let tag_type = tagged_file.primary_tag_type();
        tagged_file.insert_tag(lofty::tag::Tag::new(tag_type));
    }

    let tag = tagged_file.primary_tag_mut();
    let tag = match tag {
        Some(t) => Some(t),
        None => tagged_file.first_tag_mut(),
    };

    match tag {
        Some(t) => {
            if let Some(ref v) = fields.title {
                t.set_title(v.clone());
            }
            if let Some(ref v) = fields.artist {
                t.set_artist(v.clone());
            }
            if let Some(ref v) = fields.album {
                t.set_album(v.clone());
            }
            if let Some(ref v) = fields.album_artist {
                t.insert_text(ItemKey::AlbumArtist, v.clone());
            }
            if let Some(ref v) = fields.genre {
                t.set_genre(v.clone());
            }
            if let Some(v) = fields.year {
                t.set_date(Timestamp {
                    year: v as u16,
                    ..Default::default()
                });
            }
            if let Some(v) = fields.track_number {
                t.set_track(v);
            }
            if let Some(v) = fields.disc_number {
                t.set_disk(v);
            }
            if let Some(ref lyrics) = fields.lyrics {
                let synchronized = fields.lyrics_synchronized.unwrap_or(false);
                let tag_type = t.tag_type();
                if synchronized && tag_type == lofty::tag::TagType::Id3v2 {
                    return Err(
                        "ID3v2 cannot preserve synchronized lyric timestamps".to_string()
                    );
                }
                // ID3v2 exposes a dedicated USLT frame rather than a generic
                // lyrics key. Vorbis comments and MP4 store the LRC text as-is.
                let key = if tag_type == lofty::tag::TagType::Id3v2 {
                    ItemKey::UnsyncLyrics
                } else {
                    ItemKey::Lyrics
                };
                t.insert_text(key, lyrics.clone());
            }
            Ok(())
        }
        None => Err("No tag found in file".to_string()),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Hand-builds a minimal FLAC: a STREAMINFO block followed by a
    /// VORBIS_COMMENT block carrying `comments` as "KEY=value" pairs.
    fn write_minimal_flac(path: &Path, comments: &[&str]) {
        let mut bytes = Vec::new();
        bytes.extend_from_slice(b"fLaC");

        // STREAMINFO is 34 bytes; only the 18-byte header matters here, the
        // trailing 16-byte MD5 can stay zero.
        let mut streaminfo = vec![0u8; 34];
        streaminfo[0..2].copy_from_slice(&4096u16.to_be_bytes());
        streaminfo[2..4].copy_from_slice(&4096u16.to_be_bytes());
        let mut packed: u64 = 0;
        packed |= (44100u64 & 0xFFFFF) << 44; // sample rate
        packed |= (1u64 & 0x7) << 41; // channels - 1
        packed |= (15u64 & 0x1F) << 36; // bits per sample - 1
        streaminfo[10..18].copy_from_slice(&packed.to_be_bytes());
        bytes.push(0x00); // STREAMINFO, not last
        bytes.extend_from_slice(&34u32.to_be_bytes()[1..]);
        bytes.extend_from_slice(&streaminfo);

        let mut vorbis = Vec::new();
        let vendor = b"flick-test";
        vorbis.extend_from_slice(&(vendor.len() as u32).to_le_bytes());
        vorbis.extend_from_slice(vendor);
        vorbis.extend_from_slice(&(comments.len() as u32).to_le_bytes());
        for comment in comments {
            vorbis.extend_from_slice(&(comment.len() as u32).to_le_bytes());
            vorbis.extend_from_slice(comment.as_bytes());
        }
        bytes.push(0x80 | 0x04); // VORBIS_COMMENT, last block
        bytes.extend_from_slice(&(vorbis.len() as u32).to_be_bytes()[1..]);
        bytes.extend_from_slice(&vorbis);

        std::fs::write(path, bytes).unwrap();
    }

    /// Hand-builds a minimal Ogg Opus stream: an OpusHead page followed by an
    /// OpusTags page carrying `comments` as "KEY=value" pairs.
    fn write_minimal_opus(path: &Path, comments: &[&str]) {
        fn ogg_page(header_type: u8, sequence: u32, packet: &[u8]) -> Vec<u8> {
            assert!(packet.len() < 255);
            let mut bytes = Vec::new();
            bytes.extend_from_slice(b"OggS");
            bytes.push(0); // version
            bytes.push(header_type);
            bytes.extend_from_slice(&0u64.to_le_bytes()); // granule position
            bytes.extend_from_slice(&1u32.to_le_bytes()); // stream serial
            bytes.extend_from_slice(&sequence.to_le_bytes());
            bytes.extend_from_slice(&0u32.to_le_bytes()); // checksum
            bytes.push(1); // one segment
            bytes.push(packet.len() as u8);
            bytes.extend_from_slice(packet);
            bytes
        }

        let mut opus_head = Vec::new();
        opus_head.extend_from_slice(b"OpusHead");
        opus_head.push(1); // version
        opus_head.push(2); // channels
        opus_head.extend_from_slice(&0u16.to_le_bytes()); // pre-skip
        opus_head.extend_from_slice(&48000u32.to_le_bytes());
        opus_head.extend_from_slice(&0i16.to_le_bytes()); // output gain
        opus_head.push(0); // mapping family

        let mut opus_tags = Vec::new();
        opus_tags.extend_from_slice(b"OpusTags");
        let vendor = b"flick-test";
        opus_tags.extend_from_slice(&(vendor.len() as u32).to_le_bytes());
        opus_tags.extend_from_slice(vendor);
        opus_tags.extend_from_slice(&(comments.len() as u32).to_le_bytes());
        for comment in comments {
            opus_tags.extend_from_slice(&(comment.len() as u32).to_le_bytes());
            opus_tags.extend_from_slice(comment.as_bytes());
        }

        let mut bytes = ogg_page(0x02, 0, &opus_head);
        bytes.extend_from_slice(&ogg_page(0x00, 1, &opus_tags));
        std::fs::write(path, bytes).unwrap();
    }

    /// Hand-builds a minimal PCM WAV with no tag chunk at all.
    fn write_minimal_wav(path: &Path) {
        let sample_rate: u32 = 8000;
        let channels: u16 = 1;
        let bits: u16 = 8;
        let data_len: u32 = 8;
        let byte_rate = sample_rate * channels as u32 * (bits as u32 / 8);
        let block_align = channels * (bits / 8);
        let fmt_len: u32 = 16;

        let mut bytes = Vec::new();
        bytes.extend_from_slice(b"RIFF");
        bytes.extend_from_slice(&(4 + (8 + fmt_len) + (8 + data_len)).to_le_bytes());
        bytes.extend_from_slice(b"WAVE");
        bytes.extend_from_slice(b"fmt ");
        bytes.extend_from_slice(&fmt_len.to_le_bytes());
        bytes.extend_from_slice(&1u16.to_le_bytes()); // PCM
        bytes.extend_from_slice(&channels.to_le_bytes());
        bytes.extend_from_slice(&sample_rate.to_le_bytes());
        bytes.extend_from_slice(&byte_rate.to_le_bytes());
        bytes.extend_from_slice(&block_align.to_le_bytes());
        bytes.extend_from_slice(&bits.to_le_bytes());
        bytes.extend_from_slice(b"data");
        bytes.extend_from_slice(&data_len.to_le_bytes());
        bytes.extend_from_slice(&vec![0u8; data_len as usize]);
        std::fs::write(path, bytes).unwrap();
    }

    #[test]
    fn write_tags_creates_id3_tag_on_bare_wav() {
        let dir = std::env::temp_dir().join(format!("flick_wav_{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let path = dir.join("blank.wav");
        write_minimal_wav(&path);

        let before = read_tags(path.to_string_lossy().to_string()).unwrap();
        assert!(before.title.is_none());
        assert!(before.comment.is_none());

        let result = write_tags(
            path.to_string_lossy().to_string(),
            TagEditFields {
                title: Some("Identified Title".into()),
                artist: Some("Identified Artist".into()),
                album: Some("Identified Album".into()),
                album_artist: Some("Identified Artist".into()),
                genre: Some("Electronic".into()),
                year: Some(1994),
                track_number: Some(3),
                disc_number: Some(1),
                lyrics: None,
                lyrics_synchronized: None,
            },
        )
        .unwrap();
        assert!(result.success, "write failed: {:?}", result.error);

        let after = read_tags(path.to_string_lossy().to_string()).unwrap();
        assert_eq!(after.title.as_deref(), Some("Identified Title"));
        assert_eq!(after.artist.as_deref(), Some("Identified Artist"));
        assert_eq!(after.album.as_deref(), Some("Identified Album"));
        assert_eq!(after.genre.as_deref(), Some("Electronic"));
        assert_eq!(after.year, Some(1994));
        assert_eq!(after.track_number, Some(3));
        assert_eq!(after.disc_number, Some(1));

        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn write_and_read_synchronized_lyrics_in_flac() {
        let dir = std::env::temp_dir().join(format!("flick_lyrics_{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let path = dir.join("lyrics.flac");
        write_minimal_flac(&path, &["TITLE=Test Title"]);
        let lrc = "[00:01.00]First line\n[00:02.50]Second line";

        let result = write_tags(
            path.to_string_lossy().to_string(),
            TagEditFields {
                title: None,
                artist: None,
                album: None,
                album_artist: None,
                genre: None,
                year: None,
                track_number: None,
                disc_number: None,
                lyrics: Some(lrc.to_string()),
                lyrics_synchronized: Some(true),
            },
        )
        .unwrap();
        assert!(result.success, "write failed: {:?}", result.error);

        let after = read_tags(path.to_string_lossy().to_string()).unwrap();
        assert_eq!(after.lyrics.as_deref(), Some(lrc));

        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn mp3_rejects_synchronized_lyrics_but_accepts_plain_lyrics() {
        let dir = std::env::temp_dir().join(format!("flick_mp3_lyrics_{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let path = dir.join("sample.mp3");

        let mut tag = id3::Tag::new();
        use id3::TagLike;
        tag.set_title("Mp3 Title");
        let mut bytes = Vec::new();
        tag.write_to(&mut bytes, id3::Version::Id3v24).unwrap();
        let mut frame = vec![0u8; 417];
        frame[..4].copy_from_slice(&[0xff, 0xfb, 0x90, 0x64]);
        for _ in 0..4 {
            bytes.extend_from_slice(&frame);
        }
        std::fs::write(&path, bytes).unwrap();

        let timed = write_tags(
            path.to_string_lossy().to_string(),
            TagEditFields {
                title: None,
                artist: None,
                album: None,
                album_artist: None,
                genre: None,
                year: None,
                track_number: None,
                disc_number: None,
                lyrics: Some("[00:01.00]Line".to_string()),
                lyrics_synchronized: Some(true),
            },
        )
        .unwrap();
        assert!(!timed.success);
        assert!(timed.error.unwrap().contains("timestamps"));

        let plain = write_tags(
            path.to_string_lossy().to_string(),
            TagEditFields {
                title: None,
                artist: None,
                album: None,
                album_artist: None,
                genre: None,
                year: None,
                track_number: None,
                disc_number: None,
                lyrics: Some("Plain line".to_string()),
                lyrics_synchronized: Some(false),
            },
        )
        .unwrap();
        assert!(plain.success, "write failed: {:?}", plain.error);
        let after = read_tags(path.to_string_lossy().to_string()).unwrap();
        assert_eq!(after.lyrics.as_deref(), Some("Plain line"));

        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn read_tags_from_bytes_reads_mp3_fields_and_rejects_dsd() {
        use id3::TagLike;
        let mut tag = id3::Tag::new();
        tag.set_title("Remote Title");
        tag.set_artist("Remote Artist");
        tag.set_album("Remote Album");
        let mut bytes = Vec::new();
        tag.write_to(&mut bytes, id3::Version::Id3v24).unwrap();
        let mut frame = vec![0u8; 417];
        frame[..4].copy_from_slice(&[0xff, 0xfb, 0x90, 0x64]);
        for _ in 0..4 {
            bytes.extend_from_slice(&frame);
        }

        let tags = read_tags_from_bytes(bytes, "mp3".to_string()).unwrap();
        assert_eq!(tags.title.as_deref(), Some("Remote Title"));
        assert_eq!(tags.artist.as_deref(), Some("Remote Artist"));
        assert_eq!(tags.album.as_deref(), Some("Remote Album"));

        assert!(read_tags_from_bytes(vec![0, 1, 2, 3], "dsf".to_string()).is_err());
        assert!(read_tags_from_bytes(vec![1, 2, 3, 4], "mp3".to_string()).is_err());
    }

    #[test]
    fn read_tags_exposes_date_copyright_and_label() {
        let dir = std::env::temp_dir().join(format!("flick_meta_{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let path = dir.join("sample.flac");
        write_minimal_flac(
            &path,
            &[
                "TITLE=Test Title",
                "ARTIST=Test Artist",
                "ALBUM=Test Album",
                "ALBUMARTIST=Test Album Artist",
                "GENRE=Jazz",
                "DATE=2024-03-15",
                "COPYRIGHT=2024 Test Label",
                "LABEL=Test Label",
                "COMMENT=Reference note",
                "TRACKNUMBER=7",
                "DISCNUMBER=2",
            ],
        );

        let tags = read_tags(path.to_string_lossy().to_string()).unwrap();

        assert_eq!(tags.title.as_deref(), Some("Test Title"));
        assert_eq!(tags.artist.as_deref(), Some("Test Artist"));
        assert_eq!(tags.album.as_deref(), Some("Test Album"));
        assert_eq!(tags.genre.as_deref(), Some("Jazz"));
        // DATE drives the year fallback even without a YEAR tag.
        assert_eq!(tags.year, Some(2024));
        assert_eq!(tags.date.as_deref(), Some("2024-03-15"));
        assert_eq!(tags.copyright.as_deref(), Some("2024 Test Label"));
        assert_eq!(tags.label.as_deref(), Some("Test Label"));
        assert_eq!(tags.comment.as_deref(), Some("Reference note"));
        assert_eq!(tags.track_number, Some(7));
        assert_eq!(tags.disc_number, Some(2));

        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn read_tags_reads_opus_comment() {
        let dir = std::env::temp_dir().join(format!("flick_opus_{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let path = dir.join("sample.opus");
        write_minimal_opus(
            &path,
            &[
                "TITLE=Opus Title",
                "COMMENT=Reference note for the opus file",
            ],
        );

        let original = std::fs::read(&path).unwrap();
        let tags = read_tags(path.to_string_lossy().to_string()).unwrap();

        assert_eq!(std::fs::read(&path).unwrap(), original);
        assert_eq!(tags.title.as_deref(), Some("Opus Title"));
        assert_eq!(
            tags.comment.as_deref(),
            Some("Reference note for the opus file")
        );

        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn read_tags_keeps_multiple_comments_and_line_breaks() {
        let dir = std::env::temp_dir().join(format!("flick_comment_{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let comments = [
            "COMMENT=Line one\nLine two",
            "COMMENT=   ",
            "COMMENT=Second note ünïcode 日本語",
        ];
        for extension in ["flac", "opus"] {
            let path = dir.join(format!("sample.{extension}"));
            if extension == "flac" {
                write_minimal_flac(&path, &comments);
            } else {
                write_minimal_opus(&path, &comments);
            }

            let tags = read_tags(path.to_string_lossy().to_string()).unwrap();

            assert_eq!(
                tags.comment.as_deref(),
                Some("Line one\nLine two\n\nSecond note ünïcode 日本語"),
                "{extension}"
            );
        }

        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn read_tags_ignores_absent_blank_and_description_only_opus_comments() {
        let dir = std::env::temp_dir().join(format!("flick_no_comment_{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let path = dir.join("sample.opus");
        for comments in [
            vec![],
            vec!["COMMENT= \t\r\n"],
            vec!["DESCRIPTION=This is not a COMMENT tag"],
        ] {
            write_minimal_opus(&path, &comments);
            let tags = read_tags(path.to_string_lossy().to_string()).unwrap();
            assert!(tags.comment.is_none(), "{comments:?}");
        }

        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn read_tags_reads_mp3_comments() {
        use id3::TagLike;

        let mut tag = id3::Tag::new();
        tag.set_title("Mp3 Title");
        for (description, text) in [("", "First note"), ("Reference", "Second note 日本語")] {
            tag.add_frame(id3::Frame::with_content(
                "COMM",
                id3::Content::Comment(id3::frame::Comment {
                    lang: "eng".into(),
                    description: description.into(),
                    text: text.into(),
                }),
            ));
        }
        let mut bytes = Vec::new();
        tag.write_to(&mut bytes, id3::Version::Id3v24).unwrap();
        // Four MPEG-1 Layer III frames at 128 kbps / 44.1 kHz.
        let mut frame = vec![0u8; 417];
        frame[..4].copy_from_slice(&[0xff, 0xfb, 0x90, 0x64]);
        for _ in 0..4 {
            bytes.extend_from_slice(&frame);
        }

        let dir = std::env::temp_dir().join(format!("flick_mp3_comment_{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let path = dir.join("sample.mp3");
        std::fs::write(&path, bytes).unwrap();
        let tags = read_tags(path.to_string_lossy().to_string()).unwrap();

        assert_eq!(tags.title.as_deref(), Some("Mp3 Title"));
        assert_eq!(
            tags.comment.as_deref(),
            Some("First note\n\nSecond note 日本語")
        );

        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn read_tags_reads_dsf_comments() {
        let mut tag = id3::Tag::new();
        use id3::TagLike;
        tag.set_title("Dsf Title");
        tag.add_frame(id3::Frame::with_content(
            "COMM",
            id3::Content::Comment(id3::frame::Comment {
                lang: "eng".into(),
                description: String::new(),
                text: "Dsf note\nSecond line".into(),
            }),
        ));
        let mut id3_bytes = Vec::new();
        tag.write_to(&mut id3_bytes, id3::Version::Id3v24).unwrap();

        // DSF header + fmt + data, followed by the ID3 metadata at byte 96.
        let mut bytes = Vec::new();
        bytes.extend_from_slice(b"DSD ");
        bytes.extend_from_slice(&28u64.to_le_bytes());
        bytes.extend_from_slice(&(96 + id3_bytes.len() as u64).to_le_bytes());
        bytes.extend_from_slice(&96u64.to_le_bytes());
        bytes.extend_from_slice(b"fmt ");
        bytes.extend_from_slice(&52u64.to_le_bytes());
        for field in [1u32, 0, 2, 2, 2_822_400, 1] {
            bytes.extend_from_slice(&field.to_le_bytes());
        }
        bytes.extend_from_slice(&16u64.to_le_bytes()); // samples per channel
        bytes.extend_from_slice(&4096u32.to_le_bytes()); // block size
        bytes.extend_from_slice(&0u32.to_le_bytes()); // reserved
        bytes.extend_from_slice(b"data");
        bytes.extend_from_slice(&16u64.to_le_bytes());
        bytes.extend_from_slice(&[0x69; 4]);
        bytes.extend_from_slice(&id3_bytes);

        let dir = std::env::temp_dir().join(format!("flick_dsf_comment_{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let path = dir.join("sample.dsf");
        std::fs::write(&path, bytes).unwrap();
        let tags = read_tags(path.to_string_lossy().to_string()).unwrap();

        assert_eq!(tags.title.as_deref(), Some("Dsf Title"));
        assert_eq!(tags.comment.as_deref(), Some("Dsf note\nSecond line"));

        let _ = std::fs::remove_dir_all(&dir);
    }

    /// Minimal DSDIFF container (FRM8 + DSD + ID3 chunks) exercising the
    /// non-lofty DSD branch of read_tags.
    #[test]
    fn read_tags_parses_dff_id3_tag() {
        let mut tag = id3::Tag::new();
        use id3::TagLike;
        tag.set_title("Dsd Title");
        tag.set_artist("Dsd Artist");
        tag.set_genre("Ambient");
        tag.set_year(2021);
        tag.set_track(3);
        tag.set_disc(1);
        tag.set_date_recorded(id3::Timestamp {
            year: 2021,
            month: Some(6),
            day: Some(1),
            hour: None,
            minute: None,
            second: None,
        });
        tag.set_text("TCOP", "2021 Dsd Label");
        tag.set_text("TPUB", "Dsd Label");
        tag.add_frame(id3::Frame::with_content(
            "COMM",
            id3::Content::Comment(id3::frame::Comment {
                lang: "eng".into(),
                description: String::new(),
                text: "Dsd note".into(),
            }),
        ));
        let mut id3_bytes = Vec::new();
        tag.write_to(&mut id3_bytes, id3::Version::Id3v24).unwrap();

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
        bytes.extend_from_slice(&id3_bytes);

        let dir = std::env::temp_dir().join(format!("flick_dff_{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let path = dir.join("track.dff");
        std::fs::write(&path, &bytes).unwrap();

        let tags = read_tags(path.to_string_lossy().to_string()).unwrap();

        assert_eq!(tags.title.as_deref(), Some("Dsd Title"));
        assert_eq!(tags.artist.as_deref(), Some("Dsd Artist"));
        assert_eq!(tags.genre.as_deref(), Some("Ambient"));
        assert_eq!(tags.year, Some(2021));
        assert_eq!(tags.track_number, Some(3));
        assert_eq!(tags.disc_number, Some(1));
        assert_eq!(tags.date.as_deref(), Some("2021-06-01"));
        assert_eq!(tags.copyright.as_deref(), Some("2021 Dsd Label"));
        assert_eq!(tags.label.as_deref(), Some("Dsd Label"));
        assert_eq!(tags.comment.as_deref(), Some("Dsd note"));

        let _ = std::fs::remove_dir_all(&dir);
    }
}
