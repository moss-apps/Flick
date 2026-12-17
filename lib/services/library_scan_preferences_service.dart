import 'package:shared_preferences/shared_preferences.dart';

const int kIgnoredTrackMinSizeBytes = 500 * 1024;
const int kIgnoredTrackMinDurationMs = 60 * 1000;

/// Synthetic folder identity used for songs discovered through the device-wide
/// MediaStore audio index. It never corresponds to a SAF tree URI.
const String kAutomaticLibraryFolderUri = 'flick://automatic-library';

bool isAutomaticLibraryFolderUri(String? uri) =>
    uri?.trim().toLowerCase() == kAutomaticLibraryFolderUri;

/// Common Android system-audio directory names. Automatic discovery skips
/// these by default unless the user turns off system-sound filtering; manual
/// folder scans are never affected.
const Set<String> kDefaultNonMusicFolderNames = {
  'ringtones',
  'notifications',
  'alarms',
  'voice recorder',
  'voice recordings',
  'recordings',
  'sound recorder',
  'sound_recorder',
  'system sounds',
};

String _normalizeIgnorePath(String path) {
  var normalized = path.replaceAll('\\', '/').replaceAll(RegExp(r'/+'), '/');
  if (normalized.length > 1 && normalized.endsWith('/')) {
    normalized = normalized.substring(0, normalized.length - 1);
  }
  return normalized.toLowerCase();
}

bool _pathWithinFolder(String path, String folder) {
  final normalizedPath = _normalizeIgnorePath(path);
  final normalizedFolder = _normalizeIgnorePath(folder);
  if (normalizedFolder.isEmpty) return false;
  return normalizedPath == normalizedFolder ||
      normalizedPath.startsWith('$normalizedFolder/');
}

/// Whether automatic discovery should skip [filePath] under [preferences].
bool isAutomaticDiscoveryPathExcluded(
  String? filePath,
  LibraryScanPreferences preferences,
) {
  if (filePath == null || filePath.isEmpty) return false;
  final path = _normalizeIgnorePath(filePath);
  for (final excluded in preferences.automaticDiscoveryExcludedPaths) {
    if (_pathWithinFolder(path, excluded)) return true;
  }
  if (!preferences.automaticDiscoveryExcludeSystemAudio) return false;
  final segments = path.split('/');
  for (final segment in segments) {
    if (kDefaultNonMusicFolderNames.contains(segment)) return true;
  }
  return false;
}

class LibraryScanPreferences {
  final bool filterNonMusicFilesAndFolders;
  final bool ignoreTracksSmallerThan500Kb;
  final bool ignoreTracksShorterThan60Seconds;
  final bool createPlaylistsFromM3uFiles;
  final bool useDeepScan;
  final bool preloadAudioData;
  final bool progressiveScanCompletion;
  final bool automaticDiscoveryEnabled;
  final bool automaticDiscoveryExcludeSystemAudio;
  final List<String> automaticDiscoveryExcludedPaths;

  const LibraryScanPreferences({
    this.filterNonMusicFilesAndFolders = true,
    this.ignoreTracksSmallerThan500Kb = false,
    this.ignoreTracksShorterThan60Seconds = false,
    this.createPlaylistsFromM3uFiles = false,
    this.useDeepScan = false,
    this.preloadAudioData = false,
    this.progressiveScanCompletion = true,
    this.automaticDiscoveryEnabled = false,
    this.automaticDiscoveryExcludeSystemAudio = true,
    this.automaticDiscoveryExcludedPaths = const [],
  });

  LibraryScanPreferences copyWith({
    bool? filterNonMusicFilesAndFolders,
    bool? ignoreTracksSmallerThan500Kb,
    bool? ignoreTracksShorterThan60Seconds,
    bool? createPlaylistsFromM3uFiles,
    bool? useDeepScan,
    bool? preloadAudioData,
    bool? progressiveScanCompletion,
    bool? automaticDiscoveryEnabled,
    bool? automaticDiscoveryExcludeSystemAudio,
    List<String>? automaticDiscoveryExcludedPaths,
  }) {
    return LibraryScanPreferences(
      filterNonMusicFilesAndFolders:
          filterNonMusicFilesAndFolders ?? this.filterNonMusicFilesAndFolders,
      ignoreTracksSmallerThan500Kb:
          ignoreTracksSmallerThan500Kb ?? this.ignoreTracksSmallerThan500Kb,
      ignoreTracksShorterThan60Seconds:
          ignoreTracksShorterThan60Seconds ??
          this.ignoreTracksShorterThan60Seconds,
      createPlaylistsFromM3uFiles:
          createPlaylistsFromM3uFiles ?? this.createPlaylistsFromM3uFiles,
      useDeepScan: useDeepScan ?? this.useDeepScan,
      preloadAudioData: preloadAudioData ?? this.preloadAudioData,
      progressiveScanCompletion:
          progressiveScanCompletion ?? this.progressiveScanCompletion,
      automaticDiscoveryEnabled:
          automaticDiscoveryEnabled ?? this.automaticDiscoveryEnabled,
      automaticDiscoveryExcludeSystemAudio:
          automaticDiscoveryExcludeSystemAudio ??
          this.automaticDiscoveryExcludeSystemAudio,
      automaticDiscoveryExcludedPaths:
          automaticDiscoveryExcludedPaths ??
          this.automaticDiscoveryExcludedPaths,
    );
  }
}

class LibraryScanPreferencesService {
  static const _filterNonMusicKey = 'library_scan_filter_non_music';
  static const _ignoreSmallTracksKey = 'library_scan_ignore_small_tracks';
  static const _ignoreShortTracksKey = 'library_scan_ignore_short_tracks';
  static const _createPlaylistsKey = 'library_scan_create_m3u_playlists';
  static const _useDeepScanKey = 'library_scan_use_deep_scan';
  static const _preloadAudioDataKey = 'library_scan_preload_audio_data';
  static const _progressiveScanCompletionKey =
      'library_scan_progressive_completion';

  Future<LibraryScanPreferences> getPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    return LibraryScanPreferences(
      filterNonMusicFilesAndFolders: prefs.getBool(_filterNonMusicKey) ?? true,
      ignoreTracksSmallerThan500Kb:
          prefs.getBool(_ignoreSmallTracksKey) ?? false,
      ignoreTracksShorterThan60Seconds:
          prefs.getBool(_ignoreShortTracksKey) ?? false,
      createPlaylistsFromM3uFiles: prefs.getBool(_createPlaylistsKey) ?? false,
      useDeepScan: prefs.getBool(_useDeepScanKey) ?? false,
      preloadAudioData: prefs.getBool(_preloadAudioDataKey) ?? false,
      progressiveScanCompletion:
          prefs.getBool(_progressiveScanCompletionKey) ?? true,
      automaticDiscoveryEnabled:
          prefs.getBool(kAutomaticDiscoveryEnabledKey) ?? false,
      automaticDiscoveryExcludeSystemAudio:
          prefs.getBool(kAutomaticExcludeSystemKey) ?? true,
      automaticDiscoveryExcludedPaths:
          prefs.getStringList(kAutomaticExcludedPathsKey) ?? const [],
    );
  }

  Future<void> setFilterNonMusicFilesAndFolders(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_filterNonMusicKey, value);
  }

  Future<void> setIgnoreTracksSmallerThan500Kb(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_ignoreSmallTracksKey, value);
  }

  Future<void> setIgnoreTracksShorterThan60Seconds(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_ignoreShortTracksKey, value);
  }

  Future<void> setCreatePlaylistsFromM3uFiles(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_createPlaylistsKey, value);
  }

  Future<void> setUseDeepScan(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_useDeepScanKey, value);
  }

  Future<void> setPreloadAudioData(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_preloadAudioDataKey, value);
  }

  Future<void> setProgressiveScanCompletion(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_progressiveScanCompletionKey, value);
  }
}

const String kAutomaticDiscoveryEnabledKey =
    'library_scan_automatic_discovery_enabled';
const String kAutomaticExcludeSystemKey =
    'library_scan_automatic_exclude_system_audio';
const String kAutomaticExcludedPathsKey =
    'library_scan_automatic_excluded_paths';

/// Persistence for the automatic library source, kept separate from the
/// folder-scan preference contract so existing test doubles stay compatible.
class AutomaticLibraryPreferencesService {
  Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(kAutomaticDiscoveryEnabledKey) ?? false;
  }

  Future<void> setEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kAutomaticDiscoveryEnabledKey, value);
  }

  Future<void> setExcludeSystemAudio(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kAutomaticExcludeSystemKey, value);
  }

  Future<List<String>> getExcludedPaths() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(kAutomaticExcludedPathsKey) ?? const [];
  }

  Future<void> setExcludedPaths(List<String> paths) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(kAutomaticExcludedPathsKey, paths);
  }

  Future<void> addExcludedPath(String path) async {
    final normalized = _normalizeIgnorePath(path);
    if (normalized.isEmpty) return;
    final current = await getExcludedPaths();
    if (current.any((p) => _normalizeIgnorePath(p) == normalized)) return;
    await setExcludedPaths([...current, path]);
  }

  Future<void> removeExcludedPath(String path) async {
    final target = _normalizeIgnorePath(path);
    final current = await getExcludedPaths();
    await setExcludedPaths(
      current.where((p) => _normalizeIgnorePath(p) != target).toList(),
    );
  }
}
