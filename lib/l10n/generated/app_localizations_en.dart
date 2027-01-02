// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appRouterTitle => 'App Router';

  @override
  String get appRouterSubtitle =>
      'Experimental · Play another app through Flick’s USB output.';

  @override
  String get appRouterRoutingSection => 'Routing';

  @override
  String get appRouterOptionsSection => 'Options';

  @override
  String get appRouterEnable => 'Enable App Router';

  @override
  String get appRouterEnableHint =>
      'Shows the controls. You still start each session manually.';

  @override
  String get appRouterSilencePhoneOutput =>
      'Silence phone output while routing';

  @override
  String get appRouterPhoneOutputSummary =>
      'Sets Android Media volume to zero, which also affects other apps. DAC volume stays the same.';

  @override
  String get appRouterSilencePhoneOutputHint =>
      'Sets Android Media volume to zero, not DAC volume. Other media apps are silenced too. Restores the previous level on Stop unless you change volume or audio outputs. Change this before starting.';

  @override
  String get appRouterPhoneOutputSilenced =>
      'Android media output silenced · DAC volume unchanged';

  @override
  String get appRouterUnavailable =>
      'Requires Android 10 or newer and a compatible USB DAC.';

  @override
  String get appRouterEchoTitle => 'Check for sound from the phone';

  @override
  String get appRouterEchoWarning =>
      'Android copies audio instead of replacing normal output. If both the phone and DAC sound, use the optional phone-output silencing or lower Android Media volume to zero. The source app keeps playing after Stop or DAC disconnection.';

  @override
  String get appRouterCaptureExplanation =>
      'Only audio that the selected app allows Android to capture can be routed. Android may mix or resample it before Flick receives it. This is not verified source-to-DAC bit-perfect playback, and latency makes it unsuitable for video.';

  @override
  String get appRouterSource => 'Music app';

  @override
  String get appRouterChooseSource => 'Choose an app';

  @override
  String get appRouterDac => 'USB DAC';

  @override
  String get appRouterChooseDac => 'Choose a connected DAC';

  @override
  String get appRouterNoDacs => 'No USB DAC found. Connect one, then refresh.';

  @override
  String get appRouterRefresh => 'Refresh DACs';

  @override
  String get appRouterFormat => 'Capture: 48 kHz · 16-bit · stereo PCM';

  @override
  String get appRouterSourceUnverified => 'Source fidelity unverified';

  @override
  String appRouterDacRate(int rate) {
    return 'DAC: $rate Hz';
  }

  @override
  String appRouterBufferFill(int buffer) {
    return 'Buffer: $buffer ms';
  }

  @override
  String get appRouterNoAudio =>
      'Only silence has arrived so far. Start music in the selected app. If phone-output silencing is enabled, stop routing, turn it off and retry; some devices also silence capture. Otherwise, the app or device may block capture.';

  @override
  String get appRouterStop => 'Stop routing';

  @override
  String get appRouterStart => 'Start routing';

  @override
  String get appRouterStartHint =>
      'Grant Android audio access and capture permission, then play in the selected app.';

  @override
  String get appRouterAfterStart =>
      'Then open your music app and play there. Flick’s playback stays stopped until you stop routing and explicitly play in Flick again.';

  @override
  String get appRouterHowItWorks => 'How routing works';

  @override
  String get appRouterPermissions =>
      'Android will ask for audio access (labelled microphone) and capture consent. Flick captures playback only, not the microphone. Nothing is saved or sent over the network.';

  @override
  String get appRouterPermissionDenied =>
      'Audio capture or USB permission was not granted.';

  @override
  String get appRouterSearchApps => 'Search installed apps';

  @override
  String get appRouterNoApps => 'No matching apps.';

  @override
  String get appRouterCheckingPermissions =>
      'Checking audio and USB permissions…';

  @override
  String get appRouterPreparing => 'Stopping Flick playback…';

  @override
  String get appRouterConsent => 'Waiting for Android consent…';

  @override
  String get appRouterStarting => 'Starting audio capture…';

  @override
  String get appRouterCapturing => 'Routing audio';

  @override
  String get appRouterStopping => 'Stopping and releasing USB…';

  @override
  String get appRouterFailed => 'Routing stopped with an error';

  @override
  String get appRouterStopped => 'Not routing';

  @override
  String get appRouterEnableRequired =>
      'Enable App Router on Android 10 or newer first.';

  @override
  String get appRouterAlreadyRunning =>
      'An App Router session is already starting or running.';

  @override
  String get appRouterStopBeforeChanging =>
      'Stop App Router before changing phone-output silencing.';

  @override
  String get appRouterSaveFailed => 'Could not save the App Router setting.';

  @override
  String get appRouterDiagnosticsTitle => 'Session diagnostics';

  @override
  String get appRouterDiagnosticsHint =>
      'Copy device, app and stream details—no audio or track information. The last session is kept only while Flick’s process is running. Review the report before sharing.';

  @override
  String get appRouterDiagnosticsEmpty =>
      'Start a routing session to collect diagnostics. Copying never starts playback or capture.';

  @override
  String get appRouterDiagnosticsCurrent => 'Current session';

  @override
  String get appRouterDiagnosticsLast => 'Last session';

  @override
  String appRouterDiagnosticsSummary(
    int seconds,
    String underruns,
    String dropped,
  ) {
    return '$seconds s · Underruns: $underruns · Dropped samples: $dropped';
  }

  @override
  String get appRouterCopyDiagnostics => 'Copy diagnostics';

  @override
  String get appRouterDiagnosticsCopied => 'App Router diagnostics copied';

  @override
  String get lockScreenVisualizerTitle => 'Lock-screen visualizer';

  @override
  String get lockScreenVisualizerDescription =>
      'Show only a smooth, full-screen visualizer on pure black over the lock screen. AOD-style, not system AOD. Your device stays locked. Does not open automatically.';

  @override
  String get lockScreenVisualizerOpen => 'Open visualizer screen';

  @override
  String get lockScreenVisualizerInstructions =>
      'Open here, then lock and wake your phone. Uses your visualizer style, colors, frequency and movement. Tap or use Back to close. Normal screen timeout still applies; no animation on system AOD.';

  @override
  String get lockScreenVisualizerHint =>
      'Tap or use Back to close. Your device stays locked. This view does not animate on system AOD.';

  @override
  String get lockScreenVisualizerNoTrack =>
      'Play a song in Flick to see its spectrum.';

  @override
  String get lockScreenVisualizerPaused => 'Playback paused';

  @override
  String get lockScreenVisualizerOpenFailed =>
      'Could not open. Keep Flick unlocked, use Standard (just_audio) or Flick\'s High Quality Engine PCM, and allow microphone access if requested.';

  @override
  String get lockScreenVisualizerSimulatedTitle =>
      'Simulated AOD (experimental)';

  @override
  String get lockScreenVisualizerSimulatedDescription =>
      'Wakes the display when you lock it while a song is playing and shows the same visualizer. This is not the system AOD: the screen stays on, uses more battery, and needs Display over other apps. Stops after 30 minutes or on low battery.';

  @override
  String get lockScreenVisualizerSimulatedPermission =>
      'Allow Display over other apps in system settings to use Simulated AOD.';

  @override
  String get tourCore => 'Find & play music';

  @override
  String get tourLibrary => 'Library tools';

  @override
  String get tourPlayer => 'Player & queue';

  @override
  String get tourAppearance => 'Make Flick yours';

  @override
  String get tourAudio => 'Audio & output';

  @override
  String get tourGuides => 'Explore guides';

  @override
  String get tourPickerBody =>
      'Choose a short guide. Try the real controls, or continue at your own pace.';

  @override
  String get tourWelcomeTitle => 'Your music, one step away';

  @override
  String get tourWelcomeBody =>
      'Find a song, play it, and meet your player. You can use the real controls, continue without trying them, or leave at any time.';

  @override
  String get tourAddBody =>
      'Choose a music folder to scan just that folder. You can cancel the picker or continue without adding anything. Songs and player controls will be here when your library is ready.';

  @override
  String get tourSearchBody =>
      'Type a song or artist into the highlighted search field. Search lives in its own tab when you add it to your navigation. Continue if you would rather browse.';

  @override
  String get tourPlayTitle => 'Pick something to play';

  @override
  String get tourPlayBody =>
      'Tap a song you want to hear. The guide moves on when playback starts. Nothing starts automatically; if music is unavailable or playback fails, you can still continue.';

  @override
  String get tourMiniBody =>
      'The mini player follows your music. Tap it to open the full player, or use Open player below. A song must be loaded first; you can continue without one.';

  @override
  String get tourFullBody =>
      'Use the player to pause, skip, and seek. Queue, lyrics, and other actions depend on your chosen layout. The guide will not change your volume, queue, or audio settings.';

  @override
  String get tourFinishTitle => 'Take it from here';

  @override
  String get tourFinishBody =>
      'Done closes this guide. Explore another guide whenever you like, or find them again in Settings → App info → Interactive Tutorial.';

  @override
  String get tourSortBody =>
      'Open the highlighted sort control to explore sorting and filters. Opening it is enough for this guide; no need to change your library view.';

  @override
  String get tourActionsBody =>
      'Long-press a song for its actions, including Play next, queue, and song information. Opening the menu does not change your queue. Continue if there are no songs yet.';

  @override
  String get tourPlaylistsBody =>
      'Find Playlists in the library menu or your customized navigation. Use a song’s actions to add it to a playlist. Read the playlist guide for the full workflow.';

  @override
  String get tourQueueBody =>
      'Open Queue from the full player to see upcoming songs. Its button depends on your layout. You can look without reordering or removing anything.';

  @override
  String get tourLyricsBody =>
      'Open Lyrics in the full player if your layout includes it. Lyrics are not available for every song. Continue or read the manual if the control or lyrics are unavailable.';

  @override
  String get tourNavBody =>
      'Long-press the navigation bar to customize it, or open Navigation settings below. Choose your own tabs and order; this guide never changes them for you.';

  @override
  String get tourPlayerLayoutTitle => 'A player that fits you';

  @override
  String get tourLayoutBody =>
      'Explore Player layout to choose how your player looks and which actions it shows. Changes are optional and yours to make.';

  @override
  String get tourOutputTitle => 'Know your output';

  @override
  String get tourOutputBody =>
      'Audio settings show the available output paths. USB DAC and device hi-res support depend on connected hardware. This guide does not enable a mode or promise bit-perfect output; check the player’s output indicator.';

  @override
  String get tourDspTitle => 'Shape sound deliberately';

  @override
  String get tourDspBody =>
      'The equalizer and other DSP tools are optional. Processing changes the signal and is bypassed in bit-perfect mode. Explore the controls without enabling anything, and adjust to taste.';

  @override
  String get tourNotNow => 'Not now';

  @override
  String get tourEnd => 'End tour';

  @override
  String get tourStart => 'Start tour';

  @override
  String get tourContinue => 'Continue';

  @override
  String get tourUseCurrent => 'Use the current song';

  @override
  String get tourReadMore => 'Read this in the manual';

  @override
  String get tourOpenNavigation => 'Open Navigation settings';

  @override
  String get tourOpenLayout => 'Open Player layout';

  @override
  String get tourOpenAudio => 'Open Audio settings';

  @override
  String get tourActionConfirmed => 'Got it. On to the next step.';

  @override
  String get tourUnavailable =>
      'Control not visible? You can continue, or use the manual below.';

  @override
  String get onboardingShowMeAround => 'Show me around';

  @override
  String get onboardingStartListening => 'Start listening';

  @override
  String get onboardingExplore => 'Explore Flick';

  @override
  String get musicImportChooseFolder => 'Choose music folder';

  @override
  String get musicImportChooseAnother => 'Choose another folder';

  @override
  String get musicImportPrivacy =>
      'Flick can find music through Android\'s media library, or scan folders you choose. Manage sources later in Settings.';

  @override
  String get musicImportPicking =>
      'Choose a folder in the system picker. You can cancel and come back later.';

  @override
  String get musicImportScanning =>
      'Scanning your music. You can keep exploring while it runs.';

  @override
  String get musicImportStopping => 'Stopping the scan…';

  @override
  String get musicImportEmpty =>
      'No supported music found. Try another source or folder.';

  @override
  String get musicImportCancelled =>
      'Import cancelled. Any songs already imported stay in your library. Try again whenever you like.';

  @override
  String get musicImportUnavailable =>
      'This folder is unavailable. Reconnect the storage and retry, or choose the folder again to restore access.';

  @override
  String get musicImportFailed =>
      'Could not import this folder. Check that it is accessible, then retry or choose another folder.';

  @override
  String get musicImportOverlapping =>
      'This folder overlaps one already in your library. Choose a different folder, or rescan the existing one in Settings.';

  @override
  String get musicImportBusy =>
      'Another library task is running. Wait for it to finish or stop it before importing.';

  @override
  String get musicImportInterrupted =>
      'The last import was interrupted. Retry to scan this folder again, or choose another folder.';

  @override
  String musicImportLibraryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs in your library.',
      one: '1 song in your library.',
      zero: 'No songs in your library yet.',
    );
    return '$_temp0';
  }

  @override
  String musicImportFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs found',
      one: '1 song found',
    );
    return '$_temp0';
  }

  @override
  String musicImportProcessed(int processed, int total) {
    return '$processed of $total files processed';
  }

  @override
  String get filipinoDonationNote => 'Thank you for supporting Flick.';

  @override
  String get playingLabel => 'Playing';

  @override
  String get aDraggableOverlayShowsWhileUsing =>
      'A draggable overlay shows while using other apps';

  @override
  String get aLittleRecordOfWhatStayed =>
      'A little record of what stayed on repeat.';

  @override
  String get aNewerFlickBuildIsOn =>
      'A newer Flick build is on the Play Store.';

  @override
  String get aPlaylistWithThisNameAlready =>
      'A playlist with this name already exists';

  @override
  String get aPremiumMusicPlayerWithCustom =>
      'A premium music player with custom UAC 2.0 powered by Rust for the best audio experience.';

  @override
  String get aSmoothContinuousWaveAcrossFrequencies =>
      'A smooth continuous wave across frequencies';

  @override
  String get aSongWithALongTitle => 'A song with a long title to preview';

  @override
  String get aSwipeGestureWhenConfigured =>
      'A swipe gesture (when configured) toggles an inline visualizer inside the mini player.';

  @override
  String get aTighterMixOfFavoritesAnd =>
      'A tighter mix of favorites and the songs you keep circling back to.';

  @override
  String get aWeekAndCountingYourDedication =>
      'A week and counting — your dedication shows.';

  @override
  String get aaudio => 'AAudio';

  @override
  String get aaudioAndroid81 => 'AAudio (Android 8.1+)';

  @override
  String get aaudioWithOpenslEsFallbackDefault =>
      'AAudio with OpenSL ES fallback (default)';

  @override
  String get about => 'About';

  @override
  String get aboutFlickPlayer => 'About Flick Player';

  @override
  String get aboutThisAlbum => 'About this album';

  @override
  String get aboutThem => 'About them';

  @override
  String get absoluteVolumeSync => 'Absolute Volume Sync';

  @override
  String get accentColor => 'Accent Color';

  @override
  String get accuraterip => 'AccurateRip';

  @override
  String achieved(Object arg1) {
    return 'Achieved $arg1';
  }

  @override
  String get achievementUnlocked => 'ACHIEVEMENT UNLOCKED';

  @override
  String get activateFallback => 'Activate Fallback';

  @override
  String get active => 'Active';

  @override
  String activeBands(Object activeCount) {
    return '$activeCount active bands';
  }

  @override
  String get activeDays => 'Active days';

  @override
  String get activeQueue => 'Active Queue';

  @override
  String get adaptive => 'Adaptive';

  @override
  String get add => 'Add';

  @override
  String get addANextTrackButton => 'Add a next-track button';

  @override
  String get addAPreviousTrackButton => 'Add a previous-track button';

  @override
  String get addAtLeastOneLyricLine => 'Add at least one lyric line first.';

  @override
  String get addDescription => 'Add Description';

  @override
  String get addDescription2 => 'Add description';

  @override
  String get addMusicFolder => 'Add Music Folder';

  @override
  String get addMusicFoldersInSettings => 'Add music folders in Settings';

  @override
  String get addMusicWithAlbumTagsTo =>
      'Add music with album tags to see them here';

  @override
  String get addMusicWithArtistTagsTo =>
      'Add music with artist tags to see them here';

  @override
  String get addServer => 'Add Server';

  @override
  String get addSongsFromThePlayerMenu => 'Add songs from the player menu';

  @override
  String get addSongsFromThePlayerOr =>
      'Add songs from the player or song actions menu.';

  @override
  String addSongsToPlaylist(Object arg1) {
    return 'Add $arg1 songs to playlist';
  }

  @override
  String addSongsToPlaylist2(Object arg1) {
    return 'Add $arg1 Songs to Playlist';
  }

  @override
  String get addTheSearchTabVia =>
      'Add the Search tab via long-press on the nav bar → Bottom Bar Settings.';

  @override
  String get addToFavorites => 'Add to favorites';

  @override
  String get addToFavorites2 => 'Add to Favorites';

  @override
  String get addToPlaylist => 'Add to playlist';

  @override
  String get addToPlaylist2 => 'Add to Playlist';

  @override
  String get addToQueue => 'Add to Queue';

  @override
  String get addToQueue2 => 'Add to queue';

  @override
  String addedSongsTo(Object arg1, Object arg2) {
    return 'Added $arg1 songs to \"$arg2\"';
  }

  @override
  String addedSongsTo2(Object arg1, Object playlistName) {
    return 'Added $arg1 songs to $playlistName';
  }

  @override
  String addedSongsToFavorites(Object arg1) {
    return 'Added $arg1 songs to favorites';
  }

  @override
  String addedSongsToFavorites3(Object arg1) {
    return 'Added $arg1 songs to favorites';
  }

  @override
  String addedTo(Object arg1) {
    return 'Added to $arg1';
  }

  @override
  String addedTo2(Object arg1) {
    return 'Added to \"$arg1\"';
  }

  @override
  String get addedToFavorites => 'Added to favorites';

  @override
  String addedToFavorites2(Object arg1) {
    return 'Added \"$arg1\" to favorites';
  }

  @override
  String get addingFavorites => 'Adding favorites';

  @override
  String get addingTheWidget => 'Adding the widget';

  @override
  String get addsPreDriveAndCatchesPeaks =>
      'Adds pre-drive and catches peaks against a final output ceiling.';

  @override
  String get adjustAudioFrequencies =>
      'Adjust sound to suit your headphones, hearing, and preferences';

  @override
  String get adjustPlaybackSpeed05x =>
      'Adjust playback speed (0.5x\\u20132x) from the speed control. Pitch is preserved.';

  @override
  String get adjustSpacingBetweenButtons => 'Adjust spacing between buttons';

  @override
  String get adjustTheMiniPlayerSurface => 'Adjust the mini player surface';

  @override
  String get adjustTheSizeOfTheBottom => 'Adjust the size of the bottom bar';

  @override
  String get adjustTheSizeOfTheIcons => 'Adjust the size of the icons';

  @override
  String get adjustTheWidthOfTheBottom =>
      'Scale the bar inward from its usual side margins';

  @override
  String get advanceToARandomCategory => 'Advance to a random category';

  @override
  String get advanceToTheNextCategoryAlphabetically =>
      'Advance to the next category alphabetically';

  @override
  String get advanceToTheNextMostRecently =>
      'Advance to the next most recently added category';

  @override
  String get advanced => 'Advanced';

  @override
  String get advancedMode => 'Advanced mode';

  @override
  String get afterHours => 'After Hours';

  @override
  String get afterScanningMatchFilesWithMissing =>
      'After scanning, match files with missing tags against Apple Music. Only confident matches apply automatically.';

  @override
  String get air => 'Air';

  @override
  String get alacAudio => 'ALAC Audio';

  @override
  String alacBit(Object arg1) {
    return 'ALAC $arg1-bit';
  }

  @override
  String get album => 'Album';

  @override
  String get albumArt => 'Album Art';

  @override
  String get albumArt2 => 'Album art';

  @override
  String get albumArtImport => 'Album Art Import';

  @override
  String get albumArtist => 'Album Artist';

  @override
  String get albumArtists => 'Album Artists';

  @override
  String get albumArtwork => 'Album Artwork';

  @override
  String get albumColors => 'Album Colors';

  @override
  String get albumComplete => 'Complete album (based on tags)';

  @override
  String get albumCompleteExplanation =>
      'All expected tracks and discs are in your library, according to the embedded tags.';

  @override
  String get albumCompleteShort => 'Complete';

  @override
  String get albumCompleteTitle => 'Album is complete';

  @override
  String get albumCompleteVerificationNote =>
      'Checked against file tags, not an online tracklist.';

  @override
  String get albumCompletenessUnknown =>
      'Album completeness can\'t be verified from the track tags.';

  @override
  String get albumCount => 'Album Count';

  @override
  String get albumDetail => 'Album detail';

  @override
  String get albumIncompleteShort => 'Incomplete';

  @override
  String get albumLimit => 'ALBUM LIMIT';

  @override
  String albumMissingDiscNumbers(String numbers) {
    return 'Missing disc numbers: $numbers';
  }

  @override
  String albumMissingDiscs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Missing $count discs',
      one: 'Missing 1 disc',
    );
    return '$_temp0';
  }

  @override
  String albumMissingPositions(String positions) {
    return 'Missing positions (disc:track): $positions';
  }

  @override
  String albumMissingTrackNumbers(String numbers) {
    return 'Missing track numbers: $numbers';
  }

  @override
  String albumMissingTracks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Missing $count tracks',
      one: 'Missing 1 track',
    );
    return '$_temp0';
  }

  @override
  String get albumName => 'Album Name';

  @override
  String get albumOptions => 'Album options';

  @override
  String get albums => 'Albums';

  @override
  String albums2(Object arg1) {
    return '$arg1 albums';
  }

  @override
  String albums3(Object _totalAlbums) {
    return '$_totalAlbums albums';
  }

  @override
  String get albumsAppearAsAGrid =>
      'Albums appear as a grid of cover art. Tap any album to open its detail screen with the full tracklist.';

  @override
  String get albumsShownPerPage => 'Albums shown per page';

  @override
  String albumsSongs(Object arg1, Object arg2) {
    return '$arg1 albums • $arg2 songs';
  }

  @override
  String get alignLyricTextToTheCenter => 'Align lyric text to the center';

  @override
  String get alignLyricTextToTheLeft => 'Align lyric text to the left edge';

  @override
  String get alignLyricTextToTheRight => 'Align lyric text to the right edge';

  @override
  String get all => 'All';

  @override
  String get allArtists => 'All Artists';

  @override
  String get allClearNoDuplicates => 'All clear — no duplicates';

  @override
  String get allDataIsStoredLocallyOn =>
      'Library metadata, play history, playlists, equalizer presets, and app preferences are stored locally on your device. Integration credentials for Last.fm, ListenBrainz, and network music sources are kept in Android Keystore-backed secure storage. Last.fm passwords are never stored. Data leaves your device only when you enable an integration.';

  @override
  String get allFavoritedTracksInOne =>
      'All favorited tracks in one place. Play, shuffle, or manage from here.';

  @override
  String get allFolders => 'All Folders';

  @override
  String get allFormats => 'All Formats';

  @override
  String get allFrequenciesEqually => 'All frequencies equally';

  @override
  String get allPass => 'All Pass';

  @override
  String get allResultsAreHiddenByActive =>
      'All results are hidden by active filters.';

  @override
  String get allSongs => 'All Songs';

  @override
  String get allWordsStamped => 'All words stamped';

  @override
  String get allowFlickToRunWithoutAggressive =>
      'Allow Flick to run without aggressive background limits so rescans and background features keep working';

  @override
  String get allowed => 'Allowed';

  @override
  String get alphabetical => 'Alphabetical';

  @override
  String get alphabeticalIndexRailOnTheSongs =>
      'Alphabetical index rail on the songs screen';

  @override
  String get alsoRespectsYourSystemTextSize =>
      'Also respects your system text size';

  @override
  String alt(Object arg1) {
    return 'Alt $arg1';
  }

  @override
  String get amber => 'Amber';

  @override
  String get analyzeLoudnessAndWriteReplaygainTags =>
      'Analyze loudness and write ReplayGain tags for all songs';

  @override
  String get analyzingAudio => 'Analyzing audio';

  @override
  String get analyzingLoudness => 'Analyzing loudness';

  @override
  String get andArtwork => ' and artwork';

  @override
  String andMoreInRotation(Object arg1) {
    return '$arg1 and more in rotation';
  }

  @override
  String get android => 'Android';

  @override
  String get androidAudioApi => 'Android Audio API';

  @override
  String get androidBlockedWritingToThisFile =>
      'Android blocked writing to this file. Remove and re-add the folder in Settings to grant edit access, then try again.';

  @override
  String get androidDeveloperOptionsTheReliableWay =>
      'Android Developer Options — the reliable way to switch codec (in-app forcing uses a hidden system API that is blocked on stock Android)';

  @override
  String get androidDidNotReturnGalleryPath =>
      'Android did not return a gallery path for the saved image.';

  @override
  String get androidDockRoute => 'Android dock route';

  @override
  String get androidManagedRustPlaybackPathUsing =>
      'Android-managed Rust playback path using the native Oboe backend.';

  @override
  String get androidUsbRoute => 'Android USB route';

  @override
  String get animatedAlbumArt => 'Animated Album Art';

  @override
  String get animationStyle => 'Animation Style';

  @override
  String get animationStyleAndFrequencyFocus =>
      'Animation style and frequency focus';

  @override
  String get animations => 'Animations';

  @override
  String get animationsAndHapticFeedback => 'Animations and haptic feedback';

  @override
  String get animationsAndHapticFeedbackToggles =>
      'Animations and haptic feedback toggles.';

  @override
  String get apiKey => 'API Key';

  @override
  String get appInfo => 'App Info';

  @override
  String get appTitle => 'Flick Player';

  @override
  String get appearance => 'Appearance';

  @override
  String get appearsInTheOverflowMenu => 'Appears in the overflow menu';

  @override
  String get appleMusicDataUnavailable => 'Apple Music data unavailable';

  @override
  String get appleMusicDataUpdated => 'Apple Music data updated';

  @override
  String get appleMusicLookupFailedCheckYour =>
      'Apple Music lookup failed. Check your connection.';

  @override
  String get appleMusicMotionArtOnAlbums =>
      'Play animated covers and apply subtle zoom and glow effects to static artwork';

  @override
  String appliedAutoeqFor(Object arg1) {
    return 'Applied AutoEQ for $arg1';
  }

  @override
  String get apply => 'Apply';

  @override
  String apply2(Object arg1) {
    return 'Apply $arg1';
  }

  @override
  String get applySelected => 'Apply Selected';

  @override
  String applyTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '$count song',
    );
    return 'Apply to $_temp0';
  }

  @override
  String get applyingNewAudioEngine => 'Applying new audio engine…';

  @override
  String get apr => 'Apr';

  @override
  String get aptxAdaptive => 'aptX Adaptive';

  @override
  String get aptxHd => 'aptX HD';

  @override
  String get areYouSureYouWantTo =>
      'Are you sure you want to delete this playlist?';

  @override
  String get areYouSureYouWantTo2 =>
      'Are you sure you want to clear your entire listening history? This cannot be undone.';

  @override
  String get areYouSureYouWantTo3 =>
      'Are you sure you want to reset all UAC2 preferences? This action cannot be undone.';

  @override
  String get artResolution => 'Art Resolution';

  @override
  String get artist => 'Artist';

  @override
  String get artistDetail => 'Artist detail';

  @override
  String get artistIsNotAvailableForThis =>
      'Artist is not available for this song';

  @override
  String get artistList => 'Artist list';

  @override
  String get artistName => 'Artist Name';

  @override
  String artistUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'artists',
      one: 'artist',
    );
    return '$_temp0';
  }

  @override
  String get artists => 'Artists';

  @override
  String artists2(Object arg1) {
    return '$arg1 artists';
  }

  @override
  String get artistsInRotation => 'Artists In Rotation';

  @override
  String get artwork => 'Artwork';

  @override
  String get artworkCacheLimit => 'Artwork Cache Limit';

  @override
  String artworkCacheLimit2(Object size) {
    return 'Artwork cache limit: $size';
  }

  @override
  String get artworkCacheLimitUnlimited => 'Artwork cache unlimited';

  @override
  String artworkCachePartialClear(int count) {
    return 'Could not remove $count artwork files';
  }

  @override
  String get artworkCacheSizeUnavailable => 'Size unavailable';

  @override
  String get artworkLoading => 'Artwork Loading';

  @override
  String get artworkLoadingFullLibrary => 'Full library';

  @override
  String get artworkLoadingFullLibrarySubtitle =>
      'Preload all covers in the background within the cache limit';

  @override
  String get artworkLoadingSmart => 'Smart';

  @override
  String get artworkLoadingSmartSubtitle =>
      'Load covers for visible and playing music only';

  @override
  String get clearCachedAlbumArtGeneric =>
      'Cached album art will be removed. Songs and original artwork files are kept.';

  @override
  String get artworkCacheCleared => 'Artwork cache cleared';

  @override
  String get artworkCard => 'Artwork Card';

  @override
  String get fluidBackground => 'Fluid background';

  @override
  String get fluidBackgroundSubtitle =>
      'Uses Diffuse\'s fluid renderer. Install Diffuse to enable it';

  @override
  String get getDiffuseForFluidBackgrounds =>
      'Get Diffuse for fluid backgrounds';

  @override
  String get diffuseInstallBody =>
      'Fluid backgrounds are rendered by Diffuse. Install Diffuse, then choose Fluid background again.';

  @override
  String get getDiffuse => 'Get Diffuse';

  @override
  String get notNow => 'Not now';

  @override
  String get installDiffuse => 'Install Diffuse';

  @override
  String get installDiffuseSubtitle =>
      'Unlocks Diffuse\'s fluid renderer for both player layouts';

  @override
  String artworkLookupFailed(int status) {
    return 'Artwork lookup failed (HTTP $status).';
  }

  @override
  String get artworkLookupInvalidData =>
      'Artwork lookup returned invalid data.';

  @override
  String get artworkLookupTemporarilyUnavailable =>
      'Artwork lookup is temporarily unavailable.';

  @override
  String get artworkPlacement => 'Artwork placement';

  @override
  String get artworkPlacement2 => 'Artwork Placement';

  @override
  String get artworkSize => 'Artwork size';

  @override
  String get artworkSize2 => 'Artwork Size';

  @override
  String get asmrDreams => 'ASMR Dreams';

  @override
  String atKhzBit(Object arg1, Object arg2) {
    return ' at ${arg1}kHz/${arg2}bit';
  }

  @override
  String get atLeastOneVersionMustStay => 'At least one version must stay.';

  @override
  String get attack => 'Attack';

  @override
  String get audio => 'Audio';

  @override
  String get audioFocus => 'Audio Focus';

  @override
  String get audioFormat => 'Audio Format';

  @override
  String get audioFormatIsDisabled => 'Audio Format is disabled';

  @override
  String get audioPathSummaryTitle => 'Your audio path';

  @override
  String get audioPathProcessing => 'Processing';

  @override
  String get audioProcessingBypassed => 'Supported processing bypassed';

  @override
  String get audioProcessingResampling => 'Resampling active';

  @override
  String get audioProcessingDsdToPcm => 'DSD converted to PCM';

  @override
  String get audioProcessingVolumeOnly => 'Volume only';

  @override
  String get audioProcessingDspActive => 'DSP active';

  @override
  String get audioProcessingFallback => 'Fallback route active';

  @override
  String get audioPathChecksBitPerfectOff => 'Bit Perfect off';

  @override
  String get passthroughDisabledBySelectedMode => 'Disabled by selected mode';

  @override
  String get audioPathExplanationVolumeOnly =>
      'Volume only mode is selected for Direct USB. DSP is bypassed, but Bit Perfect is deliberately disabled.';

  @override
  String get audioPathExplanationDspActive =>
      'DSP processing is active for Direct USB, so Bit Perfect is unavailable.';

  @override
  String get audioProcessingNotReported => 'Not reported by this route';

  @override
  String get pcmConversion => 'PCM conversion';

  @override
  String get audioPathChecksIncomplete => 'Playback checks incomplete';

  @override
  String get dsdFallbackDopVerificationFailed =>
      'DoP could not be verified on this route; DSD continued as PCM conversion';

  @override
  String get dsdFallbackDopUnavailable =>
      'DoP is unavailable for this route; DSD is converted to PCM';

  @override
  String get dsdFallbackNativeUnavailable =>
      'Native DSD is unavailable for this route; using the next available mode';

  @override
  String get dsdFallbackMultichannelFolddown =>
      'Multichannel DSD is folded down to stereo PCM';

  @override
  String get audioPathExplanationDirectUsbPassed =>
      'Direct USB playback is active. Passing checks cover configuration, format/clock lock, payload health, and transport continuity — not source-to-wire byte identity.';

  @override
  String get audioPathExplanationDirectUsbIncomplete =>
      'Direct USB is selected, but not all playback checks have passed. Details below show what was observed.';

  @override
  String get audioPathExplanationResampling =>
      'This route is resampling the track. Resampling can be intentional, but this stream is not bit-perfect.';

  @override
  String get audioPathExplanationDsdNative =>
      'Native DSD is being sent over the active path. Passing checks do not measure source-to-wire byte identity.';

  @override
  String get audioPathExplanationDsdDop =>
      'DSD is being sent as DSD over PCM (DoP). Passing checks do not measure source-to-wire byte identity.';

  @override
  String get audioPathExplanationDsdToPcm =>
      'DSD is converted to PCM for this route. This may be needed for multichannel or device compatibility.';

  @override
  String get audioPathExplanationFallback =>
      'Flick is using a fallback output path. Details below show why.';

  @override
  String get audioPathExplanationManaged =>
      'This route is managed by Android or the device. Flick can report the selected configuration, but these checks do not cover USB payload health or source-to-wire byte identity.';

  @override
  String get audioPathExplanationAndroidShared =>
      'This route is managed by Android. Flick can describe the selected configuration, but cannot observe the USB payload or verify source-to-wire byte identity.';

  @override
  String get audioPathExplanationNoDiagnostics =>
      'No playback diagnostics are available yet. This summary will update when playback starts.';

  @override
  String get audioPathChecksPassed => 'Checks passed';

  @override
  String get audioSignalPath => 'Audio Signal Path';

  @override
  String get audioTestingEquipment => 'Audio Testing Equipment';

  @override
  String get aug => 'Aug';

  @override
  String get auroraSounds => 'Aurora Sounds';

  @override
  String get authenticationResponseMissingToken =>
      'Authentication response missing token';

  @override
  String get auto => 'Auto';

  @override
  String get autoAdvance => 'Auto Advance';

  @override
  String get autoBeMsbDefaultOnlyChange =>
      'Auto — BE-MSB default; only change if native DSD hisses';

  @override
  String get autoBitPerfectForUsbDacs => 'Auto Bit-perfect for USB DACs';

  @override
  String get autoCollapse => 'Auto Collapse';

  @override
  String get autoFill => 'Auto-fill';

  @override
  String get autoFocusSearch => 'Auto-Focus Search';

  @override
  String get autoFullView => 'Auto Full View';

  @override
  String get autoHideTimeout => 'Auto-hide Timeout';

  @override
  String get autoIdentifyUntaggedAlbums => 'Auto-identify untagged albums';

  @override
  String get autoNativeDsdOnDapsDop =>
      'Auto (Recommended) — Uses Native DSD, DoP, or PCM conversion based on device support';

  @override
  String get autoReconnect => 'Auto-Reconnect';

  @override
  String get autoShowFullViewAfterInactivity =>
      'Auto-show full view after inactivity';

  @override
  String get autoShowTheSpotifyStyleImmersive =>
      'Auto-show the Spotify-style immersive full view after inactivity';

  @override
  String get autoU8ByteInterleavedRecommended =>
      'Auto — U8 byte-interleaved (recommended)';

  @override
  String get autoeqHeadphones => 'AutoEQ headphones';

  @override
  String get autoeqHeadphones2 => 'AutoEQ Headphones';

  @override
  String get autoeqOnlineSearchFailed =>
      'Couldn\'t load an online preset. Bundled presets still work offline; check the model name or connection.';

  @override
  String get automatic => 'Automatic';

  @override
  String get albumCompletenessBadge => 'Album completeness badge';

  @override
  String get albumCompletenessBadgeDescription =>
      'Show the status icon in the bottom-right corner of album artwork';

  @override
  String get automaticUpdateChecks => 'Automatic Update Checks';

  @override
  String get automaticallyOpenKeyboardWhenSwitchingTo =>
      'Automatically open keyboard when switching to search';

  @override
  String get autoplayOnQueueEnd => 'Autoplay on Queue End';

  @override
  String get availableDevices => 'Available Devices';

  @override
  String b(Object arg1) {
    return 'B$arg1';
  }

  @override
  String get back => 'Back';

  @override
  String get backOnline => 'Back online';

  @override
  String get backToLocker => 'Back to Latch';

  @override
  String get backToReplay => 'Back to Replay';

  @override
  String get backend => 'Backend';

  @override
  String get background => 'Background';

  @override
  String get blurGradient => 'Blur gradient';

  @override
  String get blurGradientHint =>
      'Blurred artwork fades toward the song details.';

  @override
  String get blackGradient => 'Black gradient';

  @override
  String get blackGradientHint => 'A deep black scrim keeps the classic look.';

  @override
  String get albumArtColorGradient => 'Album art color';

  @override
  String get albumArtColorGradientHint =>
      'Tint the card with colors sampled from the cover.';

  @override
  String get cardBackground => 'Card background';

  @override
  String get colorGradient => 'Color gradient';

  @override
  String get backgroundOpacity => 'Background Opacity';

  @override
  String get backgroundPlaybackAnchor => 'Background Playback Anchor';

  @override
  String get balance => 'Balance';

  @override
  String balance2(Object arg1) {
    return 'Balance $arg1';
  }

  @override
  String get balanceTempoDampFilterDelaysSize =>
      'Balance, tempo, damp, filter, delays, size, mix, and extra spread controls.';

  @override
  String get balancedQualityAndStability => 'Balanced bitrate (660 kbps)';

  @override
  String get band => 'Band';

  @override
  String get bandControls => 'Band Controls';

  @override
  String get bandEditors => 'Band Editors';

  @override
  String get bandPass => 'Band Pass';

  @override
  String bandU2022(Object arg1, Object arg2) {
    return 'Band $arg1  •  $arg2';
  }

  @override
  String bands(Object arg1) {
    return '$arg1/31 bands';
  }

  @override
  String bandsActive(Object activeCount, Object arg1) {
    return '$activeCount/$arg1 bands active';
  }

  @override
  String bandsAdjusted(Object adjustedBands) {
    return '$adjustedBands bands adjusted';
  }

  @override
  String bandsAdjusted2(Object adjustedCount, Object arg1) {
    return '$adjustedCount/$arg1 bands adjusted';
  }

  @override
  String bandsPreampDb(Object arg1, Object arg2, Object arg3) {
    return '$arg1 bands · preamp $arg2 dB · $arg3';
  }

  @override
  String get barHeight => 'Bar Height';

  @override
  String get bars => 'Bars';

  @override
  String get baseAlbumArtSizeForEach =>
      'Base album-art size for each song card';

  @override
  String get bass => 'Bass';

  @override
  String get bassMidTreble => 'Bass, Mid & Treble';

  @override
  String get bassTreble => 'Bass + Treble';

  @override
  String battery(Object battery) {
    return '$battery% battery';
  }

  @override
  String get baybayinHeadings => 'Baybayin labels';

  @override
  String get baybayinHeadingsDescription =>
      'Experimental: curated headings, browse shortcuts and navigation labels. Accessibility labels stay in Latin script.';

  @override
  String get baybayinPilotDescription =>
      'Tagalog + English mix. Draft copy for review.';

  @override
  String get beLsbBigEndianSubslotLsb =>
      'BE-LSB — big-endian subslot, LSB first';

  @override
  String get beMsbBigEndianSubslotMsb =>
      'BE-MSB — big-endian subslot, MSB first (default)';

  @override
  String get beMsbPackingTheDefaultWire =>
      'BE-MSB packing — the default wire convention';

  @override
  String get besideTheSong => 'Beside the song';

  @override
  String get bigEndian32BitSubslotMsb =>
      'Big-endian 32-bit subslot, MSB-first bits';

  @override
  String get bigEndianSubslotLsbFirstBit =>
      'Big-endian subslot, LSB-first (bit-reversed) bits';

  @override
  String bit(Object depth) {
    return '${depth}bit';
  }

  @override
  String get bitDepth => 'Bit depth';

  @override
  String get bitDepth2 => 'Bit Depth';

  @override
  String get bitDepths => 'Bit Depths';

  @override
  String get bitPerfect => 'BIT-PERFECT';

  @override
  String get bitPerfectBadge => 'Bit-Perfect';

  @override
  String get processedBadge => 'Processed';

  @override
  String get fileInfoLayout => 'File info layout';

  @override
  String get fileInfoStacked => 'Stacked';

  @override
  String get fileInfoStackedFlipped => 'Stacked (flipped)';

  @override
  String get fileInfoInline => 'Inline';

  @override
  String get fileBadgeSize => 'Badge size';

  @override
  String get formatBadge => 'Format badge';

  @override
  String get rateBadge => 'Rate badge';

  @override
  String get playbackStatusBadge => 'Playback status';

  @override
  String get bitPerfect2 => 'Bit-perfect mode';

  @override
  String get bitPerfectCapsule => 'Bit-Perfect Capsule';

  @override
  String get bitPerfectDapInternal => 'Bit-perfect (DAP Internal)';

  @override
  String get bitPerfectDapInternalDisabledSoftware =>
      'Bit-perfect (DAP Internal) is off — Flick’s processing is active.';

  @override
  String get bitPerfectDapInternalEnabledAll =>
      'Bit-perfect (DAP Internal) is on — supported processing is bypassed.';

  @override
  String get bitPerfectEnabledParametricEqIs =>
      'Bit-perfect enabled — parametric EQ is bypassed on the direct USB path. Restart the app to apply playback changes.';

  @override
  String get bitPerfectUsbDac => 'Bit-perfect (USB DAC)';

  @override
  String get bitPerfectUsbDacCouldNot =>
      'Bit-perfect (USB DAC) could not be enabled. Check the USB diagnostics for the failure reason.';

  @override
  String bitPerfectUsbDacCouldNot2(Object arg1) {
    return 'Bit-perfect (USB DAC) could not be enabled for $arg1. Check the USB diagnostics.';
  }

  @override
  String bitPerfectUsbDacEnabledFor(Object arg1) {
    return 'Bit-perfect (USB DAC) enabled for $arg1.';
  }

  @override
  String get bitPerfectVerified => 'Playback checks passed';

  @override
  String get verificationStage => 'Verification stage';

  @override
  String get evidenceScope => 'Evidence scope';

  @override
  String get configurationPlusHealth => 'Configuration + signal health';

  @override
  String get configurationOnly => 'Configuration only';

  @override
  String get sourceToWireIdentity => 'Source-to-wire identity';

  @override
  String get notMeasured => 'Not measured';

  @override
  String get verificationStageIdle => 'Idle';

  @override
  String get verificationStageNotEligible => 'Not eligible';

  @override
  String get verificationStageConfigured => 'Configured';

  @override
  String get verificationStageFormatClockLocked => 'Format and clock locked';

  @override
  String get verificationStagePayloadHealthy => 'Payload healthy';

  @override
  String get verificationStageTransportContinuous => 'Transport continuous';

  @override
  String get bitSubslotsLlRrPer => '16-bit subslots: LL|RR per frame';

  @override
  String get bitSubslotsLlllRrrrPer =>
      '32-bit subslots: LLLL|RRRR per frame (legacy)';

  @override
  String get bitrateAdjustsToSignalQuality =>
      'Bitrate adjusts to signal quality';

  @override
  String get blocked => 'Blocked';

  @override
  String get blue => 'Blue';

  @override
  String get bluetooth => 'Bluetooth';

  @override
  String get bluetoothCodecInfo => 'Bluetooth codec info';

  @override
  String get bluetoothOutput => 'Bluetooth output';

  @override
  String get boldSaturatedColorsFromAlbumArt =>
      'Bold, saturated colors from album art.';

  @override
  String get boostBeyond100UpTo200 => 'Boost beyond 100% (up to 200%)';

  @override
  String get border => 'Border';

  @override
  String get bothBitPerfectOptionsAreOff =>
      'Both bit-perfect options are off on this DAP, so Standard (just_audio) is unavailable. You can still use Flick\'s High Quality Engine or Flick\'s Bit-Perfect Engine.';

  @override
  String get bottom => 'Bottom';

  @override
  String get bottomBar => 'Bottom Bar';

  @override
  String get bottomBarAlwaysVisible => 'Bottom Bar Always Visible';

  @override
  String get bottomBarWidth => 'Bottom Bar Width';

  @override
  String get bouncy => 'Bouncy';

  @override
  String get browseAllArtistsInYour =>
      'Browse all artists in your library. Tap an artist to see their albums and tracks.';

  @override
  String get browseByArtworkOpenAnyAlbum =>
      'Browse by artwork, open any album, and jump straight into the tracklist.';

  @override
  String get browseByFolder => 'Browse by folder';

  @override
  String get browseMore => 'Browse More';

  @override
  String get browseTheFullControlsGuide => 'Browse the full controls guide';

  @override
  String get browseYourArtistLibrary => 'Browse your artist library';

  @override
  String get browseYourArtistsExploreTheirDiscographies =>
      'Browse your artists, explore their discographies, and play their tracks.';

  @override
  String get browsingYourLibrary => 'Browsing your library';

  @override
  String get buffer => 'Buffer';

  @override
  String build(Object kAppVersion, Object kAppBuild) {
    return '$kAppVersion (build $kAppBuild)';
  }

  @override
  String get buildFlavor => 'Build Flavor';

  @override
  String get buildFlavorFull => 'full — direct download build';

  @override
  String get buildFlavorPlay => 'play — Google Play build';

  @override
  String get buildingYourMusicHome => 'Building your music home';

  @override
  String get builtIn => 'Built-in';

  @override
  String get buttonSpacing => 'Button Spacing';

  @override
  String get buttons => 'Buttons';

  @override
  String get buyMeACoffee => 'Buy Me a Coffee';

  @override
  String by(Object arg1, Object arg2) {
    return '\"$arg1\" by $arg2';
  }

  @override
  String get bypassAllDspEqDynamicsCrossfade =>
      'Send supported audio through the native DAP internal path without Flick’s EQ, dynamics, crossfade, or speed processing. Turn off to use those tools. Turning off Bit-perfect (USB DAC) also disables this.';

  @override
  String get byteInterleavedLrlrStream => 'Byte-interleaved: LRLR stream';

  @override
  String get cacheWaveformsAndLoudnessForAll =>
      'Cache waveforms and loudness for all songs';

  @override
  String cachedAlbumArtWillBeRemoved(Object arg1) {
    return 'Cached album art ($arg1) will be removed. Artwork reloads automatically as you browse.';
  }

  @override
  String cachedWavConversionsWillBeRemoved(Object size) {
    return 'Cached WAV conversions ($size) will be removed. Files convert again on next playback.';
  }

  @override
  String get calculatingSize => 'Calculating size...';

  @override
  String get calmFrequencies => 'Calm Frequencies';

  @override
  String get camera => 'Camera';

  @override
  String get cameraAccessIsNeededYouCan =>
      'Camera access is needed. You can enable it in Android settings.';

  @override
  String get cameraAndPhotoLibraryAccessIs =>
      'Camera and photo library access is used solely for the Flick Replay feature to create custom poster backgrounds for listening recap posters. Photos are only used at your explicit request and remain entirely on your device. No images are uploaded or transmitted.';

  @override
  String get cameraAndPhotos => 'Camera and Photos';

  @override
  String get cancel => 'Cancel';

  @override
  String get capAt60hzBalancedSmoothnessAnd =>
      'Cap at 60Hz — balanced smoothness and battery';

  @override
  String capMs(Object arg1) {
    return 'cap $arg1 ms';
  }

  @override
  String get capabilities => 'Capabilities';

  @override
  String get capabilitiesNotAvailable => 'Capabilities not available';

  @override
  String get capabilityState => 'Capability State';

  @override
  String get cardSize => 'Card Size';

  @override
  String get cardWidth => 'Card Width';

  @override
  String get cast => 'Cast';

  @override
  String get casting => 'Casting';

  @override
  String get castingTapToManage => 'Casting — tap to manage';

  @override
  String castingTo(Object deviceName) {
    return 'Casting to $deviceName';
  }

  @override
  String castingTo2(Object arg1) {
    return 'Casting to $arg1';
  }

  @override
  String get categories => 'Categories';

  @override
  String get ceiling => 'Ceiling';

  @override
  String get center => 'Center';

  @override
  String get centerTheTitleAndInfoIn =>
      'Center the title and info in the detail header';

  @override
  String get centeredHeaderTitle => 'Centered Header Title';

  @override
  String get centeredWidensToFitYourControls =>
      'Centered; widens to fit your controls';

  @override
  String get centralTransportControlsPreviousRestarts =>
      'Central transport controls. Previous restarts the track if you\\\'re past 3 seconds in.';

  @override
  String ch(Object channels) {
    return '$channels ch';
  }

  @override
  String ch2(Object ch) {
    return '$ch ch';
  }

  @override
  String ch3(Object arg1, Object arg2) {
    return '$arg1 / ${arg2}ch';
  }

  @override
  String get changeCover => 'Change cover';

  @override
  String get changingSampleRateBitDepthOr =>
      'Changing sample rate, bit depth, or channel handling can resample songs and may affect pitch, speed, or stability on some devices.';

  @override
  String get channels => 'Channels';

  @override
  String channels2(Object arg1) {
    return '$arg1 channels';
  }

  @override
  String channels3(Object ch) {
    return '$ch channels';
  }

  @override
  String get checkAgain => 'Check Again';

  @override
  String get checkTheVersionsYouWantTo =>
      'Check the versions you want to keep — unchecked ones will be removed from your library. At least one must stay.';

  @override
  String get checkVersionsToKeepUncheckedWill =>
      'Check versions to keep — unchecked will be removed';

  @override
  String get checking => 'Checking…';

  @override
  String get checkingForUpdates => 'Checking for Updates';

  @override
  String get checkingForUpdates2 => 'Checking for Updates...';

  @override
  String get childrenSPrivacy => 'Children\'s Privacy';

  @override
  String get chooseAction => 'Choose Action';

  @override
  String get chooseAudioEngine => 'Choose Audio Engine';

  @override
  String get chooseFromBuiltInPresets =>
      'Choose from built-in presets (Flat, Bass Boost, Treble Boost, Vocal, etc.) or save your own.';

  @override
  String get chooseLocationU2026 => 'Choose location…';

  @override
  String get chooseWhichToKeep => 'Choose which to keep';

  @override
  String get chromecast => 'Chromecast';

  @override
  String get circularDotsRadiusFollowsAmplitude =>
      'Circular dots — radius follows amplitude';

  @override
  String get cityBeats => 'City Beats';

  @override
  String get claimedByFlick => 'Claimed by Flick';

  @override
  String get cleanStraightLineWithPrecisionScrubbing =>
      'Clean straight line with precision scrubbing.';

  @override
  String get clear => 'Clear';

  @override
  String get clearAll => 'Clear All';

  @override
  String get clearAllUac2Settings => 'Clear all UAC2 settings';

  @override
  String get clearArtworkCache => 'Clear Artwork Cache?';

  @override
  String get clearArtworkCache2 => 'Clear Artwork Cache';

  @override
  String get clearConvertedAudio => 'Clear Converted Audio';

  @override
  String get clearConvertedAudioCache => 'Clear Converted Audio Cache?';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get clearHistory => 'Clear History';

  @override
  String get clearLogs => 'Clear logs?';

  @override
  String get clearTheCounterAndAnyUnlocked =>
      'Clear the counter and any unlocked streak milestones';

  @override
  String get clearWord => 'Clear Word';

  @override
  String get clearWords => 'Clear Words';

  @override
  String get clearing => 'Clearing...';

  @override
  String get close => 'Close';

  @override
  String get closePreview => 'Close preview';

  @override
  String codecApplied(Object arg1) {
    return 'Codec applied: $arg1';
  }

  @override
  String get codecControl => 'Codec Control';

  @override
  String get codecForcingUnavailableOnThisDevice =>
      'Codec forcing unavailable on this device — set it via Developer Options → Bluetooth Audio Codec.';

  @override
  String get codecInfo => 'Codec Info';

  @override
  String get codecU0026Audio => 'Codec & Audio';

  @override
  String get collapseAfter => 'Collapse After';

  @override
  String get collapsed => 'Collapsed';

  @override
  String get collection => 'Collection';

  @override
  String get color => 'Color';

  @override
  String get comingSoon => 'Coming Soon';

  @override
  String get comment => 'Comment';

  @override
  String get compatibility => 'Compatibility';

  @override
  String get compatibleWithPowerampEq => 'Compatible with Poweramp EQ';

  @override
  String get completelyHiddenFromTheBottomBar =>
      'Completely hidden from the bottom bar';

  @override
  String get compressor => 'Compressor';

  @override
  String get compressorOff => 'Compressor off';

  @override
  String get compressorOn => 'Compressor on';

  @override
  String get configureDefaultStyleAndSensitivity =>
      'Configure default style and sensitivity in Settings → Visualizer.';

  @override
  String get configureLyricsSavingAndFetching =>
      'Configure lyrics saving and fetching behavior.';

  @override
  String get configureSwipeBehaviorInSettings =>
      'Configure swipe behavior in Settings → Player Layout → Mini Player Swipe.';

  @override
  String get configureUsbDacAmpDevices => 'Configure USB DAC/AMP devices';

  @override
  String get configureWidgetAppearanceAndShown =>
      'Configure widget appearance and shown controls in Settings → Widgets.';

  @override
  String get configureYourMusicExperience => 'Configure your music experience';

  @override
  String get connect => 'Connect';

  @override
  String get connectAMusicServer => 'Connect a music server';

  @override
  String get connectASubsonicJellyfinWebdavUpnp =>
      'Connect a Subsonic, Jellyfin, WebDAV, or UPnP server to stream your remote library.';

  @override
  String get connectAUsbDacOrAudio => 'Connect a USB DAC or audio interface';

  @override
  String get connectListenbrainz => 'Connect ListenBrainz';

  @override
  String get connectToScrobbleYourListeningHistory =>
      'Connect to scrobble your listening history';

  @override
  String get connectToScrobbleYourMusic => 'Connect to scrobble your music';

  @override
  String get connectToSubmitYourListeningHistory =>
      'Connect to submit your listening history';

  @override
  String get connectToTheInternetToCheck =>
      'Connect to the internet to check for updates.';

  @override
  String get connected => 'Connected';

  @override
  String get connectedAccount => 'Connected Account';

  @override
  String connectedAs(Object username) {
    return 'Connected as $username';
  }

  @override
  String get connecting => 'Connecting';

  @override
  String get connection => 'Connection';

  @override
  String get connectionBehavior => 'Connection Behavior';

  @override
  String get connectionFailedRetry => 'Connection Failed — Retry';

  @override
  String get connectionManagement => 'Connection Management';

  @override
  String get connectionNotices => 'Connection notices';

  @override
  String get connectionNoticesDescription =>
      'Show offline and back-online notices';

  @override
  String get connectionOk => 'Connection OK';

  @override
  String get connectionStatus => 'Connection Status';

  @override
  String containsValuesOutsideTheSupportedRanges(Object presetName) {
    return '\"$presetName\" contains values outside the supported ranges; these were adjusted:';
  }

  @override
  String get content => 'Content';

  @override
  String get contentControls => 'Content & Controls';

  @override
  String get contentPlacement2 => 'Content Placement';

  @override
  String get continueLabel => 'Continue';

  @override
  String get continueThroughTheSearchResults =>
      'Continue through the search results';

  @override
  String get continueThroughYourEntireLibrary =>
      'Continue through your entire library';

  @override
  String get contributors => 'Contributors';

  @override
  String get controls => 'Controls';

  @override
  String conversionFailed(Object error) {
    return 'Conversion failed: $error';
  }

  @override
  String get convertedAudioCacheCleared => 'Converted audio cache cleared';

  @override
  String convertedSuccessfully(Object fileName) {
    return '$fileName converted successfully';
  }

  @override
  String get convertingAudio => 'Converting audio...';

  @override
  String convertingToWav(Object fileName) {
    return 'Converting $fileName to WAV...';
  }

  @override
  String get convolverImpulseResponse => 'Convolver / Impulse Response';

  @override
  String copies(Object arg1, Object arg2) {
    return '$arg1 • $arg2 copies';
  }

  @override
  String get copy => 'Copy';

  @override
  String get copyLink => 'Copy link';

  @override
  String get copyYourUserTokenFromListenbrainz =>
      'Copy your user token from ListenBrainz settings and paste it below.';

  @override
  String get copyright => 'Copyright';

  @override
  String get cornerRadius => 'Corner Radius';

  @override
  String get cosmicOrchestra => 'Cosmic Orchestra';

  @override
  String get couldNotCheckForUpdates => 'Could Not Check for Updates';

  @override
  String get couldNotConnectToLastFm =>
      'Could not connect to Last.fm. Check your API credentials and try again.';

  @override
  String get couldNotConnectToListenbrainzCheck =>
      'Could not connect to ListenBrainz. Check your token and try again.';

  @override
  String get couldNotLoadAlbumSongs => 'Could not load album songs';

  @override
  String get couldNotCreateThePosterImage =>
      'Could not create the poster image.';

  @override
  String get couldNotLoadArtistSongs => 'Could not load artist songs';

  @override
  String couldNotLoadIr(Object e) {
    return 'Could not load IR: $e';
  }

  @override
  String get couldNotLoadSession => 'Could not load session';

  @override
  String get couldNotOpenBrowser => 'Could not open browser.';

  @override
  String get couldNotOpenKoFiPlease =>
      'Could not open Ko-fi. Please try again.';

  @override
  String get couldNotOpenLink => 'Could not open link';

  @override
  String couldNotOpenLink2(Object e) {
    return 'Could not open link: $e';
  }

  @override
  String get couldNotOpenThatPhotoTry =>
      'Could not open that photo. Try another image.';

  @override
  String get couldNotOpenTheLink => 'Could not open the link';

  @override
  String couldNotOpenTheLink2(Object e) {
    return 'Could not open the link: $e';
  }

  @override
  String get couldNotOpenThePlayStore => 'Could not open the Play Store.';

  @override
  String couldNotOpenThePlayStore2(Object error) {
    return 'Could not open the Play Store: $error';
  }

  @override
  String get couldNotOpenThePlayStore3 => 'Could not open the Play Store';

  @override
  String couldNotPrepareTheEditedFile(String error) {
    return 'Could not prepare the edited file: $error';
  }

  @override
  String get couldNotReachTheServer =>
      'Could not reach the server. Check the URL and credentials, then try again.';

  @override
  String get couldNotReadTheCoverColors =>
      'Could not read the cover colors. Signal is still available.';

  @override
  String get couldNotReadTheSelectedImage =>
      'Could not read the selected image.';

  @override
  String get couldNotReadTheSelectedLyrics =>
      'Could not read the selected lyrics file.';

  @override
  String get couldNotResolveTheAlbum =>
      'Could not resolve the album for this song.';

  @override
  String get couldNotRenamePlaylist => 'Could not rename the playlist.';

  @override
  String get couldNotSaveTheLyricsFile => 'Could not save the lyrics file.';

  @override
  String get couldNotSaveYourRecapPlease =>
      'Could not save your recap. Please try again.';

  @override
  String get couldNotUpdatePlaylistCover =>
      'Could not update the playlist cover. Try another image.';

  @override
  String get couldNotUseTheSelectedLyrics =>
      'Could not use the selected lyrics file.';

  @override
  String get countingFiles => 'Counting files…';

  @override
  String covers(Object done, Object total) {
    return '$done / $total covers';
  }

  @override
  String get creatingPlaylists => 'Creating playlists';

  @override
  String get cropCoverHint => 'Pinch to zoom, drag to reposition';

  @override
  String get customActionButtons => 'Custom action buttons';

  @override
  String get customizeTheHomeScreenWidget =>
      'Customize the home screen widget appearance.';

  @override
  String get customizing => 'Customizing';

  @override
  String get dedicatedSearchTab => 'Dedicated Search tab';

  @override
  String get drag => 'Drag';

  @override
  String get dragAnywhereOnTheWaveform =>
      'Drag anywhere on the waveform to scrub through the track. The waveform reflects the audio\\\'s loudness over time.';

  @override
  String get dragEachFrequencyBandSlider =>
      'Drag each frequency band slider to shape the sound. The EQ applies system-wide to Flick\\\'s output.';

  @override
  String get dragScrollHandle => 'Drag scroll handle';

  @override
  String get dragTheScrollHandleOn =>
      'Drag the scroll handle on the right edge to jump through the alphabet. A bubble shows the current letter.';

  @override
  String get dragTracksByTheirHandle =>
      'Drag tracks by their handle to reorder. Changes apply immediately.';

  @override
  String get eachBrowseTabHasIts =>
      'Each browse tab has its own search bar at the top that filters that tab\\\'s content live as you type.';

  @override
  String get editCover => 'Edit cover';

  @override
  String get editArtwork => 'Edit artwork';

  @override
  String get crop => 'Crop';

  @override
  String get adjust => 'Adjust';

  @override
  String get editing => 'Editing';

  @override
  String get enableDisable => 'Enable / Disable';

  @override
  String get fastScroll => 'Fast scroll';

  @override
  String get fastScrollThroughLongLists =>
      'Fast-scroll through long lists (Songs tab).';

  @override
  String get favoritesTab => 'Favorites tab';

  @override
  String get fetchingLyrics => 'Fetching lyrics';

  @override
  String get filters => 'Filters';

  @override
  String get brightness => 'Brightness';

  @override
  String get contrast => 'Contrast';

  @override
  String get flickFetchesLyricsAutomaticallyWhen =>
      'Flick fetches lyrics automatically when available. You can also paste or edit them manually.';

  @override
  String get folderPlayback => 'Folder playback';

  @override
  String get fromAnySongsLong =>
      'From any song\\\'s long-press menu, choose Play Next to insert it right after the current track.';

  @override
  String get gaplessPlaybackCrossfadeViewModes =>
      'Gapless playback, crossfade, view modes, and theme appearance.';

  @override
  String get generateAShareCardWith =>
      'Generate a share card with the album art and track info, or share the file directly.';

  @override
  String get gestures => 'Gestures';

  @override
  String get gridView => 'Grid view';

  @override
  String get homeScreenWidget => 'Home Screen Widget';

  @override
  String get ifSearchIsInYour =>
      'If Search is in your nav bar, it searches across songs, albums, and artists simultaneously with grouped results.';

  @override
  String get immersiveView => 'Immersive view';

  @override
  String get inAppInfoU2192Interactive =>
      'In App Info → Interactive Tutorial, replay the spotlight tour. View Onboarding replays the welcome screens.';

  @override
  String get inTabSearch => 'In-tab search';

  @override
  String get inTheFullPlayerTap =>
      'In the full player, tap the visualizer icon to turn it on or off.';

  @override
  String get interface => 'Interface';

  @override
  String get lastFmAndListenBrainzScrobbling =>
      'Last.fm and ListenBrainz scrobbling setup.';

  @override
  String get layoutModeSizingMiniPlayer =>
      'Layout mode, sizing, mini player swipe action, and custom quick action buttons.';

  @override
  String get library => 'Library';

  @override
  String get longPressASong => 'Long-press a song';

  @override
  String get longPressOrTapAgain =>
      'Long-press or tap again to cycle through visualizer styles (bars, wave, radial, etc.).';

  @override
  String get longPressTheNavBar =>
      'Long-press the nav bar, or open Settings → Bottom Bar, to choose which tabs appear and in what order.';

  @override
  String get longPressYourHomeScreen =>
      'Long-press your home screen → Add widget → Flick. Choose a size and drop it on the home screen.';

  @override
  String get manageScanFoldersTriggerRescans =>
      'Manage scan folders, trigger rescans, and run the duplicate cleaner.';

  @override
  String get manualBands => 'Manual bands';

  @override
  String get manualBitPerfectCapsule => 'Bit-perfect capsule';

  @override
  String get manualBottomBar => 'Bottom Bar';

  @override
  String get manualLongPress => 'Long-press';

  @override
  String get manualLyricsSyncStudio => 'Lyrics & Sync Studio';

  @override
  String get manualPlayNext => 'Play Next';

  @override
  String get manualPlaybackSpeed => 'Playback speed';

  @override
  String get manualQueue2 => 'Queue';

  @override
  String get manualRemoving => 'Removing';

  @override
  String get manualSongs => 'Songs';

  @override
  String get manualSwipeLeftRightOnThe =>
      'Swipe left/right on the main page area to move between nav bar tabs.';

  @override
  String get manualTap => 'Tap';

  @override
  String get nextPreviousTrackOrToggle =>
      'Next / previous track (or toggle visualizer, depending on settings).';

  @override
  String get openAPlaylistToReorder =>
      'Open a playlist to reorder tracks (drag the handle), remove tracks (swipe or long-press), or rename/delete the playlist from its menu.';

  @override
  String get openFromTheLyricsEdit =>
      'Open from the lyrics edit icon. Tap \"Set\" as each line plays to time-sync lyrics to the music. Save to persist the sync.';

  @override
  String get openTheActionsSheetFor =>
      'Open the actions sheet for a song, or customize the nav bar.';

  @override
  String get openTheFullPlayer => 'Open the full player';

  @override
  String get openTheQueueFromThe =>
      'Open the queue from the full player. The currently playing track is highlighted; upcoming tracks are listed below.';

  @override
  String get openingTheFullPlayer => 'Opening the full player';

  @override
  String get opensTheActionsSheetPlay =>
      'Opens the actions sheet: Play Next, Add to Queue, Add to Playlist, Go to Album, Go to Artist, Share, View Info, or Delete.';

  @override
  String get playASongOpenAn => 'Play a song, open an album, toggle a control.';

  @override
  String get playPauseNextPrevious => 'Play / Pause / Next / Previous';

  @override
  String get playTheWholeAlbumShuffle =>
      'Play the whole album, shuffle it, or pick individual tracks. Album art, year, and artist are shown at the top.';

  @override
  String get playing => 'Playing';

  @override
  String get playingASong => 'Playing a song';

  @override
  String get reSyncALineBy =>
      'Re-sync a line by tapping it again at the right moment.';

  @override
  String get removeItFromTheQueue => 'Remove it from the queue.';

  @override
  String get reordering => 'Reordering';

  @override
  String get replayTutorial => 'Replay tutorial';

  @override
  String get saturation => 'Saturation';

  @override
  String get scrubTheWaveformSeekbarReorder =>
      'Scrub the waveform seekbar, reorder queue items, reorder playlist tracks.';

  @override
  String get seeYourMusicOrganizedBy =>
      'See your music organized by the folder structure on disk. Useful if you organize files manually.';

  @override
  String get selectionMode => 'Selection mode';

  @override
  String get setACountdownAfterWhich =>
      'Set a countdown after which playback stops. Options: 5, 10, 15, 30, 45, 60 minutes, or end of track.';

  @override
  String get showOrHideHomeScreen =>
      'Show or hide home screen sections and tabs.';

  @override
  String get showsTheArtistsAlbums =>
      'Shows the artist\\\'s albums and a complete track list. Play all, shuffle, or pick a starting track.';

  @override
  String get shuffleFromTheHeaderPlays =>
      'Shuffle from the header plays the whole library in random order.';

  @override
  String get shuffleRepeat => 'Shuffle & Repeat';

  @override
  String get sort => 'Sort';

  @override
  String get sortAlbumsByTitleArtist =>
      'Sort albums by title, artist, year, or date added from the sort icon.';

  @override
  String get sortPersistsAcrossSessions => 'Sort persists across sessions.';

  @override
  String get starRateTheCurrentTrack =>
      'Star-rate the current track. Ratings are stored and can be used for sorting.';

  @override
  String get styles => 'Styles';

  @override
  String get swipeATrackLeftOr =>
      'Swipe a track left or right to remove it from the queue.';

  @override
  String get swipeBetweenTabs => 'Swipe between tabs';

  @override
  String get swipeHorizontallyOnMiniPlayer =>
      'Swipe horizontally on mini player';

  @override
  String get swipeLeftRightOnThe =>
      'Swipe left/right on the mini player to go to next/previous track (if enabled in settings).';

  @override
  String get swipeOnAQueueItem => 'Swipe on a queue item';

  @override
  String get swipeToSwitch => 'Swipe to switch';

  @override
  String get syncStudio => 'Sync Studio';

  @override
  String get tapAFolderToPlay =>
      'Tap a folder to play all tracks inside it, including subfolders.';

  @override
  String get tapAPlaylistToPlay =>
      'Tap a playlist to play it in order, or use the shuffle button for random order.';

  @override
  String get tapAnySongToPlay =>
      'Tap any song to play it immediately. The queue is rebuilt starting from that song.';

  @override
  String get tapAnywhereOnTheMini =>
      'Tap anywhere on the mini player to expand into the full player.';

  @override
  String get tapShuffleToToggleRandom =>
      'Tap shuffle to toggle random order. Tap repeat to cycle: off → all → one. Long-press either for advanced options.';

  @override
  String get tapTheAlbumArtTo =>
      'In Artwork Card view, double-tap the center of the cover to load a CD. Double-tap again to return to the cover. Tap the CD once to enable seeking, then turn it to move through the track. Tap once more to finish.';

  @override
  String get tapTheButtonToCreate =>
      'Tap the + button to create a new playlist. Name it, then add songs via long-press on any song → Add to Playlist.';

  @override
  String get tapTheCheckIconIn =>
      'Tap the check icon in the header to enter selection mode. Select multiple songs to queue, add to a playlist, or delete in bulk.';

  @override
  String get tapTheEQIconTo =>
      'Tap the EQ icon to open the equalizer with presets and manual band control.';

  @override
  String get tapTheEditIconIn =>
      'Tap the edit icon in lyrics to open the Lyrics Sync Studio.';

  @override
  String get tapTheHeartOnA =>
      'Tap the heart on a song (in the full player or long-press menu) to mark it as a favorite.';

  @override
  String get tapTheLyricsIconIn =>
      'Tap the lyrics icon in the full player. Synced lyrics scroll and highlight automatically; unsynced lyrics show as plain text.';

  @override
  String get tapTheLyricsIconTo =>
      'Tap the lyrics icon to open the lyrics view. If synced lyrics are available, they highlight in time with the music.';

  @override
  String get tapTheMiniPlayerThe =>
      'Tap the mini player. The full player expands with album art, the waveform seekbar, and all playback controls.';

  @override
  String get tapTheQueueIconTo =>
      'Tap the queue icon to view and reorder upcoming tracks. Drag to reorder, swipe to remove.';

  @override
  String get tapTheSortIconTop =>
      'Tap the sort icon (top-right of the header) to open the Sort & Filter sheet. Reorder by title, artist, album, date added, or last played. Filter by file type (FLAC, MP3, etc.).';

  @override
  String get tapToHideControlsFor =>
      'Tap to hide controls for a clean album-art-only view. Tap again to bring them back.';

  @override
  String get theLeftAndRightAction =>
      'The left and right action buttons above the transport row can be customized in Settings → Player Layout → Quick Actions.';

  @override
  String get theMiniPlayerSitsAbove =>
      'The mini player sits above the nav bar and shows the current track\\\'s art, title, and artist with a progress indicator.';

  @override
  String get theSongsTabListsEvery =>
      'The Songs tab lists every track Flick has scanned. Scroll to browse, or use the search bar to filter by title or artist.';

  @override
  String get theWidgetShowsCurrentTrack =>
      'The widget shows current track art and title with play/pause and skip controls. Tapping art opens the app.';

  @override
  String get thisScreenReopenAnytimeFrom =>
      'This screen. Reopen anytime from Settings → Help & Manual.';

  @override
  String get toggleTheAudioVisualizerOn =>
      'Toggle the audio visualizer on/off and cycle through visualizer styles from the visualizer icon.';

  @override
  String get toggleTheMasterSwitchAt =>
      'Toggle the master switch at the top to bypass the EQ without losing your settings.';

  @override
  String get toggling => 'Toggling';

  @override
  String get uac2USBDACPreferencesAnd =>
      'UAC2 USB DAC preferences and equalizer settings.';

  @override
  String get useTheWaveformScrubberTo =>
      'Use the waveform scrubber to jump to a line you missed.';

  @override
  String get viewingLyrics => 'Viewing lyrics';

  @override
  String get viewingTheQueue => 'Viewing the queue';

  @override
  String get cdPlayer => 'CD player';

  @override
  String get visualizerToggle => 'Visualizer toggle';

  @override
  String get warmth => 'Warmth';

  @override
  String get vignette => 'Vignette';

  @override
  String get rotateLeft => 'Rotate left';

  @override
  String get rotateRight => 'Rotate right';

  @override
  String get flipHorizontal => 'Flip horizontal';

  @override
  String get flipVertical => 'Flip vertical';

  @override
  String get filterOriginal => 'Original';

  @override
  String get filterMono => 'Mono';

  @override
  String get filterWarm => 'Warm';

  @override
  String get filterCool => 'Cool';

  @override
  String get filterFade => 'Fade';

  @override
  String get filterPunch => 'Punch';

  @override
  String get filterNoir => 'Noir';

  @override
  String get create => 'Create';

  @override
  String get createACollection => 'Create a collection';

  @override
  String get createACustomPreset => 'Create a custom preset';

  @override
  String get createAPlaylistImportAnM3u =>
      'Create a playlist, import an M3U, or let the mixes above carry the session.';

  @override
  String get createLyrics => 'Create Lyrics';

  @override
  String get createNewPlaylist => 'Create new playlist';

  @override
  String get createNewPlaylist2 => 'Create New Playlist';

  @override
  String get createOrRefreshPlaylistsFoundInside =>
      'Create or refresh playlists found inside scanned folders';

  @override
  String get createPlaylist => 'Create Playlist';

  @override
  String get createPlaylistFromSelected => 'Create playlist from selected';

  @override
  String get createYourFirstPlaylistOrJump =>
      'Create your first playlist or jump into your saved collections.';

  @override
  String get createYourFirstPlaylistToOrganize =>
      'Create your first playlist to organize\nyour favorite songs';

  @override
  String created(Object arg1) {
    return 'Created $arg1';
  }

  @override
  String createdAndAddedSong(Object arg1) {
    return 'Created $arg1 and added song';
  }

  @override
  String createdAndAddedSongs(Object name, Object arg1) {
    return 'Created $name and added $arg1 songs';
  }

  @override
  String get creativeFx => 'Creative FX';

  @override
  String credentialsRejectedByReEnterThe(Object arg1) {
    return 'Credentials rejected by $arg1. Re-enter the password.';
  }

  @override
  String get credentialsSavedSuccessfully => 'Credentials saved successfully!';

  @override
  String get crispestHeavierDuringFastScrolling =>
      'Crispest — heavier during fast scrolling';

  @override
  String get crossfade => 'Crossfade';

  @override
  String get crossfadeIsMostReliableOnThe =>
      'Crossfade is most reliable on Standard (just_audio). On Flick\'s High Quality Engine it can be unstable — switch to Standard (just_audio) for consistent crossfades.';

  @override
  String get crossfeed => 'Crossfeed';

  @override
  String get crossfeedBs2b => 'Crossfeed (BS2B)';

  @override
  String get crossfeedEasy => 'Crossfeed easy';

  @override
  String get crossfeedRunsOnTheHighQuality =>
      'Crossfeed runs on Flick\'s High Quality Engine only. Standard (just_audio) plays without it.';

  @override
  String get crystalCaverns => 'Crystal Caverns';

  @override
  String get cueSheetTracksCannotBeEdited =>
      'CUE sheet tracks cannot be edited.';

  @override
  String get cueSheetTracksCannotBeEdited2 =>
      'CUE sheet tracks cannot be edited';

  @override
  String get currentArtwork => 'Current artwork';

  @override
  String get currentCustomArt => 'Current custom art';

  @override
  String get currentPlaybackMode => 'Current Playback Mode';

  @override
  String currentRoute(Object arg1) {
    return 'Current route: $arg1.';
  }

  @override
  String get currentSongPreviewOnly => 'Current song · preview only';

  @override
  String get currentStreak => 'Current Streak';

  @override
  String get curvature => 'Curvature';

  @override
  String get curvatureSizingDepthAndVisuals =>
      'Curvature, sizing, depth, and visuals';

  @override
  String get curve => 'Curve';

  @override
  String get curveOfTheOrbitArcHigher =>
      'Curve of the orbit arc — higher is gentler';

  @override
  String get curvePreview => 'Curve Preview';

  @override
  String get curvedWave => 'Curved Wave';

  @override
  String get custom => 'Custom';

  @override
  String get customFormat => 'Custom Format';

  @override
  String get customFormatForcesPlaybackToThe =>
      'Custom format forces playback to the selected output format. If the chosen sample rate, bit depth, or channels do not suit the song or device, you may hear altered sound, pitch, speed, or instability.';

  @override
  String get customFormatIsDisabledInBit =>
      'Custom format is disabled in Bit-perfect (USB DAC) mode because exact sample rate matching is required. Disable Bit-perfect (USB DAC) to set custom formats.';

  @override
  String get customFormatIsUnavailableBecauseAudio =>
      'Custom format is unavailable because Audio Format is disabled in Settings.';

  @override
  String get customWidth => 'Custom Width';

  @override
  String get customizeBottomBar => 'Customize Bottom Bar';

  @override
  String get customizeHomeScreenWidgets => 'Customize home screen widgets';

  @override
  String get customizeOrbital => 'Customize Orbital';

  @override
  String get customizeWhichTabsAppearAndTheir =>
      'Customize which tabs appear and their size';

  @override
  String dAgo(Object arg1) {
    return '${arg1}d ago';
  }

  @override
  String dAgo2(Object arg1) {
    return '${arg1}d ago';
  }

  @override
  String get dacClaim => 'DAC Claim';

  @override
  String dacWillBeOfferedAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count DACs',
      one: '$count DAC',
    );
    return '$_temp0 will be offered again.';
  }

  @override
  String get daily => 'Daily';

  @override
  String get damp => 'Damp';

  @override
  String get dapNativeBitOrder => 'DAP Native Bit Order';

  @override
  String get dapNativeByteGrouping => 'DAP Native Byte Grouping';

  @override
  String get dark => 'Dark';

  @override
  String get dataCollection => 'Data Collection';

  @override
  String get date => 'Date';

  @override
  String get dateAdded => 'Date Added';

  @override
  String get dateAddedNewest => 'Date Added (Newest)';

  @override
  String get dateAddedOldest => 'Date Added (Oldest)';

  @override
  String get dayStreak => 'day streak';

  @override
  String get dayStreak2 => 'Day streak';

  @override
  String get dayStreak3 => 'Day Streak';

  @override
  String get dayStreaks => 'Day Streaks';

  @override
  String dayUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'days',
      one: 'day',
    );
    return '$_temp0';
  }

  @override
  String db10(Object arg1) {
    return '$arg1 dB';
  }

  @override
  String db13(Object arg1) {
    return '$arg1 dB';
  }

  @override
  String db15(Object arg1, Object arg2) {
    return '$arg1%  $arg2 dB';
  }

  @override
  String db2(Object value) {
    return '$value dB';
  }

  @override
  String db9(Object arg1) {
    return '$arg1 dB';
  }

  @override
  String dbCut(Object arg1) {
    return '$arg1 dB cut';
  }

  @override
  String dbMax(Object arg1) {
    return '$arg1 dB max';
  }

  @override
  String get deactivateFallback => 'Deactivate Fallback';

  @override
  String get dec => 'Dec';

  @override
  String get decode => 'Decode';

  @override
  String get decodeSongsAfterScanningToCache =>
      'Decode songs after scanning to cache waveform peaks and loudness metrics';

  @override
  String get deepEarth => 'Deep Earth';

  @override
  String get deepScan => 'Deep Scan';

  @override
  String get deepScanOff => 'Deep scan off';

  @override
  String get deepScanOn => 'Deep scan on';

  @override
  String get defaultAndroidPlaybackEngineUsedBy =>
      'Default Android playback engine used by Flick right now.';

  @override
  String get defaultAndroidPlayerPlaysEverything =>
      'Default Android player — plays everything reliably. The safest choice for most listeners.';

  @override
  String get defaultLabel => 'Default';

  @override
  String get del => 'Del';

  @override
  String get delays => 'Delays';

  @override
  String get delete => 'Delete';

  @override
  String deleteAndAllSongsAndPlaylists(Object arg1) {
    return 'Delete \"$arg1\" and remove its synced songs, playlists, cached audio, and saved sign-in? This cannot be undone.';
  }

  @override
  String get deleteFile => 'Delete File';

  @override
  String get deleteFiles => 'Delete Files';

  @override
  String get deletePlaylist => 'Delete Playlist';

  @override
  String get deletePreset => 'Delete Preset?';

  @override
  String get deleteSelected => 'Delete selected';

  @override
  String get deleteSong => 'Delete Song';

  @override
  String get deleteSong2 => 'Delete Song?';

  @override
  String get deleteSong3 => 'Delete song';

  @override
  String deleteSongs(Object arg1) {
    return 'Delete $arg1 songs?';
  }

  @override
  String get deleteSongs2 => 'Delete songs';

  @override
  String deleteThisCannotBeUndone(Object arg1) {
    return 'Delete \"$arg1\"? This cannot be undone.';
  }

  @override
  String deleted(Object arg1) {
    return 'Deleted \"$arg1\"';
  }

  @override
  String deletedSongs(Object arg1) {
    return 'Deleted $arg1 songs';
  }

  @override
  String get depth => 'Depth';

  @override
  String get deselectAll => 'Deselect all';

  @override
  String get designed => 'Designed';

  @override
  String get detailScreens => 'Detail Screens';

  @override
  String get details => 'Details';

  @override
  String get developerMode => 'Developer Mode';

  @override
  String get developerOptionsIsDisabledEnableIt =>
      'Developer Options is disabled. Enable it via Settings → About phone (tap Build number 7 times), then retry.';

  @override
  String get device => 'Device';

  @override
  String get deviceCapabilities => 'Device Capabilities';

  @override
  String get deviceConnected => 'Device connected';

  @override
  String get deviceDac => 'Device DAC';

  @override
  String get deviceDacVolume => 'Device DAC Volume';

  @override
  String get deviceDisconnected => 'Device disconnected';

  @override
  String get deviceInformation => 'Device Information';

  @override
  String get deviceType => 'Device Type';

  @override
  String get devices => 'Devices';

  @override
  String get direct => 'Direct';

  @override
  String get directAlsaOutputIsActiveAnd =>
      'Direct ALSA output is active and bypassing the Android audio server.';

  @override
  String get directLibusbIsochronousUsbEngineBest =>
      'Direct libusb isochronous USB path. Works with Bit-perfect (USB DAC) to send supported audio directly to an external DAC.';

  @override
  String get directUsb => 'Direct USB';

  @override
  String get directUsbDeviceManaged => 'Direct USB device-managed';

  @override
  String get directUsbExperimental => 'Direct USB experimental';

  @override
  String get disableBatteryOptimization => 'Disable Battery Optimization';

  @override
  String get disableBatteryOptimizationRecommended =>
      'Disable Battery Optimization (Recommended)';

  @override
  String get disabled => 'Disabled';

  @override
  String get disabledInBitPerfectMode => 'Disabled in bit-perfect mode';

  @override
  String get disabledInBitPerfectUsbDac =>
      'Disabled in Bit-perfect (USB DAC) mode (exact rate required)';

  @override
  String get disabledWhileBothBitPerfectOptions =>
      'Disabled while both bit-perfect options are off on this DAP.';

  @override
  String get disc => 'Disc';

  @override
  String get disc2 => 'Disc #';

  @override
  String get discard => 'Discard';

  @override
  String get discardChanges => 'Discard changes?';

  @override
  String get discardChanges2 => 'Discard Changes?';

  @override
  String get disconnect => 'Disconnect';

  @override
  String get disconnectBehaviorAndCodecInfo =>
      'Disconnect behavior and codec info';

  @override
  String disconnectFrom(Object arg1) {
    return 'Disconnect from $arg1';
  }

  @override
  String get disconnectLastFm => 'Disconnect Last.fm?';

  @override
  String get disconnectListenbrainz => 'Disconnect ListenBrainz?';

  @override
  String get discord => 'Discord';

  @override
  String get discoversDlnaUpnpAndChromecastReceivers =>
      'Discovers DLNA, UPnP and Chromecast receivers on your network';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get display => 'Display';

  @override
  String get displayTextLabelsBelowIcons => 'Display text labels below icons';

  @override
  String get distanceBetweenSongsAlongTheArc =>
      'Distance between songs along the arc';

  @override
  String get dlnaAndUpnpReceiversAreControlled =>
      'DLNA and UPnP receivers are controlled directly in pure Dart — no extra dependencies. Chromecast support uses the native Cast SDK. Network sources (Subsonic, WebDAV, Jellyfin, UPnP), local files, and cached songs can all be cast — locals are served straight from this phone. While casting, volume keys and the system volume panel control the connected device.';

  @override
  String get dlnaUpnp => 'DLNA / UPnP';

  @override
  String get dlnaUpnpAndChromecastReceivers =>
      'DLNA, UPnP and Chromecast receivers';

  @override
  String get donTShowAgainToday => 'Don\'t show again today';

  @override
  String get donate => 'Donate';

  @override
  String get donateFundFeaturesAndKeepThe =>
      'Donate, fund features, and keep the app alive';

  @override
  String get done => 'Done';

  @override
  String get dop => 'DoP';

  @override
  String get dots => 'Dots';

  @override
  String get doubleTapABandToReset => 'Double-tap a band to reset';

  @override
  String get doubleTapToReset => 'Double-tap to reset';

  @override
  String get doubleTapToResetThisBand => 'Double-tap to reset this band';

  @override
  String get downloadTheLatestApkFromFlick =>
      'Download the latest APK from flick-player.site';

  @override
  String get downloadUpdate => 'Download Update';

  @override
  String dp(Object arg1) {
    return '$arg1 dp';
  }

  @override
  String dp2(Object arg1) {
    return '$arg1 dp';
  }

  @override
  String dp3(Object arg1) {
    return '$arg1 dp';
  }

  @override
  String get dragABoundaryToStretchOr =>
      'Drag a boundary to stretch or shrink the word before it. The last boundary moves the next line.';

  @override
  String get dragBandsUpOrDown => 'Drag bands up or down';

  @override
  String get dragToChangeFrequencyGain => 'Drag to change frequency & gain';

  @override
  String get dragToMovePinchToWiden => 'Drag to move • Pinch to widen/narrow';

  @override
  String get dragVerticallyToChangeGain => 'Drag vertically to change gain';

  @override
  String get drawTheCurvedArcBehindThe =>
      'Draw the curved arc behind the songs';

  @override
  String driftMs(Object arg1) {
    return 'Drift $arg1 ms';
  }

  @override
  String get dsdDsfPlayback => 'DSD / DSF Playback';

  @override
  String get dsdMode => 'DSD mode';

  @override
  String get dsdOutputMode => 'DSD Output Mode';

  @override
  String get dsdStream => 'DSD stream';

  @override
  String get duckOnNotifications => 'Duck on Notifications';

  @override
  String get duplicateCleaner => 'Duplicate Cleaner';

  @override
  String get duplicatesRemovedUsingRecommendedPicks =>
      'Duplicates removed using recommended picks.';

  @override
  String get duration => 'Duration';

  @override
  String get durationMatch => 'Duration Match';

  @override
  String get dynamics => 'Dynamics';

  @override
  String get earlier => 'Earlier';

  @override
  String get earlierStandoutsPulledBackIntoView =>
      'Earlier standouts pulled back into view from your listening history.';

  @override
  String get editCredentials => 'Edit Credentials';

  @override
  String get editDescription => 'Edit Description';

  @override
  String get editDescription2 => 'Edit description';

  @override
  String get editMetadata => 'Edit Metadata';

  @override
  String get editServer => 'Edit Server';

  @override
  String get editSync => 'Edit & Sync';

  @override
  String get editText => 'Edit Text';

  @override
  String get editToken => 'Edit Token';

  @override
  String get electricSunset => 'Electric Sunset';

  @override
  String get empty => 'Empty';

  @override
  String get emptyLine => '(Empty line)';

  @override
  String get emptyTheLibraryFilesOnDisk =>
      'Empty the library; files on disk are kept';

  @override
  String get enable => 'Enable';

  @override
  String get enable432HzTuning => 'Enable 432 Hz Tuning?';

  @override
  String get enableAnimatedTransitionsAndEffects =>
      'Enable animated transitions and effects';

  @override
  String get enableEqToEdit => 'Enable EQ to edit';

  @override
  String get enableFullLibraryAccess => 'Enable Full Library Access';

  @override
  String get enableVibrationOnInteractions =>
      'Enable vibration on interactions';

  @override
  String get enabled => 'Enabled';

  @override
  String get endpoint => 'Endpoint';

  @override
  String get engine => 'Engine';

  @override
  String get engineSelector => 'Engine Selector';

  @override
  String get english => 'English';

  @override
  String get french => 'French';

  @override
  String enterAValidNumber(Object label) {
    return 'Enter a valid $label number';
  }

  @override
  String enterAValueFromTo(Object arg1, Object arg2) {
    return 'Enter a value from $arg1% to $arg2%';
  }

  @override
  String get enterAYear19999 => 'Enter a year (1–9999)';

  @override
  String get enterYourApiKey => 'Enter your API key';

  @override
  String get enterYourSharedSecret => 'Enter your shared secret';

  @override
  String ep(Object arg1) {
    return 'EP $arg1';
  }

  @override
  String get eqDynamics => 'EQ & Dynamics';

  @override
  String get equalPower => 'Equal Power';

  @override
  String get equalizer => 'Equalizer';

  @override
  String error(Object error) {
    return 'Error: $error';
  }

  @override
  String error2(Object arg1) {
    return 'Error: $arg1';
  }

  @override
  String get error3 => 'Error';

  @override
  String errorLoadingCapabilities(Object error) {
    return 'Error loading capabilities: $error';
  }

  @override
  String get errorLoadingPlaylists => 'Error loading playlists';

  @override
  String errorLoadingPlaylists2(Object error) {
    return 'Error loading playlists: $error';
  }

  @override
  String get errorLoadingPreference => 'Error loading preference';

  @override
  String get errorLoadingSongs => 'Error loading songs';

  @override
  String get etherealTones => 'Ethereal Tones';

  @override
  String get everyAlbumHasArtistAndAlbum =>
      'Every album has artist and album tags.';

  @override
  String get everySongIsRemovedFromYour =>
      'Every song is removed from your library. Files on disk are kept; rescan your folders to add them again.';

  @override
  String get exactMatch => 'Exact Match';

  @override
  String get bestMatches => 'Best matches';

  @override
  String get otherEditions => 'Other editions';

  @override
  String get otherPossibleMatches => 'Other possible matches';

  @override
  String get showBroaderResults => 'Show other results';

  @override
  String get hideBroaderResults => 'Hide other results';

  @override
  String get noConfidentMatch => 'No exact match found';

  @override
  String get excludeTinyClipsPreviewsAndAccidental =>
      'Exclude tiny clips, previews, and accidental scraps';

  @override
  String get exclusiveDirectPcmIsActiveAnd =>
      'Exclusive direct PCM is active and bypassing the Android mixer at the track\'s native rate.';

  @override
  String get exclusiveUsbBitPerfectReEngaged =>
      'Exclusive USB bit-perfect re-engaged.';

  @override
  String get exclusiveUsbDroppedToTheAndroid =>
      'Exclusive USB dropped to the Android mixer. Bit-perfect is paused.';

  @override
  String get exclusiveUsbIsActiveAndBypassing =>
      'Exclusive USB is active and bypassing the Android mixer.';

  @override
  String get exclusiveUsbIsStillUnavailableCheck =>
      'Exclusive USB is still unavailable. Check the USB diagnostics.';

  @override
  String get expanded => 'Expanded';

  @override
  String get expandedHeaderArt => 'Expanded Header Art';

  @override
  String get expectedAJsonObject => 'Expected a JSON object.';

  @override
  String get experimental => 'Experimental';

  @override
  String get experimentalDownTunePlaybackBy432 =>
      'Experimental — down-tune playback by 432/440. This disables bit-perfect passthrough and runs the DSP path.';

  @override
  String get exportAsM3u => 'Export as .m3u';

  @override
  String get exportAsM3u8 => 'Export as .m3u8';

  @override
  String get exportCsv => 'Export CSV';

  @override
  String get exportCurrentPreset => 'Export current preset';

  @override
  String get exportEqualizerPreset => 'Export equalizer preset';

  @override
  String exportFailed(Object e) {
    return 'Export failed: $e';
  }

  @override
  String get exportFormat => 'Export format';

  @override
  String get exportTxt => 'Export TXT';

  @override
  String exportedPresetTo(Object savePath) {
    return 'Exported preset to $savePath';
  }

  @override
  String exportedPresetTo2(Object fallbackPath) {
    return 'Exported preset to $fallbackPath';
  }

  @override
  String exportedSongsTo(Object arg1, Object arg2) {
    return 'Exported $arg1 songs to \"$arg2\".';
  }

  @override
  String get extendedVolume => 'Extended Volume';

  @override
  String get externalLabel => 'External';

  @override
  String get externalSongsCannotBeEdited => 'External songs cannot be edited.';

  @override
  String get externalSongsCannotBeEdited2 => 'External songs cannot be edited';

  @override
  String get extraCovers => 'Extra covers';

  @override
  String get failedToActivateFallback => 'Failed to activate fallback';

  @override
  String failedToAddToFavorites(Object arg1) {
    return 'Failed to add \"$arg1\" to favorites';
  }

  @override
  String failedToClearCache(Object e) {
    return 'Failed to clear cache: $e';
  }

  @override
  String get failedToDeactivateFallback => 'Failed to deactivate fallback';

  @override
  String failedToDownloadAlbumArt(int status) {
    return 'Failed to download album art (HTTP $status).';
  }

  @override
  String failedToGetPersistedUris(String? error) {
    return 'Failed to get persisted URIs: $error';
  }

  @override
  String get failedToImportPresetFile => 'Failed to import preset file.';

  @override
  String failedToOpenAllFilesAccess(Object e) {
    return 'Failed to open All Files Access settings: $e';
  }

  @override
  String failedToOpenBatteryOptimizationSettings(Object e) {
    return 'Failed to open battery optimization settings: $e';
  }

  @override
  String failedToOpenFolderPicker(String? error) {
    return 'Failed to open folder picker: $error';
  }

  @override
  String get failedToPersistFolderAccess => 'Failed to persist folder access';

  @override
  String failedToPersistPermission(String? error) {
    return 'Failed to persist permission: $error';
  }

  @override
  String failedToReadBatteryOptimizationStatus(String? error) {
    return 'Failed to read battery optimization status: $error';
  }

  @override
  String failedToReleasePermission(String? error) {
    return 'Failed to release permission: $error';
  }

  @override
  String failedToRemoveFolder(Object e) {
    return 'Failed to remove folder: $e';
  }

  @override
  String failedToRemoveSongs(Object e) {
    return 'Failed to remove songs: $e';
  }

  @override
  String failedToRequestBatteryOptimizationBypass(String? error) {
    return 'Failed to request battery optimization bypass: $error';
  }

  @override
  String get failedToSave => 'Failed to save';

  @override
  String failedToSaveMetadata(Object e) {
    return 'Failed to save metadata: $e';
  }

  @override
  String get failedToSaveMetadata2 => 'Failed to save metadata.';

  @override
  String get failedToSaveTheRecapImage =>
      'Failed to save the recap image to your gallery.';

  @override
  String get failedToSearchAlbumArtOnline =>
      'Failed to search album art online.';

  @override
  String get failedToStartStreaming => 'Failed to start streaming';

  @override
  String get failedToStopStreaming => 'Failed to stop streaming';

  @override
  String get failedToWritePlaylistFile => 'Failed to write playlist file';

  @override
  String get failedToWriteTagsToTheFile => 'Failed to write tags to the file.';

  @override
  String get faintHueShiftFromAlbumArt => 'Faint hue shift from album art.';

  @override
  String get fallback => 'Fallback';

  @override
  String get fallbackAudio => 'Fallback Audio';

  @override
  String get fallbackAudioActivated => 'Fallback audio activated';

  @override
  String get fallbackAudioDeactivated => 'Fallback audio deactivated';

  @override
  String get fallbackAudioWillBeUsedIf =>
      'Fallback audio will be used if UAC2 device fails';

  @override
  String get fastDirectTrackingImmediateResponse =>
      'Fast direct tracking — immediate response';

  @override
  String get fastIndexScrolling => 'Fast Index Scrolling';

  @override
  String get favoriteAll => 'Favorite all';

  @override
  String get favoriteRemoval => 'Favorite Removal';

  @override
  String get favoriteSongs => 'Favorite Songs';

  @override
  String get favorites => 'Favorites';

  @override
  String get serverIntegration => 'Server integration';

  @override
  String get syncFavorites => 'Sync favorites';

  @override
  String get syncFavoritesSubtitle =>
      'Keep favorites in sync with this server. Off by default.';

  @override
  String get reportPlayback => 'Report playback';

  @override
  String get reportPlaybackSubtitle =>
      'Share now playing and listening activity with this server. Off by default.';

  @override
  String get fullRescan => 'Full rescan';

  @override
  String get fullRescanSubtitle => 'Rebuild this server\'s library inventory';

  @override
  String get metadataEnrichment => 'Metadata enrichment';

  @override
  String get metadataEnrichmentSubtitle =>
      'Read bounded file prefixes after listing to fill tags and audio details. Off by default.';

  @override
  String get favoritesYouHaveNotRevisitedLately =>
      'Favorites you have not revisited lately';

  @override
  String get feb => 'Feb';

  @override
  String get feedback => 'Feedback';

  @override
  String get file => 'File';

  @override
  String get fileInformation => 'File Information';

  @override
  String get fileIsNoLongerAvailable =>
      'This file is no longer available. It may have been moved or deleted. Rescan the library, then try again.';

  @override
  String get filePath => 'File Path';

  @override
  String files(Object done, Object total) {
    return '$done / $total files';
  }

  @override
  String files2(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '$count file',
    );
    return '$_temp0';
  }

  @override
  String filesChecked(Object arg1) {
    return '$arg1 files checked…';
  }

  @override
  String get filter => 'Filter';

  @override
  String get filterByFormat => 'FILTER BY FORMAT';

  @override
  String get filterFilesSizeLimitsAndPlaylist =>
      'Filter files, size limits, and playlist import options';

  @override
  String get filterLogs => 'Filter logs…';

  @override
  String get filterNonMusicFilesFolders => 'Filter Non-Music Files & Folders';

  @override
  String get findAndCleanUpDuplicateSongs =>
      'Find and clean up duplicate songs';

  @override
  String get findAndRemoveDuplicateSongs => 'Find and remove duplicate songs';

  @override
  String get findSongsArtistsAlbumsFolders =>
      'Find songs, artists, albums, folders…';

  @override
  String get fineTuneTheOverallGain => 'Fine-tune the overall gain';

  @override
  String get finishingMetadataEnrichment => 'Finishing metadata enrichment…';

  @override
  String finishingMetadataForSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Finishing metadata for $count songs…',
      one: 'Finishing metadata for $count song…',
    );
    return '$_temp0';
  }

  @override
  String get finishingUp => 'Finishing up…';

  @override
  String get fix => 'Fix';

  @override
  String get fixMissingMetadata => 'Fix Missing Metadata';

  @override
  String get fixedBands => '31 fixed bands';

  @override
  String fixedCenterFrequenciesWithADb(Object arg1) {
    return 'Fixed center frequencies with a $arg1 dB range. Tap to interact.';
  }

  @override
  String get flat => 'Flat';

  @override
  String get flatResponse => 'Flat response';

  @override
  String get flick => 'Flick';

  @override
  String get flickCanAttemptToPreferA =>
      'Flick can attempt to prefer a specific codec above, but success depends on your device, headset, and Android version. Codec forcing uses a hidden system API and may not work on non-rooted devices.';

  @override
  String get flickCanReceivePlaybackHandoffsFrom =>
      'Flick can receive playback handoffs from Latch (another Moss app). Playback intents contain only song file paths/metadata. No personal data is exchanged. The integration is entirely local.';

  @override
  String get flickChecksFlickPlayerSiteFor =>
      'Flick checks GitHub Releases for updates whenever you are online';

  @override
  String get flickIsBuiltAndMaintainedBy =>
      'Flick is built and maintained by one person with zero budget. No team, no funding, no ads.';

  @override
  String get flickLogs => 'Flick logs';

  @override
  String get flickNoLongerHasPermissionToEditThisFile =>
      'Flick no longer has permission to edit this file. Re-add its folder in Settings to grant edit access, then try again.';

  @override
  String get flickPlayer => 'Flick Player';

  @override
  String get flickPlayerDoesNotCollectStore =>
      'Flick Player does not require an account and does not collect personal information, usage analytics, crash reports, or advertising identifiers. We do not sell your data or send your library or listening history to our servers. Optional integrations send data directly to the services you enable; see the sections below.';

  @override
  String get flickPreview => 'Flick Preview';

  @override
  String get flickReplay => 'Flick Replay';

  @override
  String get flickScansForPlayStoreUpdates =>
      'Flick scans for Play Store updates whenever you are online';

  @override
  String get flickWillAlwaysBeFreeDonations =>
      'Flick will always be free. Donations keep the project alive without paywalls or subscriptions.';

  @override
  String get flickWillForceYourChosenCodec =>
      'Flick will force your chosen codec on connect';

  @override
  String get flickplayer => 'FlickPlayer';

  @override
  String get floatingIsland => 'Floating Island';

  @override
  String get floatingMiniPlayer => 'Floating Mini-Player';

  @override
  String get folder => 'Folder';

  @override
  String get folderAccessLostReselect =>
      'Folder access was lost. Add the folder again to restore access.';

  @override
  String get folderLimit => 'FOLDER LIMIT';

  @override
  String get folderName => 'Folder Name';

  @override
  String folderOf(Object current, Object total) {
    return 'Folder $current of $total';
  }

  @override
  String folderOf2(Object current, Object total) {
    return 'Folder $current of $total';
  }

  @override
  String get folderSongCount => 'Folder Song Count';

  @override
  String get folders => 'Folders';

  @override
  String folders2(Object arg1) {
    return '$arg1 folders';
  }

  @override
  String get foldersScanningAndDuplicates =>
      'Folders, scanning, and duplicates';

  @override
  String get foldersShownPerPage => 'Folders shown per page';

  @override
  String get fontScale => 'Font Scale';

  @override
  String get footerLine => 'Footer line';

  @override
  String get forceDop => 'Prefer DoP';

  @override
  String get forceDopAlwaysUseDsdOver =>
      'Prefer DoP — Sends DSD over a PCM carrier to a USB DAC';

  @override
  String get forcePcm => 'Convert to PCM';

  @override
  String get forcePcmAlwaysConvertDsdTo =>
      'Convert to PCM — Always converts DSD to PCM for compatibility and DSP';

  @override
  String get format => 'Format';

  @override
  String get formatControlsAreDisabledTheEngine =>
      'Format controls are disabled. The engine uses its default format.';

  @override
  String get formatStrategy => 'Format Strategy';

  @override
  String get formatStrategyAndCustomFormatControls =>
      'Format strategy and custom format controls are active.';

  @override
  String get formatStrategyIsDisabledInBit =>
      'Format strategy is disabled in Bit-perfect (USB DAC) mode because exact sample rate matching is required. Disable Bit-perfect (USB DAC) to change format preferences.';

  @override
  String get formatStrategyIsUnavailableBecauseAudio =>
      'Format strategy is unavailable because Audio Format is disabled in Settings.';

  @override
  String foundOnline(Object arg1) {
    return 'Found \"$arg1\" online.';
  }

  @override
  String foundOnlineVariants(Object arg1) {
    return 'Found $arg1 online presets. Pick a variant.';
  }

  @override
  String frPkt(Object arg1) {
    return '$arg1 fr/pkt';
  }

  @override
  String get freeOpenSource => 'Free & Open Source';

  @override
  String get freq => 'Freq';

  @override
  String get frequency => 'Frequency';

  @override
  String get frequencyFocus => 'Frequency Focus';

  @override
  String get freshAdditions => 'Fresh Additions';

  @override
  String from(Object sourceLabel) {
    return 'From $sourceLabel';
  }

  @override
  String get fromSquareCornersToARounded =>
      'From square corners to a rounded bar';

  @override
  String get fullBleedAlbumArtWithThe =>
      'Full-bleed album art with the current cinematic look.';

  @override
  String get fullLibrary => 'Full Library';

  @override
  String get fullLibraryAccess => 'Full Library Access';

  @override
  String get fullPlayer => 'Full Player';

  @override
  String get fullScan => 'Full scan';

  @override
  String get fullSpectrum => 'Full Spectrum';

  @override
  String get fullViewCardSize => 'Full-view card size';

  @override
  String get fullViewCardSize2 => 'Full-view Card Size';

  @override
  String get fullscreen => 'Fullscreen';

  @override
  String get fundingNativeDsdDsfPlaybackDevelopment =>
      'Funding native DSD/DSF playback development — a highly requested feature for audiophiles.';

  @override
  String get fxOff => 'FX off';

  @override
  String get fxOn => 'FX on';

  @override
  String get gain => 'Gain';

  @override
  String get gallery => 'Gallery';

  @override
  String get gapAboveNavigation => 'Gap Above Navigation';

  @override
  String get gaplessPlayback => 'Gapless Playback';

  @override
  String get gaplessViewModeAndAppearance =>
      'Gapless, view mode, and appearance';

  @override
  String gb(Object arg1) {
    return '$arg1 GB';
  }

  @override
  String get generatedFromYourListeningHabitsFavorites =>
      'Generated from your listening habits, favorites, and newest additions.';

  @override
  String get genre => 'Genre';

  @override
  String get geometry => 'Geometry';

  @override
  String get getTheLatestApkFromFlick =>
      'Get the latest APK from flick-player.site';

  @override
  String get getYourApiCredentials => 'Get your API credentials';

  @override
  String get github => 'GitHub';

  @override
  String get goToAlbum => 'Go to Album';

  @override
  String get goToArtist => 'Go to Artist';

  @override
  String get goodAfternoon => 'Good afternoon';

  @override
  String get goodEvening => 'Good evening';

  @override
  String get goodMorning => 'Good morning';

  @override
  String get gotIt => 'Got it';

  @override
  String get grantBluetoothAccess => 'Grant Bluetooth access';

  @override
  String get grantedScansReadEveryVolumeDirectly =>
      'Granted — scans read every volume directly, including DSD/DSF/WavPack';

  @override
  String get graphic => 'Graphic';

  @override
  String get graphicEq => 'Graphic EQ';

  @override
  String get green => 'Green';

  @override
  String get groupingByTitleArtistThisIs =>
      'Grouping by title & artist — this is usually quick.';

  @override
  String get groups => 'Groups';

  @override
  String groupsToRemove(Object arg1, Object arg2) {
    return '$arg1 groups • $arg2 to remove';
  }

  @override
  String groupsToRemove2(Object arg1, Object toRemove) {
    return '$arg1 groups • $toRemove to remove';
  }

  @override
  String get growsFurtherIfLargerSystemText =>
      'Grows further if larger system text needs room';

  @override
  String hAgo(Object arg1) {
    return '${arg1}h ago';
  }

  @override
  String get hapticFeedback => 'Haptic Feedback';

  @override
  String get hardwareUsbDac => 'Hardware (USB DAC)';

  @override
  String get hardwareVolumeIsDetectedButWrites =>
      'Hardware volume is detected, but writes stay blocked while live direct USB playback is active.';

  @override
  String get hasArtwork => 'Has artwork';

  @override
  String get havingMoreThan4ButtonsMay =>
      'Having more than 4 buttons may cause text labels to compress. Consider reducing the button spacing below.';

  @override
  String get heavyRotation => 'Heavy Rotation';

  @override
  String get held => 'Held';

  @override
  String get help => 'Help';

  @override
  String get helpManual => 'Help & Manual';

  @override
  String get hiResDirect => 'Hi-Res Direct';

  @override
  String get hidden => 'Hidden';

  @override
  String get hideLyrics => 'Hide lyrics';

  @override
  String get hideNavigationButtonsAfterBeingIdle =>
      'Hide navigation buttons after being idle';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get hideShortStingersRingtonesAndVoice =>
      'Hide short stingers, ringtones, and voice fragments';

  @override
  String get hideTheFloatingMiniPlayerPill =>
      'Hide the floating mini-player pill';

  @override
  String get hideTheIndexRailAfterInactivity =>
      'Hide the index rail after inactivity';

  @override
  String get hideVisualizer => 'Hide visualizer';

  @override
  String get hideVisualizer2 => 'Hide Visualizer';

  @override
  String get high => 'High';

  @override
  String get high120hz => 'High (120Hz)';

  @override
  String get highFrequenciesOnly => 'High frequencies only';

  @override
  String get highPass => 'High Pass';

  @override
  String get highQuality => 'Flick\'s High Quality Engine';

  @override
  String get highQualityEngine => 'Flick\'s High Quality Engine';

  @override
  String get highQualityWidelySupported => 'Efficient, widely supported';

  @override
  String get highResolutionAptx => 'High-resolution aptX';

  @override
  String get highShelf => 'High Shelf';

  @override
  String get highestBitrateUpTo990Kbps => 'Highest bitrate (up to 990 kbps)';

  @override
  String get highestQuality => 'Highest supported rate';

  @override
  String get historyCleared => 'History cleared';

  @override
  String get holdASongToUnfavorite => 'Hold a song to unfavorite';

  @override
  String get homeScreenSections => 'Home Screen Sections';

  @override
  String get horizontalReach => 'Horizontal Reach';

  @override
  String hourUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'hours',
      one: 'hour',
    );
    return '$_temp0';
  }

  @override
  String get howFarTheArcOpensFrom =>
      'How far the arc opens from the left edge';

  @override
  String get howFarTheArcOpensFromRight =>
      'How far the arc opens from the right edge';

  @override
  String get howMuchSideCardsShrinkAway =>
      'How much side cards shrink away from center';

  @override
  String get howWeHandleYourData => 'How we handle your data';

  @override
  String get howWideEachCardSpansAcross =>
      'How wide each card spans across the screen';

  @override
  String get httpBasicNeedsItRecoverableStored =>
      'Encrypted on this device; used for HTTP Basic sign-in';

  @override
  String hz(Object rate) {
    return '$rate Hz';
  }

  @override
  String hz3(Object hz) {
    return '$hz Hz';
  }

  @override
  String get hz5 => 'Hz';

  @override
  String hz6(Object arg1) {
    return '$arg1 Hz';
  }

  @override
  String get hzTuning => '432 Hz Tuning';

  @override
  String get iconSize => 'Icon Size';

  @override
  String identified(int count, Object note) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '$count song',
    );
    return 'Identified $_temp0$note.';
  }

  @override
  String get identifyAlbum => 'Identify album';

  @override
  String get identifyAlbum2 => 'Identify Album';

  @override
  String get identifyAlbumsWithUnknownArtistOr =>
      'Identify albums with unknown artist or title tags';

  @override
  String get idle => 'Idle';

  @override
  String get ifYouConnectYourLastFm =>
      'If you connect Last.fm, the app stores your username, API key, shared secret, session key, and any pending sign-in token in secure storage. Your Last.fm password is never stored. Play data is sent only to Last.fm; we do not receive or process it.';

  @override
  String get ignoreTracksUnder500Kb => 'Ignore Tracks Under 500 KB';

  @override
  String get ignoreTracksUnder60Seconds => 'Ignore Tracks Under 60 Seconds';

  @override
  String get immersive => 'Immersive';

  @override
  String get immersiveFullViewTimer => 'Immersive Full View Timer';

  @override
  String importFailed(Object e) {
    return 'Import failed: $e';
  }

  @override
  String get importM3uM3u8 => 'Import M3U/M3U8';

  @override
  String get importM3uM3u8Playlists => 'Import M3U/M3U8 Playlists';

  @override
  String get importPresetFile => 'Import preset file';

  @override
  String imported(Object arg1) {
    return 'Imported \"$arg1\"';
  }

  @override
  String get importedArtIsSavedInsideThe =>
      'Imported art is saved inside the app and synced to every song in this album.';

  @override
  String get importedArtIsSavedInsideThe2 =>
      'Imported art is saved inside the app for this song only.';

  @override
  String get importedPreset => 'Imported Preset';

  @override
  String importedWithSongs(Object arg1, Object arg2, Object unmatchedText) {
    return 'Imported \"$arg1\" with $arg2 songs.$unmatchedText';
  }

  @override
  String get impulseResponse => 'Impulse response';

  @override
  String get inAppUpdates => 'In-App Updates';

  @override
  String inLabel(Object folder) {
    return 'in $folder';
  }

  @override
  String inYourLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '$count song',
    );
    return '$_temp0 in your library';
  }

  @override
  String get inactive => 'Inactive';

  @override
  String get incredibleOverAMonthOfDaily =>
      'Incredible — over a month of daily listening.';

  @override
  String get info2 => 'Info';

  @override
  String get initializing => 'Initializing…';

  @override
  String get inkCardWithTheReplaySignature =>
      'Ink card with the Replay signature accents';

  @override
  String get inputGain => 'Input Gain';

  @override
  String get insertIntoTheCurrentQueueFallBackToResults =>
      'Insert into the current queue, fall back to results';

  @override
  String get inst => 'Inst';

  @override
  String get instructions => 'Instructions';

  @override
  String get instrumental => 'Instrumental';

  @override
  String get integrations => 'Integrations';

  @override
  String get interactiveEq => 'Interactive EQ';

  @override
  String get interactiveTutorial => 'Interactive Tutorial';

  @override
  String get interfaceClaimed => 'Interface claimed';

  @override
  String get interfaceLabel => 'Interface';

  @override
  String get invalidToken => 'Invalid token';

  @override
  String isOfflineRetainedSongsStillListed(Object folder) {
    return '$folder is offline — retained songs still listed';
  }

  @override
  String get isochronousUsb => 'Flick\'s Bit-Perfect Engine';

  @override
  String get itemSpacing => 'Item Spacing';

  @override
  String items(Object count) {
    return '$count items';
  }

  @override
  String get jan => 'Jan';

  @override
  String get jellyfin => 'Jellyfin';

  @override
  String get jellyfinEmby => 'Jellyfin · Emby';

  @override
  String get jul => 'Jul';

  @override
  String get jumpBackIn => 'Jump Back In';

  @override
  String get jumpToTheFlickListingAnd =>
      'Jump to the Flick listing and update from there';

  @override
  String get jun => 'Jun';

  @override
  String get justAudioExoplayer => 'Standard (just_audio)';

  @override
  String get justAudioExoplayerDefault => 'Standard (just_audio)';

  @override
  String get justNow => 'Just now';

  @override
  String get karaokeEffect => 'Karaoke effect';

  @override
  String get karaokePreview => 'Karaoke Preview';

  @override
  String kb(Object arg1) {
    return '$arg1 KB';
  }

  @override
  String get keepAll => 'Keep all';

  @override
  String get keepEditing => 'Keep Editing';

  @override
  String get keepItGoingOpenTomorrowTo =>
      'Keep it going. Open tomorrow to add another day.';

  @override
  String get keepListeningWithFlick => 'Keep listening with Flick';

  @override
  String get keepMiniPlayerAndNavVisible => 'Keep mini player and nav visible';

  @override
  String get keepPlaybackPausedWhenADevice =>
      'Keep playback paused when a device reconnects';

  @override
  String get keepPlayingOnQuit => 'Keep Playing on Quit';

  @override
  String get keepRelativeLevelsInsideEachAlbum =>
      'Keep an album’s relative loudness while reducing volume adjustments';

  @override
  String get keepTheSessionMovingOrHead =>
      'Keep the session moving or head straight back to the player.';

  @override
  String get keepYourReplay => 'Keep your Replay.';

  @override
  String keeping(Object type, Object br) {
    return 'Keeping • $type • $br';
  }

  @override
  String keepingOfToRemove(Object keptCount, Object arg1, Object removeCount) {
    return 'Keeping $keptCount of $arg1 • $removeCount to remove';
  }

  @override
  String get keepingThisVersion => 'Keeping this version';

  @override
  String get keepsBitPerfectAudioAliveIn =>
      'Keeps bit-perfect audio alive in the background';

  @override
  String get keepsSoftwareVolumeAndDspActive =>
      'Keeps software volume and DSP active on the DAP shared path.';

  @override
  String get keptInSecureStorageToRe =>
      'Kept in secure storage to re-sign in when the token expires';

  @override
  String keptWillBeRemoved(Object keptCount, Object removeCount) {
    return '$keptCount kept • $removeCount will be removed';
  }

  @override
  String khz(Object arg1) {
    return '${arg1}kHz';
  }

  @override
  String khz2(Object arg1) {
    return '$arg1 kHz';
  }

  @override
  String khzBit(Object arg1, Object arg2) {
    return '${arg1}kHz/${arg2}bit';
  }

  @override
  String khzBit2(Object arg1, Object arg2) {
    return '${arg1}kHz/${arg2}bit';
  }

  @override
  String khzBitCh(Object arg1, Object arg2, Object arg3) {
    return '${arg1}kHz / ${arg2}bit / ${arg3}ch';
  }

  @override
  String get koFi => 'Ko-fi';

  @override
  String get label => 'Label';

  @override
  String get labelOrganization => 'Label / Organization';

  @override
  String get landscape => 'Landscape';

  @override
  String get landscapeLayoutReset => 'Landscape layout reset';

  @override
  String get language => 'Language';

  @override
  String get languageSectionDescription =>
      'Choose the language used across the app.';

  @override
  String get languageSystemDefault => 'System default';

  @override
  String get languageChoose => 'Choose a language';

  @override
  String get languageAvailable => 'Available languages';

  @override
  String get languageSearchHint => 'Search languages';

  @override
  String get languageNoMatches => 'No languages found';

  @override
  String get languageSaveFailed =>
      'Couldn\'t save your language choice. Try again.';

  @override
  String languageSystemDefaultDescription(String language) {
    return 'Follows your device language: $language';
  }

  @override
  String get lastFm => 'Last.fm';

  @override
  String get lastFmConfiguration => 'Last.fm Configuration';

  @override
  String get lastFmConnected => 'Last.fm Connected';

  @override
  String get lastFmConnected2 => 'Last.fm connected!';

  @override
  String get lastFmListenbrainzScrobbling =>
      'Last.fm & ListenBrainz scrobbling';

  @override
  String get lastFmScrobbling => 'Last.fm Scrobbling';

  @override
  String get lastPick => 'Last pick';

  @override
  String get lastUpdated => 'Last Updated';

  @override
  String get lastWeek => 'Last Week';

  @override
  String get lateNightSessions => 'Late Night Sessions';

  @override
  String get latestArrivalsFromYourLibrary =>
      'Latest arrivals from your library';

  @override
  String get latestUpdate => 'Latest Update';

  @override
  String get layered => 'Layered';

  @override
  String get layoutMode => 'Layout Mode';

  @override
  String get layoutModeSizingAndQuickActions =>
      'Layout mode, sizing, and quick actions';

  @override
  String get layoutPreviewSongTitle => 'Midnight City';

  @override
  String get ldac330Kbps => 'LDAC 330 kbps';

  @override
  String get ldac660Kbps => 'LDAC 660 kbps';

  @override
  String get ldac990Kbps => 'LDAC 990 kbps';

  @override
  String get ldacAdaptive => 'LDAC Adaptive';

  @override
  String get ldacBitsPerSample => 'LDAC bits per sample';

  @override
  String get leLsbLittleEndianSubslotLsb =>
      'LE-LSB — little-endian subslot, LSB first';

  @override
  String get leMsbLittleEndianSubslotMsb =>
      'LE-MSB — little-endian subslot, MSB first';

  @override
  String get leaveEmptyToKeepTheCurrent =>
      'Leave empty to keep the current credentials';

  @override
  String get left => 'Left';

  @override
  String get leftBottom => 'Left (bottom)';

  @override
  String get leftBottomButton => 'Left (Bottom) Button';

  @override
  String get leftTop => 'Left (top)';

  @override
  String get leftTopButton => 'Left (Top) Button';

  @override
  String get length => 'Length:';

  @override
  String get lengthOfTheOverlap => 'Length of the overlap';

  @override
  String lengthS(Object arg1) {
    return 'Length ${arg1}s';
  }

  @override
  String get letAndroidChooseTheBestCodec =>
      'Let Android choose the best codec';

  @override
  String get letAndroidChooseTheOutputDevice =>
      'Let Android choose the output device';

  @override
  String get letAndroidNegotiateTheCodecAutomatically =>
      'Let Android negotiate the codec automatically';

  @override
  String get letOboePickTheBestApi =>
      'Let Oboe pick the best API. AAudio first, then OpenSL ES fallback.';

  @override
  String get letTheSystemDecideBestBattery =>
      'Let the system decide — best battery life';

  @override
  String get letsFlickScanYourEntireLibrary =>
      'Lets Flick scan your entire library directly, including DSD/DSF/WavPack files some devices hide from the system media index';

  @override
  String get level => 'Level';

  @override
  String get libraryEmptied => 'Library emptied';

  @override
  String get libraryGlanceCard => 'Library Glance Card';

  @override
  String get libraryLabel => 'Library';

  @override
  String get licenses => 'Licenses';

  @override
  String get light => 'Light';

  @override
  String likedSongs(Object arg1) {
    return '$arg1 liked songs';
  }

  @override
  String get likedSongsLiveHere => 'Liked songs live here';

  @override
  String get likesAndReplaysBlendedTogether =>
      'Likes and replays blended together';

  @override
  String get limit => 'Limit';

  @override
  String get limitPositiveGainSoTheLevel =>
      'Limit positive gain so the level never exceeds full scale';

  @override
  String get limiter => 'Limiter';

  @override
  String get limiterOff => 'Limiter off';

  @override
  String get limiterOn => 'Limiter on';

  @override
  String get line => 'Line';

  @override
  String lineOf(Object arg1, Object arg2) {
    return 'Line $arg1 of $arg2';
  }

  @override
  String lineOfWords(
    Object arg1,
    Object arg2,
    Object captured,
    Object segmentCount,
  ) {
    return 'Line $arg1 of $arg2  ·  $captured/$segmentCount words';
  }

  @override
  String get lineThickness => 'Line Thickness';

  @override
  String get lineThicknessDescription =>
      'Adjust how thick the progress line appears.';

  @override
  String get linear => 'Linear';

  @override
  String get lines => 'Lines';

  @override
  String lines2(Object arg1) {
    return '$arg1 lines';
  }

  @override
  String get linkReady => 'Link ready';

  @override
  String linkedToThisSong(Object arg1) {
    return 'Linked \"$arg1\" to this song.';
  }

  @override
  String get list => 'List';

  @override
  String get listAvailableLocalAudioOutputDevices =>
      'List available local audio output devices';

  @override
  String get listenbrainz => 'ListenBrainz';

  @override
  String get listenbrainzConnected => 'ListenBrainz Connected';

  @override
  String get listenbrainzConnected2 => 'ListenBrainz connected!';

  @override
  String get listeningHours => 'Listening Hours';

  @override
  String listeningToByOnFlick(Object arg1, Object arg2) {
    return 'Listening to $arg1 by $arg2 on Flick';
  }

  @override
  String get littleEndianSubslotLsbFirstBits =>
      'Little-endian subslot, LSB-first bits';

  @override
  String get littleEndianSubslotMsbFirstBits =>
      'Little-endian subslot, MSB-first bits';

  @override
  String get livePreview => 'Live Preview';

  @override
  String get livingOrnament => 'Living ornament';

  @override
  String get loadAJsonOrTxtPreset => 'Load a JSON or TXT preset';

  @override
  String get loadAnImpulseResponseForRoom =>
      'Load an impulse response for room reverb, crossfeed, cabinet, or correction.';

  @override
  String get loadIr => 'Load IR';

  @override
  String loadedIr(Object displayName) {
    return 'Loaded IR: $displayName';
  }

  @override
  String get loadingArtwork => 'Loading artwork';

  @override
  String get loadingArtwork2 => 'Loading artwork…';

  @override
  String get loadingFavoritesRecentSessionsGenerated =>
      'Loading favorites, recent sessions, generated mixes, and playlists.';

  @override
  String get loadingPatchNotes => 'Loading patch notes...';

  @override
  String get loadingReplay => 'Loading Replay';

  @override
  String get loadingSession => 'Loading session...';

  @override
  String get localData => 'Local Data';

  @override
  String get locked => 'Locked';

  @override
  String get logFrequencyControl => 'Log-frequency control';

  @override
  String get logs => 'Logs';

  @override
  String get logsCopied => 'Logs copied';

  @override
  String get longPress => 'Long Press';

  @override
  String get longSongTitles => 'Long Song Titles';

  @override
  String get look => 'Look';

  @override
  String get lookingForTheLatestFlickRelease =>
      'Looking for the latest Flick release right now';

  @override
  String get lookingForTheLatestPlayStore =>
      'Looking for the latest Play Store update right now';

  @override
  String get lossless => ' Lossless';

  @override
  String get losslessQualityPreservedDuringConversion =>
      'Lossless data preserved during conversion';

  @override
  String get low => 'Low';

  @override
  String get lowAndHighFrequenciesScoopedMids =>
      'Low and high frequencies, scooped mids';

  @override
  String get lowFrequenciesOnly => 'Low frequencies only';

  @override
  String get lowLatencyGoodQuality => 'Low latency, efficient bitrate';

  @override
  String get lowLatencyMode => 'Low-latency Mode';

  @override
  String get lowPass => 'Low Pass';

  @override
  String get lowShelf => 'Low Shelf';

  @override
  String get lrclib => 'LRCLib';

  @override
  String get lyricsPlus => 'LyricsPlus';

  @override
  String get searchingOtherLyricsSources => 'Searching other sources…';

  @override
  String get lyric => 'Lyric';

  @override
  String get lyrics => 'Lyrics';

  @override
  String get lyricsPreview => 'Lyrics Preview';

  @override
  String lyricsSavedFromSource(String source) {
    return 'Lyrics saved from $source.';
  }

  @override
  String lyricsSourceUnavailable(String source) {
    return 'Could not reach $source. Try again or choose another source.';
  }

  @override
  String lyricsSourceRateLimited(String source) {
    return 'Rate limited by $source. Try again later or choose another source.';
  }

  @override
  String get betterLyrics => 'Better Lyrics';

  @override
  String get kugou => 'KuGou';

  @override
  String get qqMusic => 'QQ Music';

  @override
  String get betterLyricsKeyRequired =>
      'This track is not cached by Better Lyrics and needs an API key. Try another source.';

  @override
  String get lyricsExported => 'Lyrics saved.';

  @override
  String get lyricsEmbedded => 'Lyrics embedded in the audio file.';

  @override
  String get lyricsEmbeddedButCouldNotVerify =>
      'Lyrics embedded, but they could not be verified.';

  @override
  String get couldNotEmbedLyrics => 'Could not embed lyrics in this file.';

  @override
  String get thisSongCannotStoreEmbeddedLyrics =>
      'This song cannot store embedded lyrics. Save a .lrc file instead.';

  @override
  String get embedLyrics => 'Embed Lyrics';

  @override
  String get embedTimingsWarning =>
      'This file format cannot preserve lyric timestamps. Embed plain lyrics without timings instead?';

  @override
  String get embedWithoutTimings => 'Embed without timings';

  @override
  String get saveLyricsFile => 'Save Lyrics File';

  @override
  String get tryAnotherSource => 'Try another source';

  @override
  String get romanizeLyrics => 'Romanize Lyrics';

  @override
  String get showRomanizationUnderKoreanAnd =>
      'Show readings under Korean, Japanese, and Chinese lyrics.';

  @override
  String get lyricsSavingBehavior => 'Lyrics saving behavior';

  @override
  String get lyricsSyncHelp => 'Lyrics Sync Help';

  @override
  String get lyricsSyncStudio => 'Lyrics Sync Studio';

  @override
  String get lyricsText => 'Lyrics Text';

  @override
  String m(Object arg1) {
    return '${arg1}m';
  }

  @override
  String m2(Object arg1) {
    return '${arg1}m';
  }

  @override
  String mAgo(Object arg1) {
    return '${arg1}m ago';
  }

  @override
  String get madeForYou => 'Made For You';

  @override
  String get makeup => 'Makeup';

  @override
  String get manual => 'Manual';

  @override
  String get manualOrder => 'Manual Order';

  @override
  String get manualQueue => 'Manual queue';

  @override
  String get manufacturer => 'Manufacturer';

  @override
  String get mar => 'Mar';

  @override
  String get masterBypassed => 'Master bypassed';

  @override
  String get matchAudioFilename => 'Match Audio Filename';

  @override
  String matchByArtistAlbumAndTrack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '$count file',
    );
    return 'Match $_temp0 by artist, album and track length';
  }

  @override
  String get matchEqToYourHeadphoneModel => 'Match EQ to your headphone model';

  @override
  String get matchNavigation => 'Match navigation';

  @override
  String get matches => 'Matches';

  @override
  String maxB(Object arg1) {
    return 'Max $arg1 B';
  }

  @override
  String get maximumAudioQuality => 'Highest LDAC bitrate (990 kbps)';

  @override
  String get maximumSmoothnessUsesMoreBattery =>
      'Maximum smoothness — uses more battery';

  @override
  String get may => 'May';

  @override
  String get may42026 => 'December 4, 2026';

  @override
  String get mayStopInTheBackgroundOn =>
      'May stop in the background on some devices';

  @override
  String mb(Object arg1) {
    return '$arg1 MB';
  }

  @override
  String get media => 'Media';

  @override
  String get medium => 'Medium';

  @override
  String get menu => 'Menu';

  @override
  String get metadata => 'Metadata';

  @override
  String get multiArtistSupport => 'Multi-Artist Support';

  @override
  String get artistGrouping => 'Artist Grouping';

  @override
  String get recognizeMultipleArtists => 'Recognize Multiple Artists';

  @override
  String get recognizeMultipleArtistsSubtitle =>
      'Group collaborations under each credited artist. Your files and tags stay unchanged.';

  @override
  String get artistSeparators => 'Artist Separators';

  @override
  String get artistSeparatorsSubtitle =>
      'Choose which separators split one credit into several artists.';

  @override
  String get separatorSemicolon => 'Semicolon (;)';

  @override
  String get separatorComma => 'Comma (,)';

  @override
  String get separatorFeaturing => 'Featuring (feat. / ft.)';

  @override
  String get separatorAmpersand => 'Ampersand (&)';

  @override
  String get separatorSlash => 'Slash (/)';

  @override
  String get separatorPlus => 'Plus (+)';

  @override
  String get customSeparators => 'Custom Separators';

  @override
  String get customSeparatorsSubtitle =>
      'Additional separators, one per entry.';

  @override
  String get addCustomSeparator => 'Add Custom Separator';

  @override
  String get customSeparatorHint => 'Enter a separator';

  @override
  String get noCustomSeparators => 'No custom separators';

  @override
  String get artistNameExceptions => 'Artist Name Exceptions';

  @override
  String get artistNameExceptionsSubtitle =>
      'Names containing a separator that must stay whole.';

  @override
  String get addArtistNameException => 'Add Artist Name';

  @override
  String get artistNameExceptionHint => 'e.g. Tyler, The Creator';

  @override
  String get noArtistNameExceptions => 'No exceptions';

  @override
  String get multiArtistLibraryOnly =>
      'These settings only change how Flick groups your library. Audio files are not modified.';

  @override
  String get resetMultiArtistSettings => 'Reset to Defaults';

  @override
  String get resetMultiArtistSettingsSubtitle =>
      'Restore semicolon grouping and clear custom separators and exceptions.';

  @override
  String get resetMultiArtistSettingsMessage =>
      'This only resets artist grouping preferences. Your library and audio files are not changed.';

  @override
  String get metropolitan => 'Metropolitan';

  @override
  String mhz(Object arg1) {
    return '$arg1 MHz';
  }

  @override
  String get mid => 'Mid';

  @override
  String get midFrequenciesOnly => 'Mid frequencies only';

  @override
  String get midnightCityDreams => 'Midnight City Dreams';

  @override
  String get midnightDreams => 'Midnight Dreams';

  @override
  String get milestone => 'Milestone';

  @override
  String get milestones => 'Milestones';

  @override
  String min(Object arg1) {
    return '$arg1 min';
  }

  @override
  String get miniPlayer => 'Mini Player';

  @override
  String get miniPlayerAppearance => 'Mini Player Appearance';

  @override
  String get miniPlayerDefaultsRestored => 'Mini player defaults restored';

  @override
  String get miniPlayerHeight => 'Mini Player Height';

  @override
  String get miniPlayerLayout => 'Mini Player Layout';

  @override
  String get minimal => 'Minimal';

  @override
  String get minimize => 'Minimize';

  @override
  String get minimserverServiioKodi => 'MinimServer · Serviio · Kodi';

  @override
  String get mirrored => 'Mirrored';

  @override
  String get mitLicenseCopyrightC2026Flick =>
      '\nMIT License\n\nCopyright (c) 2026 Flick Player Contributors\n\nPermission is hereby granted, free of charge, to any person obtaining a copy\nof this software and associated documentation files (the \"Software\"), to deal\nin the Software without restriction, including without limitation the rights\nto use, copy, modify, merge, publish, distribute, sublicense, and/or sell\ncopies of the Software, and to permit persons to whom the Software is\nfurnished to do so, subject to the following conditions:\n\nThe above copyright notice and this permission notice shall be included in all\ncopies or substantial portions of the Software.\n\nTHE SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR\nIMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,\nFITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE\nAUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER\nLIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,\nOUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE\nSOFTWARE.\n';

  @override
  String get mix => 'Mix';

  @override
  String mix2(Object arg1) {
    return 'Mix $arg1';
  }

  @override
  String get mixer => 'Mixer';

  @override
  String get mixerManagement => 'Mixer Management';

  @override
  String moAgo(Object arg1) {
    return '${arg1}mo ago';
  }

  @override
  String get mod => 'Mod';

  @override
  String get moderate => 'Moderate';

  @override
  String get mono => 'Mono';

  @override
  String get monthly => 'Monthly';

  @override
  String get more => 'More';

  @override
  String more2(Object arg1, Object arg2) {
    return '$arg1 + $arg2 more';
  }

  @override
  String get moreActions => 'More actions';

  @override
  String get moreArtists => 'More artists';

  @override
  String get moreArtists2 => 'More Artists';

  @override
  String get moreExportOptions => 'More export options';

  @override
  String moreFrom(Object arg1) {
    return 'More from $arg1';
  }

  @override
  String get moreFromArtist => 'More from artist';

  @override
  String get moreFromArtist2 => 'More from Artist';

  @override
  String moreTo(Object arg1, Object arg2) {
    return '$arg1 more to $arg2';
  }

  @override
  String moreToUnlock(Object remaining, Object unit) {
    return '$remaining more $unit to unlock.';
  }

  @override
  String get mossEcosystem => 'Moss Ecosystem';

  @override
  String get mostDlnaServersNeedNoPassword =>
      'Most DLNA servers need no password';

  @override
  String get mostPlayed => 'Most Played';

  @override
  String mostReplayed(Object arg1) {
    return 'Most replayed · $arg1';
  }

  @override
  String get motionArtInBitPerfect => 'Motion Art in Bit-Perfect';

  @override
  String get motionArtIsReplacedWhileBit =>
      'Motion art is replaced while bit-perfect output is active';

  @override
  String get motionArtPlaysDuringBitPerfect =>
      'Motion art plays during bit-perfect audio (may interrupt playback on some DAPs)';

  @override
  String get motionArtRefreshed => 'Motion art refreshed';

  @override
  String get moveEveryStampedLyricForwardOr =>
      'Move every stamped lyric forward or backward together.';

  @override
  String get movement => 'Movement';

  @override
  String ms(Object arg1) {
    return '$arg1 ms';
  }

  @override
  String ms2(Object arg1) {
    return '$arg1 ms';
  }

  @override
  String ms3(Object arg1) {
    return '$arg1 ms';
  }

  @override
  String ms4(Object arg1) {
    return '$arg1 ms';
  }

  @override
  String ms5(Object arg1) {
    return '$arg1 ms';
  }

  @override
  String get multiFilterBands => 'Multi-filter bands';

  @override
  String musicFolders(Object arg1) {
    return '$arg1 music folders';
  }

  @override
  String get mute => 'Mute';

  @override
  String my(Object arg1) {
    return 'My $arg1';
  }

  @override
  String nDb(Object arg1, Object arg2) {
    return '$arg1%\n$arg2 dB';
  }

  @override
  String get nameAZ => 'Name (A-Z)';

  @override
  String narrow(Object amount) {
    return '$amount% narrow';
  }

  @override
  String get nativeDsd => 'Native DSD';

  @override
  String get nativeDsdExperimental => 'Prefer Native DSD';

  @override
  String get nativeDsdExperimentalMayBeBuggy =>
      'Prefer Native DSD — Sends raw DSD to a compatible DAC; falls back to DoP or PCM if unavailable';

  @override
  String get nativeFlickPresetFormat => 'Native Flick preset format';

  @override
  String get naturalEqualizerFeelResponsiveYetSmooth =>
      'Natural equalizer feel — responsive yet smooth';

  @override
  String get natureAmbient => 'Nature Ambient';

  @override
  String get navidromeAirsonicGonic => 'Navidrome · Airsonic · Gonic';

  @override
  String get navigationAppearance => 'Navigation Appearance';

  @override
  String get navigationBar => 'Navigation Bar';

  @override
  String get navigationDefaultsRestored => 'Navigation defaults restored';

  @override
  String get needsMetadata => 'Needs metadata';

  @override
  String negotiated(Object arg1) {
    return 'Negotiated: $arg1';
  }

  @override
  String get neonLimeWithSignalOrangeReplay =>
      'Neon lime with signal-orange Replay accents';

  @override
  String get neonNights => 'Neon Nights';

  @override
  String get neonPulse => 'Neon Pulse';

  @override
  String get neonSkyline => 'Neon Skyline';

  @override
  String get network => 'Network';

  @override
  String get networkSources => 'Network Sources';

  @override
  String neutral(Object amount) {
    return '$amount% neutral';
  }

  @override
  String get neverSynced => 'Never synced';

  @override
  String get newLabel => 'New';

  @override
  String get next => 'Next';

  @override
  String get nextSong => 'Next song';

  @override
  String get nextSong2 => 'Next Song';

  @override
  String nextToGo(Object arg1, Object remaining, Object unit) {
    return 'Next: $arg1 — $remaining $unit to go';
  }

  @override
  String get nextcloudOwncloudSabredav => 'Nextcloud · ownCloud · SabreDAV';

  @override
  String get night => 'Night';

  @override
  String get no => 'No';

  @override
  String get noAchievementsYetKeepListening =>
      'No achievements yet — keep listening';

  @override
  String get noAlbumDataYet => 'No album data yet';

  @override
  String get noAlbumsFound => 'No Albums Found';

  @override
  String get noAppleMusicReleaseFoundTry =>
      'No Apple Music release found. Try editing the artist or album name and searching again.';

  @override
  String get noArtistsFound => 'No Artists Found';

  @override
  String noArtistsMatch(Object _searchQuery) {
    return 'No artists match \"$_searchQuery\"';
  }

  @override
  String get noAudioWasFoundIfThis =>
      'No audio was found. If this folder contains music, a .nomedia file may be hiding it, or Android hasn\'t indexed it yet. Try enabling deep scan, or remove any .nomedia file and re-scan.';

  @override
  String get noCastingDevicesFoundMakeSure =>
      'No casting devices found. Make sure your phone and the receiver are on the same network.';

  @override
  String get noCategoriesSelected => 'No categories selected';

  @override
  String get noChangelogNotesForThisVersion =>
      'No changelog notes for this version yet.';

  @override
  String get noCustomAlbumArtIsSet => 'No custom album art is set yet.';

  @override
  String get noCustomPresetsYet => 'No custom presets yet.';

  @override
  String get noDuplicatesFound => 'No duplicates found';

  @override
  String get noFavoritesYet => 'No Favorites Yet';

  @override
  String get noFeaturedTrackYet => 'No featured track yet';

  @override
  String get noFiltersFoundInPresetFile => 'No filters found in preset file.';

  @override
  String get noFoldersAdded => 'No Folders Added';

  @override
  String get noHistoryYet => 'No History Yet';

  @override
  String get noInternetConnectionPleaseCheckYour =>
      'No internet connection. Please check your network and try again.';

  @override
  String get noLibraryFilesForThisAlbum =>
      'No library files were found for this album.';

  @override
  String get noLogsYet => 'No logs yet.';

  @override
  String get noLyricsFoundOnlineForThis =>
      'No lyrics found online for this song.';

  @override
  String get noLyricsYet => 'No lyrics yet';

  @override
  String get noMatchFound => 'No match found';

  @override
  String get noMatches => 'No matches.';

  @override
  String noMatchesFor(Object _query) {
    return 'No matches for \"$_query\"';
  }

  @override
  String get noMatchesFound => 'No matches found';

  @override
  String get noMatchesTryFewerWordsOr =>
      'No matches. Try fewer words or search online.';

  @override
  String get noMusicYet => 'No Music Yet';

  @override
  String get noNewAdditionsYet => 'No New Additions Yet';

  @override
  String get noNewUpdateFound => 'No new update found.';

  @override
  String get noOnlineArtworkFound => 'No online artwork found';

  @override
  String get noOutputDevicesAvailable => 'No output devices available.';

  @override
  String get noPatchNotesAvailableYet => 'No patch notes available yet.';

  @override
  String get noPlaybackYet => 'No playback yet';

  @override
  String get noPlaylistsYet => 'No playlists yet';

  @override
  String get noPlaylistsYet2 => 'No Playlists Yet';

  @override
  String get noPlaylistsYetNcreateOneIn =>
      'No playlists yet.\nCreate one in the Playlists tab.';

  @override
  String get noRankingDataYet => 'No ranking data yet';

  @override
  String noResultsFor(Object query) {
    return 'No results for \"$query\"';
  }

  @override
  String noResultsFoundFor(Object query) {
    return 'No results found for \"$query\".';
  }

  @override
  String get noRipData => 'No rip data';

  @override
  String get noScanResultsYet => 'No scan results yet';

  @override
  String get noServerPlaylistsFound => 'No server playlists found';

  @override
  String get noServersConnected => 'No servers connected';

  @override
  String get noSongsFound => 'No Songs Found';

  @override
  String get noSongsInThisPlaylist => 'No songs in this playlist';

  @override
  String get noUpcomingQueueItemsYet => 'No upcoming queue items yet.';

  @override
  String get noUpdateAvailable => 'No Update Available';

  @override
  String get noUrbData => 'No URB data';

  @override
  String get noUsbAudioDevicesFound => 'No USB audio devices found';

  @override
  String get noWordTimingYetAutoFill =>
      'No word timing yet. Auto-fill spreads the words evenly as a starting point — or capture them in Word Sync mode.';

  @override
  String get nocturnal => 'Nocturnal';

  @override
  String get none => 'None';

  @override
  String get normalizeEachTrackToMatchLoudness =>
      'Keep songs at more consistent perceived loudness, reducing volume adjustments';

  @override
  String get notAnAlacFile => 'Not an ALAC file';

  @override
  String get notAvailableInBitPerfectMode =>
      'Not available in bit-perfect mode';

  @override
  String get notGrantedEnableSoScansCover =>
      'Not granted — enable so scans cover DSD/DSF/WavPack files the system index may skip';

  @override
  String get notHeld => 'Not held';

  @override
  String get notRecommendedForNormalUsageDsd =>
      'Not recommended for normal usage. DSD playback is unstable and may cause audio glitches.';

  @override
  String get notRegistered => 'Not registered';

  @override
  String get notSet => 'Not set';

  @override
  String get notStampedYet => 'Not stamped yet';

  @override
  String get notVerified => 'Not verified';

  @override
  String get notch => 'Notch';

  @override
  String get notchDepth => 'Notch Depth';

  @override
  String get noticeableTintingFromAlbumArt =>
      'Noticeable tinting from album art.';

  @override
  String get nov => 'Nov';

  @override
  String get now => 'Now';

  @override
  String get nowPlaying => 'Now Playing';

  @override
  String get nowPlaying2 => 'Now playing';

  @override
  String get numberOnArt => 'Number on Art';

  @override
  String get oceanWaves => 'Ocean Waves';

  @override
  String get oct => 'Oct';

  @override
  String get off => 'Off';

  @override
  String get offCropsToFillTheSquare =>
      'Off crops to fill the square; on stretches the artwork edge-to-edge';

  @override
  String get offline => 'Offline';

  @override
  String get onAndroidTheStandardJustAudio =>
      'On Android, Standard (just_audio) now applies native counterparts for EQ, dynamics, balance, and spatial FX on supported devices. Flick\'s High Quality Engine still delivers the most exact version of these controls, so some Android results are approximate.';

  @override
  String get onRepeat => 'On Repeat';

  @override
  String get onboardingBrowseBody =>
      'Swipe between tabs to explore\nSongs, Artists, Albums, and\nPlaylists. Sort and search\nyour entire collection.';

  @override
  String get onboardingBrowseTitle => 'Browse\nYour Music';

  @override
  String get onboardingLibraryBody =>
      'Find music automatically from your\ndevice library, or choose folders\nyou want Flick to scan.\nYou can change this later in Settings.';

  @override
  String get onboardingLibraryTitle => 'Build Your\nLibrary';

  @override
  String get onboardingPlaybackBody =>
      'Tap any song for the full player\nwith waveform seek bar,\nequalizer, lyrics, and ambient\nalbum art visuals.';

  @override
  String get onboardingPlaybackTitle => 'Rich\nPlayback';

  @override
  String get onboardingReadyBody =>
      'Take a short tour of the controls,\nor explore at your own pace.\nNothing plays automatically.';

  @override
  String get onboardingReadyTitle => 'Ready When\nYou Are';

  @override
  String get onboardingWelcomeBody =>
      'A beautiful, fast music player\nbuilt for your local library.\nNo ads. No tracking. Just music.';

  @override
  String get onboardingWelcomeTitle => 'Welcome to\nFlick Player';

  @override
  String get onlineArtistAlbumInformation =>
      'Online artist & album information';

  @override
  String get onlyLibraryEntriesAreRemovedYour =>
      'Only library entries are removed — your audio files stay on disk.';

  @override
  String get onlyReReadFilesThatAre =>
      'Only re-read files that are new or changed.';

  @override
  String get open => 'Open';

  @override
  String get openAndroidSettings => 'Open Android settings';

  @override
  String get openBluetoothCodecSettings => 'Open Bluetooth Codec Settings';

  @override
  String get openFullNotes => 'Open Full Notes';

  @override
  String get openInAppleMusic => 'Open in Apple Music';

  @override
  String get openInPlayStore => 'Open in Play Store';

  @override
  String get openLibrary => 'Open Library';

  @override
  String get openListenbrainzOrgSettings => 'Open listenbrainz.org/settings';

  @override
  String get openManual => 'Open Manual';

  @override
  String get openPlayer => 'Open Player';

  @override
  String get openReleaseNotes => 'Open Release Notes';

  @override
  String get openSourceLicenses => 'Open source licenses';

  @override
  String get openThePlayStoreToInstall =>
      'Open the Play Store to install the latest Flick build';

  @override
  String get openedFromLocker => 'Opened from Latch';

  @override
  String get openslEs => 'OpenSL ES';

  @override
  String get openslEsLegacy => 'OpenSL ES (legacy)';

  @override
  String get orRemoveAllUsingRecommendedPicks =>
      'Or remove all using recommended picks';

  @override
  String get orbital => 'Orbital';

  @override
  String get orbitHeaderBoundaryBody =>
      'Orbit cards and the path can pass behind the Your Library heading and search bar. They stay inside the Songs screen and are clipped at its edges.';

  @override
  String get orbitHeaderBoundaryTitle =>
      'Orbit passes behind the library header';

  @override
  String get orbitLandscapeHint =>
      'Used when the app window is wider than it is tall.';

  @override
  String get orbitLayoutProfile => 'Layout Profile';

  @override
  String get orbitLeftSide => 'Left side';

  @override
  String get orbitPortraitHint =>
      'Used when the app window is taller than it is wide.';

  @override
  String get orbitPreviewHide => 'Hide preview';

  @override
  String get orbitPreviewHint =>
      'Swipe to browse. Nothing plays, queues, or changes your favorites.';

  @override
  String get orbitPreviewShow => 'Show preview';

  @override
  String get orbitRightSide => 'Right side';

  @override
  String get orbitSharedVisuals => 'Shared Visuals';

  @override
  String get orbitSide => 'Orbit Side';

  @override
  String get orbitSideHint => 'Which edge the orbit arc opens toward';

  @override
  String get otherPlaylists => 'Other Playlists';

  @override
  String get ourRustPoweredEngineCleanerSound =>
      'Rust-powered engine with DSP and crossfade support. A good fit for daily listening with effects.';

  @override
  String get outlineTheMiniPlayer => 'Outline the mini player';

  @override
  String get output => 'Output';

  @override
  String get outputDevice => 'Output Device';

  @override
  String get outputMode => 'Output Mode';

  @override
  String get outputRate => 'Output rate';

  @override
  String get overlapTheEndOfATrack =>
      'Overlap the end of a track with the next';

  @override
  String get overlayPermissionIsRequiredToShow =>
      'Overlay permission is required to show the floating player';

  @override
  String get overviewMetricsChooseUpTo3 => 'Overview metrics · choose up to 3';

  @override
  String get paired => 'Paired';

  @override
  String get parametric => 'Parametric';

  @override
  String parametricBandsWithIndependentFrequency(Object arg1) {
    return '$arg1 parametric bands with independent frequency, gain, and Q shaping. Tap to interact.';
  }

  @override
  String get parametricEq => 'Parametric EQ';

  @override
  String get passthrough => 'Passthrough';

  @override
  String get password => 'Password';

  @override
  String get pasteOrTypeTheSongLyrics =>
      'Paste or type the song lyrics here — one line per row';

  @override
  String get pasteYourListenbrainzToken => 'Paste your ListenBrainz token';

  @override
  String get patchNotes => 'Patch Notes';

  @override
  String get pause => 'Pause';

  @override
  String get pauseOnBluetoothConnect => 'Pause on Bluetooth Connect';

  @override
  String get pauseOnDisconnect => 'Pause on Disconnect';

  @override
  String get pauseOnUsbDacAttach => 'Pause on USB DAC Attach';

  @override
  String get pauseOnUsbDacDetach => 'Pause on USB DAC Detach';

  @override
  String get pcmFrames => 'PCM Frames';

  @override
  String get peakHour => 'Peak hour';

  @override
  String get peaking => 'Peaking';

  @override
  String get permission => 'Permission';

  @override
  String get personalPlaylist => 'Personal playlist';

  @override
  String get phoneAndHeadsetVolumeAreIndependent =>
      'Phone and headset volume are independent';

  @override
  String get phoneAndHeadsetVolumeAreLinked =>
      'Phone and headset volume are linked';

  @override
  String get photoFraming => 'Photo framing';

  @override
  String get pickALineWithLyrics => 'Pick a line with lyrics';

  @override
  String get pickALyricLineIn =>
      '1. Pick a lyric line in Lines, then switch to Tools.\n2. Press play and tap the big \"Tap Word\" button as you hear each word — the first tap also stamps the line.\n3. Tap a word chip to nudge, re-time, or clear it.\n4. Lines with every word stamped save with per-word karaoke timing.';

  @override
  String get pickAgain => 'Pick again';

  @override
  String get pickImage => 'Pick Image';

  @override
  String get pickUpExactlyWhereYourLast =>
      'Pick up exactly where your last sessions left off.';

  @override
  String get pinchApartNarrowerHigherQNpinch =>
      'Pinch apart = narrower (higher Q)\nPinch together = wider (lower Q)';

  @override
  String get pitch => 'Pitch';

  @override
  String pitchSemitones(int semitones) {
    String _temp0 = intl.Intl.pluralLogic(
      semitones,
      locale: localeName,
      other: '$semitones semitones',
      one: '$semitones semitone',
    );
    return '$_temp0';
  }

  @override
  String get pixelatedLightestOnMemory => 'Pixelated — lightest on memory';

  @override
  String get plain => 'Plain';

  @override
  String get plainText => 'Plain Text';

  @override
  String get play => 'Play';

  @override
  String get playAFewSongsAndThis =>
      'Play a few songs and this page will start filling with mixes, artists, and shortcuts.';

  @override
  String get playAFewTracksTodayTo =>
      'Play a few tracks today to build your daily recap.';

  @override
  String get playARandomLibrarySongWhen =>
      'Play a random library song when the queue ends';

  @override
  String get playAgain => 'Play Again';

  @override
  String get playAtTheRecordedLevel =>
      'Keep the recorded loudness without adjustment';

  @override
  String get playBadges => 'Play badges';

  @override
  String get playCategoriesInRandomOrderTracks =>
      'Play categories in random order, tracks in sequence';

  @override
  String get playInOrder => 'Play in order';

  @override
  String get playNext => 'Play next';

  @override
  String get playStoreUpdatesUseGooglePlay =>
      'Play Store updates use Google Play In-App Update API (governed by Google\'s privacy policies). Patch notes are fetched from GitHub Releases API without sending personal data.';

  @override
  String get playback => 'Playback';

  @override
  String get playbackCacheLimit => 'Playback Cache Limit';

  @override
  String playbackCacheLimit2(Object arg1) {
    return 'Playback cache limit: $arg1';
  }

  @override
  String get playbackCacheUnlimited => 'Playback cache unlimited';

  @override
  String get playbackContinuesWhenABluetoothDevice =>
      'Playback continues when a Bluetooth device connects';

  @override
  String get playbackContinuesWhenAUsbDac =>
      'Playback continues when a USB DAC is plugged in';

  @override
  String get playbackContinuesWhenAUsbDac2 =>
      'Playback continues when a USB DAC is unplugged';

  @override
  String get playbackContinuesWhenAudioOutput =>
      'Playback continues when audio output disconnects';

  @override
  String get playbackContinuesWhenTheAppIs =>
      'Playback continues when the app is swiped away';

  @override
  String get playbackDesynced => 'Playback desynced';

  @override
  String get playbackDisplay => 'Playback & Display';

  @override
  String get playbackEngine => 'Playback Engine';

  @override
  String get playbackIsUsingAndroidManagedOutput =>
      'Playback is using Android-managed output and may be resampled.';

  @override
  String get playbackIsUsingTheStandardAndroid =>
      'Playback is using the standard Android output path.';

  @override
  String get playbackModeWillUpdateAfterThe =>
      'Playback mode will update after the next route or playback refresh.';

  @override
  String get playbackPath => 'Playback Path';

  @override
  String get playbackPausesWhenABluetoothAudio =>
      'Playback pauses when a Bluetooth audio device connects';

  @override
  String get playbackPausesWhenAUsbDac =>
      'Playback pauses when a USB DAC is plugged in';

  @override
  String get playbackPausesWhenAUsbDac2 =>
      'Playback pauses when a USB DAC is physically unplugged';

  @override
  String get playbackPausesWhenBluetoothOrHeadphones =>
      'Playback pauses when Bluetooth or headphones disconnect';

  @override
  String get playbackPausesWhileNotificationSoundsPlay =>
      'Playback pauses while notification sounds play';

  @override
  String get playbackResumesWhenADeviceReconnects =>
      'Playback resumes when a device reconnects within 30 seconds';

  @override
  String get playbackSpeed => 'Playback Speed';

  @override
  String get playbackStopsWhenTheAppIs =>
      'Playback stops when the app is swiped away';

  @override
  String played(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '$count song',
    );
    return '$_temp0 played';
  }

  @override
  String get artworkSide => 'Artwork side';

  @override
  String get lyricsPlacement => 'Lyrics replace';

  @override
  String get lyricsOnAlbumArt => 'Album art';

  @override
  String get lyricsOnSongInfo => 'Song info';

  @override
  String get playerPaneLeft => 'Left';

  @override
  String get playerPaneRight => 'Right';

  @override
  String get playerLayout => 'Player Layout';

  @override
  String get playerMenuAddToPlaylist => 'Add to Playlist';

  @override
  String get playerMenuAddToQueue => 'Add to Queue';

  @override
  String get playerMenuEditMetadata => 'Edit Metadata';

  @override
  String get playerMenuRefreshAlbumArt => 'Refresh Motion Art';

  @override
  String get playerMenuSetAlbumArt => 'Set Album Art';

  @override
  String get playerMenuShare => 'Share';

  @override
  String get playerMenuSleepTimer => 'Sleep Timer';

  @override
  String playlist(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists',
      one: '$count playlist',
    );
    return '$_temp0';
  }

  @override
  String get playlist2 => 'Playlist';

  @override
  String get playlistCoverRemoved => 'Playlist cover removed';

  @override
  String get playlistCoverUpdated => 'Playlist cover updated';

  @override
  String playlistCreated(Object arg1) {
    return 'Playlist \"$arg1\" created';
  }

  @override
  String get playlistExportAndroidOnly =>
      'Playlist export is currently supported on Android only.';

  @override
  String get playlistImportAndroidOnly =>
      'Playlist import is currently supported on Android only.';

  @override
  String get playlistName => 'Playlist name';

  @override
  String get playlistNotFound => 'Playlist not found';

  @override
  String playlistRenamed(Object arg1) {
    return 'Playlist renamed to \"$arg1\"';
  }

  @override
  String get playlists => 'Playlists';

  @override
  String plays(Object arg1) {
    return '$arg1 plays';
  }

  @override
  String plays2(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plays',
      one: '1 play',
    );
    return '$_temp0';
  }

  @override
  String get playsInRotation => 'plays in rotation';

  @override
  String get pleaseEnterAPlaylistName => 'Please enter a playlist name';

  @override
  String get pleaseEnterYourListenbrainzUserToken =>
      'Please enter your ListenBrainz user token.';

  @override
  String get portrait => 'Portrait';

  @override
  String get portraitLayoutReset => 'Portrait layout reset';

  @override
  String posterPreviewPlays(Object arg1, Object arg2) {
    return '$arg1 poster preview. $arg2 plays.';
  }

  @override
  String get preAmp => 'Pre-amp';

  @override
  String get preamp => 'Preamp';

  @override
  String get preferences => 'Preferences';

  @override
  String get preloadAudioData => 'Preload audio data';

  @override
  String get preloadLibraryAudio => 'Preload Library Audio';

  @override
  String get preloadingAudio => 'Preloading Audio';

  @override
  String preloadingAudio2(Object arg1, Object arg2) {
    return 'Preloading audio $arg1/$arg2';
  }

  @override
  String get preloadingAudio3 => 'Preloading audio';

  @override
  String get preparing => 'Preparing…';

  @override
  String get presence => 'Presence';

  @override
  String preset(Object activePresetName) {
    return 'Preset: $activePresetName';
  }

  @override
  String get presetFileIsEmpty => 'Preset file is empty.';

  @override
  String get presetImportedWithAdjustments =>
      'Preset imported with adjustments';

  @override
  String get presetName => 'Preset name';

  @override
  String get presets => 'Presets';

  @override
  String get pressBackAgainToExit => 'Press back again to exit';

  @override
  String get preventClipping => 'Prevent Clipping';

  @override
  String get preview => 'Preview';

  @override
  String get previewUse => 'Preview & Use';

  @override
  String get previousSong => 'Previous song';

  @override
  String get previousSong2 => 'Previous Song';

  @override
  String get prewarming => 'Prewarming';

  @override
  String get prioritiseConnectionStability => 'Prioritise connection stability';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get processingLive => 'Processing live';

  @override
  String get product => 'Product';

  @override
  String get productId => 'Product ID';

  @override
  String get progress => 'Progress';

  @override
  String get progressBar => 'Progress Bar';

  @override
  String get protocol => 'Protocol';

  @override
  String get pulledFromYourLateSessionPlays =>
      'Pulled from your late-session plays';

  @override
  String get purple => 'Purple';

  @override
  String get queue => 'Queue';

  @override
  String queue2(Object count) {
    return 'Queue $count';
  }

  @override
  String get queueIsEmpty => 'Queue is empty';

  @override
  String queued(Object arg1) {
    return 'Queued \"$arg1\"';
  }

  @override
  String queuedSongs(Object arg1) {
    return 'Queued $arg1 songs';
  }

  @override
  String queuedSongs3(Object arg1) {
    return 'Queued $arg1 songs';
  }

  @override
  String get quickAccess => 'Quick Access';

  @override
  String get quickActions => 'Quick Actions';

  @override
  String get quickOrFullReIndexOf => 'Quick or full re-index of all folders';

  @override
  String get quickScan => 'Quick scan';

  @override
  String get random => 'Random';

  @override
  String get rate => 'Rate';

  @override
  String get rating => 'Rating';

  @override
  String get ratio => 'Ratio';

  @override
  String get rawDsdStreamToDacRequires =>
      'Raw DSD stream to DAC. Requires ENCODING_DSD hardware support; otherwise falls back to DoP or PCM automatically.';

  @override
  String get rawPcm => '→ Raw PCM';

  @override
  String get reReadMetadataForEveryFile =>
      'Re-read metadata for every file. Slower; use when tags look stale.';

  @override
  String get readMode => 'Read Mode';

  @override
  String get readingTheCoverColors => 'Reading the cover colors…';

  @override
  String readyToRemoveSongKeepingIn(int count, Object kept) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '$count song',
    );
    return 'Ready to remove $_temp0 — keeping $kept in total.';
  }

  @override
  String recapSavedAs(Object format) {
    return 'Recap saved as $format';
  }

  @override
  String recentPicksOnHand(Object arg1) {
    return '$arg1 recent picks on hand';
  }

  @override
  String get recentlyAdded => 'Recently Added';

  @override
  String get recentlyAddedTracksWaitingForMore =>
      'Recently added tracks waiting for more play time.';

  @override
  String get recentlyPlayed => 'Recently Played';

  @override
  String get recommended => 'Recommended';

  @override
  String get recommendedOnly => 'Recommended only';

  @override
  String get reconnectAttempts => 'Reconnect Attempts';

  @override
  String get reconnectNow => 'Reconnect Now';

  @override
  String get reconnectToTheInternetToScan =>
      'Reconnect to the internet to scan for updates';

  @override
  String get reconnectToWiFiOrMobile =>
      'Reconnect to Wi-Fi or mobile data so Flick can scan again';

  @override
  String get reconnectionFailed => 'Reconnection failed';

  @override
  String get reconnectionSuccessful => 'Reconnection successful';

  @override
  String get recorded => 'Recorded';

  @override
  String get refreshAppleMusic => 'Refresh Apple Music';

  @override
  String get refreshDevices => 'Refresh Devices';

  @override
  String get refreshDevices2 => 'Refresh devices';

  @override
  String get refreshOutputs => 'Refresh outputs';

  @override
  String get refreshRate => 'Refresh Rate';

  @override
  String get refreshingAppleMusicData => 'Refreshing Apple Music data';

  @override
  String get registeredNotClaimed => 'Registered, not claimed';

  @override
  String get reinitializingPlayback => 'Reinitializing playback…';

  @override
  String get release => 'Release';

  @override
  String get remove => 'Remove';

  @override
  String get removeAll => 'Remove all';

  @override
  String get removeAllSongs => 'Remove All Songs?';

  @override
  String get removeAllSongs2 => 'Remove All Songs';

  @override
  String get removeAllWithBestPicks => 'Remove all with best picks?';

  @override
  String removeAndAllOfItsSongs(Object arg1) {
    return 'Remove \"$arg1\" and all of its songs from your library? Files on disk are not deleted.';
  }

  @override
  String get removeCustomArt => 'Remove Custom Art';

  @override
  String get removeCover => 'Remove cover';

  @override
  String get removeDuplicates => 'Remove Duplicates';

  @override
  String removeDuplicates2(Object toRemove) {
    return 'Remove $toRemove duplicates?';
  }

  @override
  String removeDuplicates3(Object toRemove) {
    return 'Remove $toRemove duplicates';
  }

  @override
  String get removeFolder => 'Remove Folder?';

  @override
  String get removeFromFavorites => 'Remove from Favorites';

  @override
  String get removeFromFavorites2 => 'Remove from favorites';

  @override
  String get removeFromLibrary => 'Remove from Library';

  @override
  String get removeFromPlaylist => 'Remove from Playlist';

  @override
  String get removeSelected => 'Remove selected';

  @override
  String get removeServer => 'Remove server?';

  @override
  String get removeServer2 => 'Remove server';

  @override
  String get removeTheDatabaseEntriesOrDelete =>
      'Remove the database entries or delete the files from your device. This cannot be undone.';

  @override
  String get removeTheDatabaseEntryOrDelete =>
      'Remove the database entry or delete the file from your device. This cannot be undone.';

  @override
  String get removeTheseSongsFromYourLibrary =>
      'Remove these songs from your library. The files on your device will not be affected.';

  @override
  String get removeThisSongFromYourLibrary =>
      'Remove this song from your library. The file on your device will not be affected.';

  @override
  String removedCustomAlbumArtFor(Object arg1) {
    return 'Removed custom album art for \"$arg1\".';
  }

  @override
  String removedCustomAlbumArtFor2(Object arg1) {
    return 'Removed custom album art for \"$arg1\".';
  }

  @override
  String removedDuplicatesKept(Object arg1, Object arg2) {
    return 'Removed $arg1 duplicates — kept $arg2.';
  }

  @override
  String removedFromFavorites(Object arg1) {
    return 'Removed \"$arg1\" from favorites';
  }

  @override
  String removedFromFavorites2(Object arg1) {
    return 'Removed $arg1 from favorites';
  }

  @override
  String get removedFromFavorites3 => 'Removed from favorites';

  @override
  String removedFromLibrary(Object arg1) {
    return 'Removed \"$arg1\" from library';
  }

  @override
  String removedSongsFromFavorites(Object arg1) {
    return 'Removed $arg1 songs from favorites';
  }

  @override
  String removedSongsFromLibrary(Object arg1) {
    return 'Removed $arg1 songs from library';
  }

  @override
  String get removing => 'Removing…';

  @override
  String get removingDuplicates => 'Removing duplicates…';

  @override
  String get rename => 'Rename';

  @override
  String get renamePreset => 'Rename Preset';

  @override
  String repeat(Object arg1) {
    return 'Repeat: $arg1';
  }

  @override
  String get repeatMode => 'Repeat Mode';

  @override
  String get repeatRewind => 'Repeat Rewind';

  @override
  String get replaceAlbumNameWithAVerified =>
      'Replace the album name with a bit-perfect capsule while bit-perfect output is active';

  @override
  String get replay => 'Replay';

  @override
  String get replayCouldnTLoad => 'Replay couldn’t load.';

  @override
  String get replayStudio => 'Replay Studio';

  @override
  String get replayTheTutorialAndFeatureGuide =>
      'Replay the tutorial and feature guide';

  @override
  String get replaygain => 'ReplayGain';

  @override
  String get replaygainScan => 'ReplayGain Scan';

  @override
  String get reportedOutputRate => 'Reported Output Rate';

  @override
  String get requestedOutputRate => 'Requested Output Rate';

  @override
  String get requiredToDetectDevicesCodecsAnd =>
      'Required to detect devices, codecs, and battery levels';

  @override
  String get resampler => 'Resampler';

  @override
  String get rescanLibrary => 'Rescan Library';

  @override
  String get reset => 'Reset';

  @override
  String get resetArtwork => 'Reset artwork';

  @override
  String get resetArtworkDescription =>
      'Re-detect artwork from this album\'s files? Auto-detected covers are replaced with artwork read from the files; custom artwork is kept.';

  @override
  String resetArtworkFor(Object arg1) {
    return 'Reset artwork for \"$arg1\".';
  }

  @override
  String resetArtworkFor2(Object arg1) {
    return 'Reset artwork for \"$arg1\".';
  }

  @override
  String get resetCardDesign => 'Reset card design';

  @override
  String get resetDeclinedUsbDacs => 'Reset Declined USB DACs';

  @override
  String get resetDynamics => 'Reset Dynamics';

  @override
  String get resetFx => 'Reset FX';

  @override
  String get resetMiniPlayerToDefaults => 'Reset Mini Player to Defaults';

  @override
  String get resetNavigationToDefaults => 'Reset Navigation to Defaults';

  @override
  String get resetPreferences => 'Reset Preferences';

  @override
  String get resetStreakData => 'Reset streak data?';

  @override
  String get resetStreakData2 => 'Reset Streak Data';

  @override
  String get resetTo0Db => 'Reset to 0 dB';

  @override
  String get resetToDefaults => 'Reset to Defaults';

  @override
  String get adaptivePlayerLayoutSizeHint =>
      '100% is the recommended size for your screen.';

  @override
  String get resetAllPlayerLayoutsDescription =>
      'Restore the recommended sizes and positions for your screen in both player modes and orientations. This removes your custom layout adjustments.';

  @override
  String get playerLayoutsReset => 'Player layouts reset to defaults';

  @override
  String get resolution => 'Resolution';

  @override
  String get resonance => 'Resonance';

  @override
  String get restart => 'Restart';

  @override
  String get restartRequired => 'Restart required';

  @override
  String get restartTheAppToApplyPlayback =>
      'Restart the app to apply playback changes.';

  @override
  String get restartYourDeviceToApplyOutput =>
      'Restart your device to apply output format changes.';

  @override
  String get restartingFlick => 'Restarting Flick';

  @override
  String get restoreDefaultProgressBarSize =>
      'Restore the selected progress bar style to its default size.';

  @override
  String get restoreThisProfilesOrbitLayout =>
      'Restore this profile\'s original orbit layout';

  @override
  String results(Object arg1) {
    return 'Results ($arg1)';
  }

  @override
  String get resumeAFamiliarFavoriteOrShuffle =>
      'Resume a familiar favorite or shuffle one of the mixes made from your listening.';

  @override
  String get resumeOnReconnect => 'Resume on Reconnect';

  @override
  String get retakePhoto => 'Retake photo';

  @override
  String get retroFuture => 'Retro Future';

  @override
  String get retry => 'Retry';

  @override
  String get reviewBeforeYouClean => 'Review before you clean';

  @override
  String get right => 'Right';

  @override
  String get rightBottom => 'Right (bottom)';

  @override
  String get rightBottomButton => 'Right (Bottom) Button';

  @override
  String get rightTop => 'Right (top)';

  @override
  String get rightTopButton => 'Right (Top) Button';

  @override
  String get ripSource => 'Rip Source';

  @override
  String get root => 'Root';

  @override
  String get rotationSeek => 'rotation seek';

  @override
  String get roundedAlbumArtCardWithA =>
      'Rounded album art card with a blurred album-art background.';

  @override
  String get route => 'Route';

  @override
  String get routesBluetoothThroughTheHiRes =>
      'Routes Bluetooth through Flick\'s High Quality Engine (hi-res)';

  @override
  String get routesBluetoothThroughTheRustEngine =>
      'Routes Bluetooth through Flick\'s High Quality Engine';

  @override
  String get runAnotherPlayStoreUpdateScan =>
      'Run another Play Store update scan right now';

  @override
  String get runAnotherUpdateScanRightNow =>
      'Run another update scan right now';

  @override
  String get rustViaOboe => 'Flick\'s High Quality Engine';

  @override
  String get rustViaOboeHighRes => 'Flick\'s High Quality Engine (high-res)';

  @override
  String s(Object arg1) {
    return '${arg1}s';
  }

  @override
  String s2(Object arg1) {
    return '$arg1 s';
  }

  @override
  String sAgo(Object arg1) {
    return '${arg1}s ago';
  }

  @override
  String get sCurve => 'S-Curve';

  @override
  String get sambaWindowsShareTransportPending => 'Samba · Windows share';

  @override
  String get sampleArtist => 'Sample artist';

  @override
  String get samplePreview => 'Sample preview';

  @override
  String get sampleRate => 'Sample rate';

  @override
  String get sampleRate2 => 'Sample Rate';

  @override
  String get sampleRates => 'Sample Rates';

  @override
  String get sampleSongPreviewOnly => 'Sample song · preview only';

  @override
  String get samples => 'Samples';

  @override
  String get save => 'Save';

  @override
  String get saveAsText => 'Save as text';

  @override
  String get saveChanges => 'Save Changes';

  @override
  String get saveConnect => 'Save & Connect';

  @override
  String get saveCreatesAnLrcFileIf =>
      'Save creates an `.lrc` file. If some lines are not stamped yet, Flick fills their times automatically so the file stays usable. Lines with fully stamped words export with per-word karaoke timing.';

  @override
  String get saveCurrentAsPreset => 'Save current as preset';

  @override
  String get saveCustomizeReplay => 'Save / customize Replay';

  @override
  String get saveInFlick => 'Save in Flick';

  @override
  String get saveLogs => 'Save logs';

  @override
  String get saveLrcFile => 'Save LRC File';

  @override
  String get saveLrcFile2 => 'Save LRC file';

  @override
  String get saveLyrics => 'Save Lyrics';

  @override
  String get savePng => 'Save PNG';

  @override
  String get savePreset => 'Save Preset';

  @override
  String get saveTheCurrentEqAsJson => 'Save the current EQ as JSON or TXT';

  @override
  String get saved => 'Saved';

  @override
  String get savedAgain => 'Saved · again';

  @override
  String get savedAndVerified => 'Saved and verified';

  @override
  String savedCollections(Object playlistCount) {
    return '$playlistCount saved collections';
  }

  @override
  String get savedLyricsAndLinkedThemTo =>
      'Saved lyrics and linked them to this song.';

  @override
  String get savedLyricsBesideTheSongAs =>
      'Saved lyrics beside the song as an `.lrc` file.';

  @override
  String get savedLyricsToTheChosenLocation =>
      'Saved lyrics to the chosen location.';

  @override
  String get savedPlaylistsAndQuickJumpsInto =>
      'Saved playlists and quick jumps into your library organization.';

  @override
  String get savedToGallery => 'Saved to gallery';

  @override
  String savedToNNNshareIt(Object path) {
    return 'Saved to:\n$path\n\nShare it now?';
  }

  @override
  String savedToYourGallery(Object arg1) {
    return '$arg1 saved to your gallery';
  }

  @override
  String get savedVerificationPending => 'Saved (verification pending)';

  @override
  String get saving => 'Saving...';

  @override
  String get saving2 => 'Saving';

  @override
  String get savingRecapAndroidOnly =>
      'Saving recap images is currently supported on Android only.';

  @override
  String get scaleOfTheCenteredFocusedSong =>
      'Scale of the centered, focused song card';

  @override
  String get scalesWithWidgetSizeAutomatically =>
      'Scales with widget size automatically';

  @override
  String get scanAgain => 'Scan again';

  @override
  String get scanIssuePermission =>
      'Flick lost access to this folder. Grant folder access again or reselect the folder, then retry.';

  @override
  String get scanIssueStorage =>
      'Storage is unavailable or full. Reconnect the storage, check free space, then retry.';

  @override
  String get scanIssueIncomplete =>
      'The scan could not finish completely, so existing songs were kept. Retry when the storage is readable.';

  @override
  String scanTracksAvailable(int count) {
    return '$count tracks available';
  }

  @override
  String scanTracksAvailableEnriching(int count) {
    return '$count tracks available · finishing optional details';
  }

  @override
  String get scanReadyDetailsContinue =>
      'Tracks are ready to browse and play. Artwork and metadata continue in the background.';

  @override
  String get scanResumePrompt =>
      'An earlier scan was interrupted. Resume to continue safely; songs already found remain available.';

  @override
  String get scanProgressiveUpdates => 'Progressive scan results';

  @override
  String get scanProgressiveUpdatesSubtitle =>
      'Show tracks as soon as they are available and let artwork and metadata finish in the background. Turn off to wait for artwork before the scan finishes.';

  @override
  String get scanResume => 'Resume scan';

  @override
  String get scanComplete => 'Scan Complete';

  @override
  String get scanFailedPleaseTryAgain => 'Scan failed. Please try again.';

  @override
  String get safScanSessionClosed => 'SAF scan session is closed';

  @override
  String get mediaStoreScanSessionClosed => 'MediaStore scan session is closed';

  @override
  String get safScanStartNoSession =>
      'Failed to start SAF scan: no session returned';

  @override
  String get mediaStoreScanStartNoSession =>
      'Failed to start MediaStore scan: no session returned';

  @override
  String get scanForDevices => 'Scan for devices';

  @override
  String get scanProgress => 'Scan progress';

  @override
  String get scanReplaygain => 'Scan ReplayGain';

  @override
  String get scanningForDuplicates => 'Scanning for duplicates…';

  @override
  String get scanningSettings => 'Scanning Settings';

  @override
  String scanningSongsFound(Object count) {
    return 'Scanning... $count songs found';
  }

  @override
  String get scanningYourLibrary => 'Scanning your library…';

  @override
  String get scroll => 'Scroll';

  @override
  String get scrollForMore => 'Scroll for more';

  @override
  String get scrollingPausesWhenReducedMotionIs =>
      'Scrolling pauses when reduced motion is enabled';

  @override
  String get seamlessTransitionBetweenTracks =>
      'Seamless transition between tracks';

  @override
  String get search => 'Search';

  @override
  String get searchAgain => 'Search Again';

  @override
  String get searchArtistTitle => 'Search artist + title...';

  @override
  String get searchArtists => 'Search artists...';

  @override
  String get searchFailed => 'Search failed';

  @override
  String searchFailed2(Object e) {
    return 'Search failed: $e';
  }

  @override
  String get searchHeadphones => 'Search headphones…';

  @override
  String searchModelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count models',
      one: '$count model',
    );
    return 'Search $_temp0…';
  }

  @override
  String get searchOnline => 'Search Online';

  @override
  String get searchOnline2 => 'Search online';

  @override
  String get searchOnlineCreateYourOwnSynced =>
      'Search online, create your own synced lyrics, or import an existing file.';

  @override
  String get searchOnlineLyrics => 'Search Online Lyrics';

  @override
  String get searchPlayback => 'Search Playback';

  @override
  String get searchResults => 'Search Results';

  @override
  String get searchSongsArtists => 'Search songs, artists...';

  @override
  String get searchSongsArtistsAlbums => 'Search songs, artists, albums...';

  @override
  String get searchTheManual => 'Search the manual...';

  @override
  String get searchSettings => 'Search settings…';

  @override
  String get searchYourLibrary => 'Search your library';

  @override
  String get searching => 'Searching…';

  @override
  String get searchingOnline => 'Searching online';

  @override
  String get searchingTheLocalNetwork => 'Searching the local network…';

  @override
  String get secondsOfInactivityBeforeCollapsing =>
      'Seconds of inactivity before collapsing';

  @override
  String get seeAll => 'See all';

  @override
  String seeAll2(Object count) {
    return 'See all $count';
  }

  @override
  String get seeWhatIsNewInThis => 'See what is new in this update';

  @override
  String get select => 'Select';

  @override
  String get selectAFolderToScan => 'Select a folder to scan';

  @override
  String get selectALineAndEdit =>
      '1. Select a line and edit its timestamp directly, or use \"Use Current Time\".\n2. In the word timeline, drag a boundary to stretch or shrink the segment before it — edits snap to 10ms.\n3. Tap letters in the inspector to split a word into separately timed syllables (slow-then-fast pacing), then drag their boundaries.\n4. Drag the last boundary (or use Length ±) to retime the next line. Use Auto-fill to seed evenly spaced words.\n5. Use the shift controls to move all stamped lyrics together.\n6. Save to generate the final `.lrc` file.';

  @override
  String get selectARelease => 'Select a release';

  @override
  String get selectAll => 'Select All';

  @override
  String get selectAll2 => 'Select all';

  @override
  String get selectDevice => 'Select Device';

  @override
  String selected(Object count) {
    return '$count selected';
  }

  @override
  String get selectedFileIsNotASupported =>
      'Selected file is not a supported image.';

  @override
  String selectedOfSong(Object selected, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '$count song',
    );
    return '$selected selected of $_temp0';
  }

  @override
  String get selectedPlaylistFileIsEmpty => 'Selected playlist file is empty';

  @override
  String get selectedSize => 'Selected Size';

  @override
  String get sep => 'Sep';

  @override
  String get separateFromNavBar => 'Separate from Nav Bar';

  @override
  String get separateTheMiniPlayerToCustomize =>
      'Separate the mini player to customize its width and gap. Your custom values are saved while joined.';

  @override
  String get serialNumber => 'Serial Number';

  @override
  String serverPlaylistSyncFailed(Object e) {
    return 'Server playlist sync failed: $e';
  }

  @override
  String get serverUrl => 'Server URL';

  @override
  String get allowInsecureHttp => 'Allow insecure HTTP';

  @override
  String get allowInsecureHttpDescription =>
      'Credentials are sent unencrypted. Enable only for a trusted LAN server.';

  @override
  String get serverPasswordReentryRequired =>
      'Enter the password again for the new server URL or account.';

  @override
  String get serverUrlContainsCredentials =>
      'Remove the username or password from the server URL; use the username and password fields instead.';

  @override
  String serverUrlInvalid(String label) {
    return 'Invalid server URL for $label.';
  }

  @override
  String serverUrlUnsupportedScheme(String label) {
    return 'Unsupported URL scheme for $label.';
  }

  @override
  String get serverRequiresHttps =>
      'This server uses unencrypted HTTP. Use an https:// URL, or enable \"Allow insecure HTTP\" for a trusted LAN server.';

  @override
  String get credentialStorageVerifyFailed =>
      'Could not verify secure credential storage. Try again.';

  @override
  String get credentialStorageSaveFailed =>
      'Could not save credentials securely. Try again.';

  @override
  String get credentialStorageDecryptFailed =>
      'Stored credentials could not be decrypted on this device. Re-enter them in Settings > Network sources.';

  @override
  String get credentialStorageUnreadable =>
      'Stored credentials are unreadable. Re-enter them in Settings > Network sources.';

  @override
  String credentialServerMismatch(String label) {
    return 'The saved credentials belong to a different server or account. Re-enter the password for $label.';
  }

  @override
  String credentialMissing(String label) {
    return 'Credentials for $label are missing. Re-enter them in Settings > Network sources.';
  }

  @override
  String get credentialSaveConflict =>
      'This server changed while you were editing it. Reopen it and try again.';

  @override
  String get session => 'Session';

  @override
  String get setAlbumArt => 'Set Album Art';

  @override
  String get setCover => 'Set cover';

  @override
  String get setToNow => 'Set to Now';

  @override
  String get settings => 'Settings';

  @override
  String get shadow => 'Shadow';

  @override
  String get shadowJazz => 'Shadow Jazz';

  @override
  String get share => 'Share';

  @override
  String shareFailed(Object e) {
    return 'Share failed: $e';
  }

  @override
  String get sharedSecret => 'Shared Secret';

  @override
  String get sharpRecommended => 'Sharp (recommended)';

  @override
  String get showASystemOverlayMiniPlayer =>
      'Show a system overlay mini-player over other apps';

  @override
  String get showAThinPlaybackProgressLine =>
      'Show a thin playback progress line';

  @override
  String get showAlbum => 'Show album';

  @override
  String get showAlbum2 => 'Show Album';

  @override
  String get showAlbumArtwork => 'Show album artwork.';

  @override
  String get showAlbumArtworkOnTheMini =>
      'Show album artwork on the mini player';

  @override
  String get showAppleMusicBiographiesRecommendationsAnd =>
      'Show Apple Music biographies, similar artists, top songs, album notes, and artist portraits.';

  @override
  String get showArtist => 'Show artist';

  @override
  String get showArtist2 => 'Show Artist';

  @override
  String get showArtistBelowSongTitle => 'Show artist below song title';

  @override
  String get showFileInfo => 'Show file info';

  @override
  String get showFileInfo2 => 'Show File Info';

  @override
  String get showFrame => 'Show frame';

  @override
  String get showFrame2 => 'Show Frame';

  @override
  String get showGlow => 'Show Glow';

  @override
  String get showLabels => 'Show Labels';

  @override
  String get showLess => 'Show less';

  @override
  String get showLyrics => 'Show lyrics';

  @override
  String get showMore => 'Show more';

  @override
  String get showMoreArtByFadingOnly =>
      'Show more art by fading only the bottom of the header and lowering body content';

  @override
  String get showOrHideHomeScreenSections =>
      'Show or hide home screen sections';

  @override
  String get showOrbitPath => 'Show Orbit Path';

  @override
  String get showOtherArtistsOnAlbumPages =>
      'Show other artists on album pages';

  @override
  String get showPassword => 'Show password';

  @override
  String get showPlaylistPreviewsOnTheHome =>
      'Show playlist previews on the home screen';

  @override
  String get showRecentlyPlayedArtistsOnThe =>
      'Show recently played artists on the home screen';

  @override
  String get showRelatedAlbumsOnAlbumPages =>
      'Show related albums on album pages';

  @override
  String get showSmartMixesGeneratedFromYour =>
      'Show smart mixes generated from your listening habits';

  @override
  String get showTheArtistBelowTheSong =>
      'Show the artist below the song title';

  @override
  String get showTheAtAGlanceSummary =>
      'Show the \"at a glance\" summary on Artists/Albums';

  @override
  String get showTheAudioEnginePickerCard =>
      'Show the audio engine picker card on the home screen';

  @override
  String get showTheAudioVisualizerOffSaves =>
      'Show the audio visualizer (off saves battery)';

  @override
  String get showTheBrowseChipsForLibrary =>
      'Show the browse chips for library sections on the home screen';

  @override
  String get showTheFloatingMiniPlayerPill =>
      'Show the floating mini-player pill on screens';

  @override
  String get showTheGridOfShortcutCards =>
      'Show the grid of shortcut cards on the home screen';

  @override
  String get showTheMiniPlayerAsIts =>
      'Show the mini player as its own bar above the buttons';

  @override
  String get showTheNumberOverBlurredArt => 'Show the number over blurred art.';

  @override
  String showTheTabInTheBottom(Object arg1) {
    return 'Show the $arg1 tab in the bottom bar';
  }

  @override
  String get showTheTrackNumber => 'Show the track number.';

  @override
  String get showTheUsbVolumeBarOn =>
      'Show the USB volume bar on the home screen';

  @override
  String get showTheUsbVolumeBarOn2 =>
      'Show the USB volume bar on the UAC2 settings screen';

  @override
  String get showTitle => 'Show title';

  @override
  String get showTitle2 => 'Show Title';

  @override
  String get showVerboseAudioDiagnosticsAndEngine =>
      'Show verbose audio diagnostics and engine/session trace logs.';

  @override
  String get showVisualizer => 'Show visualizer';

  @override
  String get showYourRecentListeningHistoryOn =>
      'Show your recent listening history on the home screen';

  @override
  String showingAllAlbums(Object totalCount) {
    return 'Showing all $totalCount albums';
  }

  @override
  String showingOfAlbums(Object visibleCount, Object totalCount) {
    return 'Showing $visibleCount of $totalCount albums';
  }

  @override
  String get showingYourLastLoadedReplay => 'Showing your last loaded Replay.';

  @override
  String get shownWhenThereIsRoomBeside =>
      'Shown when there is room beside the controls';

  @override
  String get shuffle => 'Shuffle';

  @override
  String shuffle2(Object arg1) {
    return 'Shuffle: $arg1';
  }

  @override
  String get shuffleFavorites => 'Shuffle Favorites';

  @override
  String get shuffleMode => 'Shuffle Mode';

  @override
  String get shuffleSongsAndJumpBetweenCategories =>
      'Shuffle songs and jump between categories';

  @override
  String get shuffleSongsInCurrentList => 'Shuffle songs in current list';

  @override
  String get signal => 'Signal';

  @override
  String get signalAccurateUnverified => 'AccurateRip not verified';

  @override
  String get signalAccurateVerified => 'AccurateRip verified in log';

  @override
  String get signalAltSetting => 'Alt setting';

  @override
  String get signalBufferCapacity => 'Buffer capacity';

  @override
  String get signalBufferFill => 'Buffer fill';

  @override
  String get signalBufferOccupancy => 'Buffer occupancy at open';

  @override
  String get signalBufferTarget => 'Buffer target';

  @override
  String get signalCopyCrc => 'Copy CRC';

  @override
  String get signalCrcCannotCompare => 'Cannot compare';

  @override
  String get signalCrcComparison => 'CRC comparison';

  @override
  String get signalCrcMatch => 'Match';

  @override
  String get signalCrcMismatch => 'Mismatch';

  @override
  String get signalDriftFromTarget => 'Drift from target';

  @override
  String get signalDsdBitRate => 'DSD bit rate';

  @override
  String get signalFileFormat => 'File format';

  @override
  String get signalFramesPerPacket => 'Frames / packet';

  @override
  String get signalMaxPacket => 'Max packet';

  @override
  String get signalNoRipDescription =>
      'No ripping or verification information was found for this track.';

  @override
  String get signalNotReported => 'Not reported';

  @override
  String get signalNotVerified => 'Not verified';

  @override
  String get signalOrangeSurfaceFromTheReplay =>
      'Signal orange surface from the Replay cover';

  @override
  String get signalRecordingUnavailable => 'Rip history unavailable';

  @override
  String get signalRipDescription =>
      'Information from the rip log, not a stage of the current playback path.';

  @override
  String get signalRipProvenance => 'Rip provenance';

  @override
  String get signalRipper => 'Ripper';

  @override
  String get signalServiceInterval => 'Service interval';

  @override
  String get signalSnapshot => 'Snapshot';

  @override
  String get signalSnapshotAtOpen => 'Snapshot at open';

  @override
  String get signalSourceDescription =>
      'Properties of the source file, not the output sent to the device.';

  @override
  String get signalSourceDetails => 'Source format details';

  @override
  String get signalSubslot => 'Subslot';

  @override
  String get signalSyncType => 'Sync type';

  @override
  String get signalTarget => 'target';

  @override
  String get signalTestCrc => 'Test CRC';

  @override
  String get signalTransportFormat => 'Transport';

  @override
  String get signalUnderruns => 'Underruns';

  @override
  String get signalUsageType => 'Usage type';

  @override
  String get signalUsbDescription =>
      'Transport values available when this sheet opened. This is not a live packet trace.';

  @override
  String get signalUsbMissingDescription =>
      'URB details are only reported for the direct USB path. No transfer activity is inferred.';

  @override
  String get signalUsbTransport => 'USB transport';

  @override
  String get signalUsbUnavailable => 'USB transport details unavailable';

  @override
  String get signalVerificationMissing => 'Verification not reported';

  @override
  String get signalVerifiedInLog => 'Verified in log';

  @override
  String get silkySmoothBZierCurvesFluid =>
      'Silky smooth Bézier curves — fluid and organic';

  @override
  String get similarArtists => 'Similar Artists';

  @override
  String get simple => 'Simple';

  @override
  String get simpleMode => 'Simple mode';

  @override
  String get simplifiedChinese => 'Simplified Chinese';

  @override
  String get single => 'Single';

  @override
  String get size => 'Size';

  @override
  String get sizing => 'Sizing';

  @override
  String get skip => 'Skip';

  @override
  String get skipUnsupportedFilesAndHiddenNomedia =>
      'Skip unsupported files and hidden .nomedia directories';

  @override
  String skippedUnmatchedEntr(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unmatched entries',
      one: '$count unmatched entry',
    );
    return ' Skipped $_temp0.';
  }

  @override
  String get sleepTimer => 'Sleep timer';

  @override
  String get sleepTimer2 => 'Sleep Timer';

  @override
  String get sleeves => 'Sleeves';

  @override
  String get slope => 'Slope';

  @override
  String get smbInvalidServerUrl =>
      'Use smb://server/share or smb://server/share/folder. Enter credentials in the username and password fields, not in the URL.';

  @override
  String get smbSigningRequired =>
      'The server requires SMB signing. Use an account permitted by the server\'s security policy; guest access may not be allowed.';

  @override
  String get smbCacheWriteFailed =>
      'Could not save the SMB download. Check free storage on the phone, then retry.';

  @override
  String get smbDownloadIncomplete =>
      'The SMB download did not finish. Check the connection and retry; no partial file will be played.';

  @override
  String get smbPathNotFound =>
      'The SMB folder or file was not found. Check the folder in the server URL or sync the library again.';

  @override
  String get smbDecodeFailed =>
      'The SMB file was downloaded, but playback could not start. Try the same file locally in Flick and check the selected audio output.';

  @override
  String get smbOperationFailed =>
      'The SMB operation failed. Run Test Connection and check the SMB stage/code in the log before retrying.';

  @override
  String get smbAccessDenied =>
      'Access denied. Check that the account can read this share.';

  @override
  String get smbAuthFailed =>
      'The server rejected the username or password. Check the account — Samba may map unknown users to guest.';

  @override
  String get smbConnectionRefused =>
      'Connection refused. Check that file sharing is enabled and port 445 is reachable.';

  @override
  String get smbCouldNotReach =>
      'Could not reach the server. Check the IP address, then that the phone is on the same network.';

  @override
  String get smbHostNotResolved =>
      'Could not resolve the server name. Try the IP address instead — Android cannot resolve NetBIOS/.local names.';

  @override
  String get smbMissingServerAddress =>
      'Missing server address — use smb://host/share (e.g. smb://nas/music).';

  @override
  String get smbMissingShareName =>
      'Missing share name — use smb://host/share (e.g. smb://nas/music).';

  @override
  String get smbServerUnresponsive =>
      'The server stopped answering. Check the server, then retry.';

  @override
  String get smbShareNotFound =>
      'The server answered but the share was not found. Check the share name in the URL.';

  @override
  String get smbSharesCanBeAddedNow =>
      'SMB2/3 shares connect through the built-in client. Enter the share URL (smb://host/share) and sign in if the server asks for it.';

  @override
  String get smbTimedOut =>
      'Timed out. Use the server IP (not a NetBIOS/.local name), check port 445, and that the phone is on the same network.';

  @override
  String get smooth => 'Smooth';

  @override
  String get smoothsPeaksAndRaisesBodyBefore =>
      'Smooths peaks and raises body before the limiter catches transients.';

  @override
  String get snappy => 'Snappy';

  @override
  String get softDetailBalanced => 'Soft detail, balanced';

  @override
  String get softHighlightBehindTheSelectedSong =>
      'Soft highlight behind the selected song';

  @override
  String get softwareAppControlled => 'Software (App-controlled)';

  @override
  String get solid => 'Solid';

  @override
  String get soloDeveloper => 'Solo Developer';

  @override
  String get someOnlineFeaturesMayNotWork =>
      '  ·  Some online features may not work';

  @override
  String get someWordsAreStillUntimedFinish =>
      'Some words are still untimed. Finish capturing in Word Sync mode.';

  @override
  String get somethingWentWrong => 'Something went wrong';

  @override
  String song2(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '$count song',
    );
    return '$_temp0';
  }

  @override
  String song3(int count, Object server) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '$count song',
    );
    return '$_temp0 · $server';
  }

  @override
  String get songActions => 'Song actions';

  @override
  String get songArtist => 'Song Artist';

  @override
  String get songCount => 'Song Count';

  @override
  String get songGestures => 'Song Gestures';

  @override
  String get songHasNoFilePath => 'Song has no file path.';

  @override
  String get songMetadata => 'Song Metadata';

  @override
  String get songTitle => 'Song Title';

  @override
  String songUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'songs',
      one: 'song',
    );
    return '$_temp0';
  }

  @override
  String get songViewList => 'Song View: List';

  @override
  String get songViewOrbital => 'Song View: Orbital';

  @override
  String songs(Object arg1, Object arg2) {
    return '$arg1 • $arg2 songs';
  }

  @override
  String songs12(Object arg1) {
    return '$arg1 songs';
  }

  @override
  String songs13(Object count) {
    return '$count songs';
  }

  @override
  String get songs14 => 'Songs';

  @override
  String songs15(Object arg1) {
    return '$arg1 songs';
  }

  @override
  String songs2(Object songCount) {
    return '$songCount songs';
  }

  @override
  String songs3(Object arg1) {
    return '$arg1 songs';
  }

  @override
  String songs4(Object _totalSongs) {
    return '$_totalSongs songs';
  }

  @override
  String songs5(Object arg1) {
    return '$arg1 songs';
  }

  @override
  String songs9(Object arg1) {
    return '$arg1 songs';
  }

  @override
  String songsAlbums(Object arg1, Object uniqueAlbums) {
    return '$arg1 songs • $uniqueAlbums albums';
  }

  @override
  String songsAlbums2(Object arg1, Object albumCount) {
    return '$arg1 songs · $albumCount albums';
  }

  @override
  String get songsBeforeTheTappedTrackQueue =>
      'Songs before the tapped track queue at the end';

  @override
  String get songsCategories => 'Songs & Categories';

  @override
  String songsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '$count song',
    );
    return '$_temp0';
  }

  @override
  String songsFound(Object arg1) {
    return '$arg1 songs found';
  }

  @override
  String songsIn(int songs, int folders) {
    String _temp0 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs songs',
      one: '$songs song',
    );
    String _temp1 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders folders',
      one: '$folders folder',
    );
    return '$_temp0 in $_temp1';
  }

  @override
  String songsInRotation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs in your rotation',
      one: '$count song in your rotation',
    );
    return '$_temp0';
  }

  @override
  String songsU2022Albums(Object arg1, Object uniqueAlbums) {
    return '$arg1 songs • $uniqueAlbums albums';
  }

  @override
  String get songsYouPlayWillAppearHere => 'Songs you play will appear here';

  @override
  String get songsYouScanIntoYourLibrary =>
      'Songs you scan into your library will show up here';

  @override
  String get sortBy => 'SORT BY';

  @override
  String get startupTab => 'Startup tab';

  @override
  String get startupTabAutomaticDescription =>
      'Use the default tab when Flick starts';

  @override
  String get sortFilter => 'Sort & Filter';

  @override
  String get sortSongs => 'Sort songs';

  @override
  String get source => 'Source';

  @override
  String get sourceRate => 'Source rate';

  @override
  String get spaceBetweenTheTwoBars => 'Space between the two bars';

  @override
  String get spaceOdyssey => 'Space Odyssey';

  @override
  String get spanishDraftDescription =>
      'Latin American Spanish. Draft translation pending native-speaker review.';

  @override
  String get spatialTime => 'Spatial & Time';

  @override
  String get speedUp => 'Speed up';

  @override
  String get springPhysicsEnergeticAndReactive =>
      'Spring physics — energetic and reactive';

  @override
  String get squareRoot => 'Square Root';

  @override
  String get stampNext => 'Stamp & Next';

  @override
  String get stampNow => 'Stamp Now';

  @override
  String get stampThisLineFirstToEdit =>
      'Stamp this line first to edit its word timeline.';

  @override
  String get standard => 'Standard';

  @override
  String get standard60hz => 'Standard (60Hz)';

  @override
  String get standardBluetoothRoutingViaAndroid =>
      'Standard Bluetooth routing via Android';

  @override
  String get standardEngine => 'Standard (just_audio)';

  @override
  String get starlightSerenade => 'Starlight Serenade';

  @override
  String get start => 'Start';

  @override
  String get startAtNow => 'Start at Now';

  @override
  String get startBuildingYourHome => 'Start Building Your Home';

  @override
  String get startPlayingToPopulateThisSpace =>
      'Start playing to populate this space';

  @override
  String get startStreaming => 'Start Streaming';

  @override
  String get startedPresetDownload => 'Started preset download.';

  @override
  String get state => 'State';

  @override
  String get status => 'Status';

  @override
  String get stepByStepWalkthroughOfThe =>
      'Step-by-step walkthrough of the app';

  @override
  String get stereo => 'Stereo';

  @override
  String get stop => 'Stop';

  @override
  String get stopAtTheEndOfThe => 'Stop at the end of the current list';

  @override
  String get stopCasting => 'Stop Casting';

  @override
  String get stopStreaming => 'Stop Streaming';

  @override
  String get stopUsbOnQuit => 'Stop USB on Quit';

  @override
  String get stopWhenTheQueueEnds => 'Stop when the queue ends';

  @override
  String stoppingIn(Object arg1) {
    return 'Stopping in $arg1';
  }

  @override
  String get storage => 'Storage';

  @override
  String get storageAccessIsRequiredToScan =>
      'Storage access is required to scan and read music files, extract metadata, import/export EQ presets, and save recap images. All processing happens on-device.';

  @override
  String get storagePermissionRequiredForRecap =>
      'Storage permission is required to save recap images on this Android version.';

  @override
  String get storagePermissions => 'Storage Permissions';

  @override
  String get storeOn => 'Store on';

  @override
  String get storedAsASaltedHashNever =>
      'The salted hash is encrypted on this device';

  @override
  String get storedEncodedPlaybackUnavailableInThis =>
      'Encrypted on this device; used for NTLM sign-in';

  @override
  String get stormChasers => 'Storm Chasers';

  @override
  String get strategy => 'Strategy';

  @override
  String get stream => 'Stream';

  @override
  String get streamConfigurationNotAvailable =>
      'Stream configuration not available';

  @override
  String get streamStable => 'Stream stable';

  @override
  String get streaming => 'Streaming';

  @override
  String get streamingFromQueue => 'Streaming from queue';

  @override
  String get stretchNonSquareArt => 'Stretch Non-Square Art';

  @override
  String get strong => 'Strong';

  @override
  String get studioGradeOutputForExternalDacs =>
      'Direct output for external DACs and headphone amps. Bypasses Android audio processing when the connected device supports it.';

  @override
  String get sub => 'Sub';

  @override
  String subfolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count subfolders',
      one: '$count subfolder',
    );
    return '$_temp0';
  }

  @override
  String get subsonic => 'Subsonic';

  @override
  String get subsonicServersSyncAndStreaming =>
      'Subsonic servers, sync, and streaming';

  @override
  String get subtle => 'Subtle';

  @override
  String get support => 'Support';

  @override
  String get supportDevelopmentOnBuyMeACoffee =>
      'Support development on Buy Me a Coffee';

  @override
  String get supportDevelopmentOnKoFi => 'Support development on Ko-fi';

  @override
  String get supportFlick => 'Support Flick';

  @override
  String get supportFlickOnKoFi => 'Support Flick on Ko-fi';

  @override
  String get surfaceShading => 'Surface shading';

  @override
  String get sweepAHighlightThroughWordsAs =>
      'Sweep a highlight through words as they are sung';

  @override
  String get swipe => 'Swipe';

  @override
  String get swipeActions => 'Swipe Actions';

  @override
  String get swipeHorizontallyToFineTuneEach =>
      'Swipe horizontally to fine-tune each center band.';

  @override
  String get swipeLeftRightToSkipTracks => 'Swipe left/right to skip tracks';

  @override
  String get swipeLeftToUnfavoriteASong => 'Swipe left to unfavorite a song';

  @override
  String get swipeSongsLeftToQueueOr =>
      'Swipe songs left to queue or right to favorite';

  @override
  String get swipeToShowOrHideThe => 'Swipe to show or hide the visualizer';

  @override
  String get switchSongs => 'Switch Songs';

  @override
  String get switchToTheExclusiveUsbPath =>
      'Switch to the exclusive USB path automatically when a DAC is attached. Declined DACs are remembered.';

  @override
  String get switchedBackToTheAutomaticLyrics =>
      'Switched back to the automatic lyrics source.';

  @override
  String get syllablesTapALetterToSplit =>
      'Syllables — tap a letter to split or merge:';

  @override
  String get symmetricalBarsMirroredFromTheCenter =>
      'Symmetrical bars mirrored from the center';

  @override
  String get sync => 'Sync';

  @override
  String syncFailed(Object e) {
    return 'Sync failed: $e';
  }

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncServerPlaylists => 'Sync Server Playlists';

  @override
  String get synced => 'Synced';

  @override
  String synced2(Object arg1) {
    return 'Synced $arg1';
  }

  @override
  String get syncedLrc => 'Synced LRC';

  @override
  String syncedPlaylistFromServers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count playlists',
      one: '$count playlist',
    );
    return 'Synced $_temp0 from servers';
  }

  @override
  String get syncing => 'Syncing…';

  @override
  String get synthwaveCity => 'Synthwave City';

  @override
  String get system => 'System';

  @override
  String get systemAndroidMixer => 'System (Android mixer)';

  @override
  String get tagsWereWrittenButCouldNot =>
      'Tags were written but could not be confirmed by re-reading the file. A library rescan will reconcile any difference.';

  @override
  String tap(Object label) {
    return 'Tap: \"$label\"';
  }

  @override
  String get tapABandToExpandDrag =>
      'Tap a band to expand. Drag a knob to adjust. Tap a value to type directly.';

  @override
  String get tapAllOrEnableAChip => 'Tap All or enable a chip to see results';

  @override
  String get tapChipsToFilterCategories => 'Tap chips to filter categories';

  @override
  String get tapEditTextTopRight =>
      '1. Tap \"Edit Text\" (top right) and paste the lyrics — one line per row.\n2. Play the song.\n3. Pick the current line in the Lines list.\n4. Tap \"Stamp & Next\" when you hear that line.\n5. Save when done.';

  @override
  String get tapTheHeartIconOnAny =>
      'Tap the heart icon on any song\nto add it to your favorites';

  @override
  String get tapToInspect12602280Png => 'Tap to inspect · 1260 × 2280 PNG';

  @override
  String get tapToPreview => 'Tap to preview';

  @override
  String targetMs(Object arg1) {
    return 'target $arg1 ms';
  }

  @override
  String get tempo => 'Tempo';

  @override
  String tempoX(Object arg1) {
    return 'Tempo ${arg1}x';
  }

  @override
  String test(Object arg1) {
    return 'Test: $arg1';
  }

  @override
  String get testConnection => 'Test Connection';

  @override
  String get textGestures => 'Text & Gestures';

  @override
  String get textPlacement => 'Text placement';

  @override
  String get textPlacement2 => 'Text Placement';

  @override
  String get textSize => 'Text size';

  @override
  String get textSize2 => 'Text Size';

  @override
  String get theAppDoesNotKnowinglyCollect =>
      'The app does not knowingly collect any information from anyone, regardless of age.';

  @override
  String get theAppQueriesPublicApisMusicbrainz =>
      'The app queries public APIs (MusicBrainz/Cover Art Archive, iTunes/Apple Music, Deezer, LRCLib, lyrics.ovh, and Better Lyrics) to find album art, metadata, and lyrics. Searches use local music metadata, and downloaded content is cached locally.';

  @override
  String get theAudioEngineDeterminesHowYour =>
      'The audio engine determines how your music is played back. Each option balances features, compatibility, and reliability differently.';

  @override
  String get theIsochronousUsbEngineWillBe =>
      'Flick\'s Bit-Perfect Engine will be stopped when the app quits.';

  @override
  String get theIsochronousUsbEngineWillStay =>
      'Flick\'s Bit-Perfect Engine will stay alive when the app quits.';

  @override
  String get theNamesShowingUpAgainAnd =>
      'The names showing up again and again in your recent queue.';

  @override
  String get thePosterIsNotReadyYet =>
      'The poster is not ready yet. Try saving again.';

  @override
  String get theTracksDominatingYourWeeklyAnd =>
      'The tracks dominating your weekly and monthly recap.';

  @override
  String get thisAppIsBuiltByA =>
      'This app is built by a solo developer with zero budget. If you love high-fidelity audio, consider supporting its development on Ko-fi.';

  @override
  String get thisClearsYourCurrentDayStreak =>
      'This clears your current day streak and any unlocked streak milestones. This cannot be undone.';

  @override
  String get thisDevice => 'This device';

  @override
  String get thisFolderAppearsToBeEmpty => 'This folder appears to be empty';

  @override
  String get thisMonth => 'This Month';

  @override
  String get thisMonthSRecap => 'This Month\'s Recap';

  @override
  String thisRemovesAllEntriesFromMemory(Object arg1) {
    return 'This removes all $arg1 entries from memory.';
  }

  @override
  String get thisSlowsPlaybackTo432440 =>
      'This slows playback to 432/440 (~1.8% lower pitch and tempo) and disables bit-perfect passthrough. Music will sound slightly lower in tone. Only enable this if you intentionally want A=432 tuning.';

  @override
  String get thisSongHasNoFilePath =>
      'This song has no file path and cannot be edited.';

  @override
  String get thisSongIsMissingAlbumMetadata =>
      'This song is missing album metadata, so online matching is limited.';

  @override
  String get thisSongOnly => 'This song only';

  @override
  String get thisWeek => 'This Week';

  @override
  String get thisWeekSRecap => 'This Week\'s Recap';

  @override
  String get thisYearSRecap => 'This Year\'s Recap';

  @override
  String get threshold => 'Threshold';

  @override
  String get thunderRoad => 'Thunder Road';

  @override
  String get time => 'Time';

  @override
  String get timeShift => 'Time Shift';

  @override
  String get timestamp => 'Timestamp';

  @override
  String get tintedFromTodaySTopCover => 'Tinted from today\'s top cover';

  @override
  String get tips => 'Tips';

  @override
  String get title => 'Title';

  @override
  String get toRemove => 'To remove';

  @override
  String get today => 'Today';

  @override
  String get todaySRecap => 'Today\'s Recap';

  @override
  String get toneControls => 'Tone Controls';

  @override
  String get tools => 'Tools';

  @override
  String get top => 'Top';

  @override
  String get topAlbum => 'Top album';

  @override
  String get topArtist => 'Top artist';

  @override
  String get topArtists => 'Top artists';

  @override
  String get topSongs => 'Top Songs';

  @override
  String get topSongs2 => 'Top songs';

  @override
  String get total => 'Total';

  @override
  String get track => 'Track';

  @override
  String track2(Object arg1) {
    return 'Track $arg1';
  }

  @override
  String get track3 => 'Track #';

  @override
  String get trackBitDepth => 'Track Bit Depth';

  @override
  String get trackChannels => 'Track Channels';

  @override
  String get trackConsecutiveListeningDaysAndShow =>
      'Track consecutive listening days and show the popup';

  @override
  String get trackCount => 'Track Count';

  @override
  String get trackDsdRate => 'Track DSD Rate';

  @override
  String get trackNumber => 'Track Number';

  @override
  String get trackSampleRate => 'Track Sample Rate';

  @override
  String get trackThumbnails => 'Track Thumbnails';

  @override
  String get trackTime => 'Track time';

  @override
  String get trackTimeSumsTheFullDuration =>
      'Track time sums the full duration of logged plays.';

  @override
  String tracks(Object _totalTracks) {
    return '$_totalTracks tracks';
  }

  @override
  String tracks2(Object arg1) {
    return '$arg1 tracks';
  }

  @override
  String tracks3(Object arg1) {
    return '$arg1 tracks';
  }

  @override
  String tracks4(Object arg1) {
    return '$arg1 tracks';
  }

  @override
  String tracks5(Object arg1, Object arg2) {
    return '$arg1 · $arg2 tracks';
  }

  @override
  String tracks6(Object arg1) {
    return '$arg1 tracks';
  }

  @override
  String tracks7(Object trackCount, Object arg1) {
    return '$trackCount tracks • $arg1';
  }

  @override
  String tracks8(Object arg1) {
    return '$arg1 tracks';
  }

  @override
  String tracksLikedSongsPlaylists(
    Object songCount,
    Object favoriteCount,
    Object playlistCount,
  ) {
    return '$songCount tracks, $favoriteCount liked songs, $playlistCount playlists';
  }

  @override
  String tracksReadyToRevisit(Object favoritesCount) {
    return '$favoritesCount tracks ready to revisit';
  }

  @override
  String get tracksThatFitTheQuieterSide =>
      'Tracks that fit the quieter side of your listening habits.';

  @override
  String get transparent => 'Transparent';

  @override
  String get treble => 'Treble';

  @override
  String get trueRandomMayRepeatBeforeList =>
      'True random (may repeat before list ends)';

  @override
  String get truncate => 'Truncate';

  @override
  String get tryAdjustingYourSearchQuery => 'Try adjusting your search query';

  @override
  String get tryAgain => 'Try again';

  @override
  String get tryAnotherKeywordOrEnableMore =>
      'Try another keyword or enable more categories';

  @override
  String get tryOriginalSearch => 'Try original search';

  @override
  String get tryPickingALocalImageIf =>
      'Try picking a local image if the release metadata is uncommon.';

  @override
  String get turnOff432HzTuningTo => 'Turn off 432 Hz tuning to use crossfade';

  @override
  String get turnOff432HzTuningTo2 => 'Turn off 432 Hz tuning to use crossfeed';

  @override
  String get u162ByteSubslotsLlRr => 'U16 — 2-byte subslots, LL|RR';

  @override
  String u2022(Object arg1, Object valueLabel) {
    return '$arg1  •  $valueLabel';
  }

  @override
  String u20223(Object arg1, Object gainLabel) {
    return '$arg1  •  $gainLabel';
  }

  @override
  String u2022Bit(Object arg1) {
    return ' • $arg1-bit';
  }

  @override
  String get u324ByteSubslotsLlllRrrr =>
      'U32 — 4-byte subslots, LLLL|RRRR (legacy)';

  @override
  String get u8ByteInterleavedLrlr => 'U8 — byte-interleaved LRLR';

  @override
  String get u8ByteInterleavedRecommendedDefault =>
      'U8 — byte-interleaved, recommended default';

  @override
  String get uac2AndEqualizer => 'UAC2 and equalizer';

  @override
  String get uac2IsNotAvailableOnThis =>
      'UAC2 is not available on this platform';

  @override
  String get uac2NotAvailableOnThisPlatform =>
      'UAC2 not available on this platform';

  @override
  String get uac2Preferences => 'UAC2 Preferences';

  @override
  String get uac2PreferencesResetSuccessfully =>
      'UAC2 preferences reset successfully';

  @override
  String get uiCustomization => 'UI Customization';

  @override
  String get ultra => 'Ultra';

  @override
  String get unableToCheckForUpdatesRight =>
      'Unable to check for updates right now.';

  @override
  String get unableToLoadPatchNotesRight =>
      'Unable to load patch notes right now.';

  @override
  String get unableToOpenAllFilesAccess =>
      'Unable to open All Files Access settings';

  @override
  String get unableToOpenBatteryOptimizationSettings =>
      'Unable to open battery optimization settings';

  @override
  String unavailable(Object featureName) {
    return '$featureName Unavailable';
  }

  @override
  String get unavailable2 => 'Unavailable';

  @override
  String underruns(Object arg1) {
    return '$arg1 underruns';
  }

  @override
  String get undo => 'Undo';

  @override
  String get unfavorite => 'Unfavorite';

  @override
  String get unfavoriteSelected => 'Unfavorite selected';

  @override
  String get uniqueArtists => 'Unique Artists';

  @override
  String get universalCompatibility => 'Universal compatibility';

  @override
  String get unknown => 'Unknown';

  @override
  String get unknownAlbum => 'Unknown Album';

  @override
  String get unknownArtist => 'Unknown Artist';

  @override
  String get unknownBitrate => 'Unknown bitrate';

  @override
  String get unknownFolder => 'Unknown Folder';

  @override
  String get unknownLastFmError => 'Unknown Last.fm error';

  @override
  String get unknownTitle => 'Unknown Title';

  @override
  String get unknownTrack => 'Unknown Track';

  @override
  String unlocked(Object unlocked, Object arg1) {
    return '$unlocked / $arg1 unlocked';
  }

  @override
  String unlocked3(Object _milestonesUnlocked, Object arg1) {
    return '$_milestonesUnlocked / $arg1 unlocked';
  }

  @override
  String get unmute => 'Unmute';

  @override
  String get unreported => 'Unreported';

  @override
  String get unsavedChanges => 'Unsaved Changes';

  @override
  String get upNext => 'Up next';

  @override
  String upcomingSong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count upcoming songs',
      one: '$count upcoming song',
    );
    return '$_temp0';
  }

  @override
  String get update => 'Update';

  @override
  String get updateAvailable => 'Update Available';

  @override
  String get updateAvailableOnThePlayStore =>
      'Update available on the Play Store.';

  @override
  String get updateNoticeHidden => 'Update notice hidden.';

  @override
  String get aNewerFlickBuildOnGithub =>
      'A newer Flick build is available on GitHub.';

  @override
  String get betaUpdateAvailable => 'Beta Update Available';

  @override
  String get betaUpdateSubtitle =>
      'A pre-release build is available for testing.';

  @override
  String get downloadBetaUpdate => 'Download Beta';

  @override
  String get getBetaUpdate => 'Get the beta build from GitHub.';

  @override
  String get updateAvailableOnGithub => 'Update available on GitHub.';

  @override
  String get updateChannel => 'Update Channel';

  @override
  String get updateChannelStable => 'Stable releases';

  @override
  String get updateChannelStableSubtitle =>
      'Only offer fully released Flick builds.';

  @override
  String get updateChannelBeta => 'Pre-releases';

  @override
  String get updateChannelBetaSubtitle => 'Only offer beta builds for testing.';

  @override
  String get updateChannelBoth => 'Stable and pre-releases';

  @override
  String get updateChannelBothSubtitle =>
      'Show update notices for both channels.';

  @override
  String updated(Object arg1) {
    return 'Updated $arg1';
  }

  @override
  String updatedAlbumArtFor(Object arg1) {
    return 'Updated album art for \"$arg1\".';
  }

  @override
  String updatedAlbumArtFor2(Object arg1) {
    return 'Updated album art for \"$arg1\".';
  }

  @override
  String get updates => 'Updates';

  @override
  String get updatesAboutAndSupport => 'Updates, about, and support';

  @override
  String get upload => 'Upload';

  @override
  String uploadFailed(Object arg1) {
    return 'Upload failed ($arg1).';
  }

  @override
  String uploadFailed2(Object e) {
    return 'Upload failed: $e';
  }

  @override
  String get uploadLogsAsALink => 'Upload logs as a link?';

  @override
  String get upnpDlna => 'UPnP / DLNA';

  @override
  String get urbPacket => 'URB Packet';

  @override
  String get urbTransfer => 'URB Transfer';

  @override
  String get urbanEchoes => 'Urban Echoes';

  @override
  String get usbAudioClass20Devices =>
      'USB Audio Class 2.0 devices (external DACs/AMPs) are accessed locally for bit-perfect audio playback. No USB device information is transmitted externally.';

  @override
  String get usbAudioDevice => 'USB Audio Device';

  @override
  String get usbAudioDevices => 'USB Audio Devices';

  @override
  String get usbAudioError => 'USB Audio Error';

  @override
  String get usbAudioUac2 => 'USB Audio (UAC2)';

  @override
  String get usbBufferDelay => 'USB buffer delay';

  @override
  String usbBufferDelayEstimate(int ms) {
    return '≈ $ms ms';
  }

  @override
  String get usbBufferDelayNote =>
      'Estimated audio queued in Flick\'s USB buffer. Excludes Android processing, USB transfer and DAC latency.';

  @override
  String get usbDacAutoBitPerfectOffers =>
      'USB DAC auto bit-perfect offers reset.';

  @override
  String get usbDacsHeadphonesAndReferenceGear =>
      'USB DACs, headphones, and reference gear to test and improve playback quality.';

  @override
  String get usbDeviceAccess => 'USB Device Access';

  @override
  String get usbNotConnected => 'USB not connected';

  @override
  String get usbRouteVolume => 'USB Route Volume';

  @override
  String get usbStorageNotConnected => 'USB storage not connected';

  @override
  String get usbVolume => 'USB Volume';

  @override
  String get usbVolumeInSettings => 'USB Volume in Settings';

  @override
  String get usbVolumeOnHome => 'USB Volume on Home';

  @override
  String get useAFixed48khz16bitOutput =>
      'Use a fixed 48kHz/16bit output for better compatibility';

  @override
  String get useAaudioDirectlyLowestLatencyOn =>
      'Use AAudio directly. Lowest latency on Android 8.1 and newer.';

  @override
  String get useAlbumArtAsBackground => 'Use album art as background';

  @override
  String get useAutoSource => 'Use Auto Source';

  @override
  String get useCurrentTime => 'Use Current Time';

  @override
  String get useExistingFile => 'Use Existing File';

  @override
  String get useExistingFileInTheLyrics =>
      '- \"Use Existing File\" in the lyrics panel links an `.lrc`, `.txt`, or `.xml` file.\n- If some lines are not stamped, Flick fills their times automatically.\n- Save writes beside the song when possible, otherwise Flick stores a linked copy.';

  @override
  String get useFilesystemLevelScanningInsteadOf =>
      'Use filesystem-level scanning instead of MediaStore for full tag accuracy';

  @override
  String get useMmSsCcEG => 'Use mm:ss.cc, e.g. 01:23.45';

  @override
  String get useTheCurrentAudioFileS =>
      'Use the current audio file\'s name when saving lyrics internally';

  @override
  String get useTheDefaultMonochromeTheme =>
      'Use the default monochrome theme.';

  @override
  String get useTheHighestFixedOutputRate =>
      'Use the highest fixed output rate and bit depth available';

  @override
  String get useTheLegacyOpenslEsBackend =>
      'Use the legacy OpenSL ES backend. Troubleshooting fallback for older or problematic devices.';

  @override
  String get useTheListSongsBrowser => 'Use the list songs browser';

  @override
  String get useTheOrbitalSongsBrowser => 'Use the orbital songs browser';

  @override
  String get useTheVerifiedDirectUsbPath =>
      'Bypass supported software processing and request the direct USB path, preserving the original digital signal for an external DAC.';

  @override
  String get userToken => 'User Token';

  @override
  String get username => 'Username';

  @override
  String using(Object arg1) {
    return 'Using $arg1';
  }

  @override
  String using2(Object arg1) {
    return 'Using $arg1';
  }

  @override
  String get variableBitrateLowLatency => 'Variable bitrate, low latency';

  @override
  String get variousArtists2 => 'Various Artists';

  @override
  String get velvetNoir => 'Velvet Noir';

  @override
  String get vendorId => 'Vendor ID';

  @override
  String get verboseDartRustAndCrashLogs =>
      'Verbose Dart, Rust, and crash logs';

  @override
  String get verified => 'Check result';

  @override
  String version(Object kAppVersion) {
    return 'Version $kAppVersion';
  }

  @override
  String version2(Object arg1) {
    return 'Version $arg1';
  }

  @override
  String get verticalBarsClassicSpectrumAnalyzer =>
      'Vertical bars — classic spectrum analyzer';

  @override
  String get verticalBarsThatAnimateAcrossThe =>
      'Vertical bars that animate across the screen.';

  @override
  String get verticalPosition => 'Vertical Position';

  @override
  String get vibrant => 'Vibrant';

  @override
  String get viewAsGrid => 'View as grid';

  @override
  String get viewAsList => 'View as list';

  @override
  String get viewMetadata => 'View Metadata';

  @override
  String get viewOnboarding => 'View Onboarding';

  @override
  String get viewQueue => 'View queue';

  @override
  String get visualizer => 'Visualizer';

  @override
  String get visualizerAlbumColorsDescription =>
      'Follow the album cover colors; monochrome when unavailable';

  @override
  String get visualizerAnimationsOffApp =>
      'Animations are off in Flick. Turn them on in Settings → Interface → Animations to animate the visualizer.';

  @override
  String get visualizerAnimationsOffSystem =>
      '“Remove animations” is on in Android accessibility settings. The visualizer stays still until animations are turned back on.';

  @override
  String get visualizerAnimationsOffTitle => 'Visualizer is paused';

  @override
  String get visualizerUnavailableBitPerfectTitle =>
      'Visualizer unavailable in bit-perfect mode';

  @override
  String get visualizerUnavailableBitPerfectBody =>
      'Bit-perfect mode bypasses processing on the direct USB path, so there is no processed stream to analyze. Switch to Flick\'s High Quality Engine to use the live visualizer.';

  @override
  String get visualizerSwitchToHighQuality =>
      'Switch to Flick\'s High Quality Engine';

  @override
  String get visualizerKeepBitPerfect => 'Keep bit-perfect';

  @override
  String get visualizerSourceLiveFft => 'Source: Live FFT (Rust)';

  @override
  String get visualizerSourceRustBody =>
      'Computed from Flick\'s High Quality Engine PCM stream. No microphone permission is needed.';

  @override
  String get visualizerSourceLiveAndroid => 'Source: Live (Android)';

  @override
  String get visualizerSourceUnavailable => 'Source: Unavailable';

  @override
  String get visualizerSourceDsdUnavailable => 'Source: Unavailable for DSD';

  @override
  String get visualizerStandardMicTitle => 'Microphone permission needed';

  @override
  String get visualizerStandardMicBody =>
      'Android\'s visualizer reads the output mix from Standard (just_audio). Flick does not record or store audio. Flick\'s High Quality Engine uses Flick\'s own FFT and does not need this permission.';

  @override
  String get visualizerUnavailableDsdTitle => 'Visualizer unavailable for DSD';

  @override
  String get visualizerUnavailableDsdBody =>
      'Native and DoP DSD are sent directly to your DAC, so there is no PCM stream to analyze. The visualizer returns for PCM tracks.';

  @override
  String get visualizerPermissionDenied =>
      'Microphone permission was denied. Android\'s visualizer cannot read the Standard (just_audio) output without it.';

  @override
  String get visualizerPausedBitPerfect =>
      'Visualizer paused in bit-perfect mode.';

  @override
  String get visualizerPausedDsd => 'Visualizer paused for DSD playback.';

  @override
  String get visualizerBlocks => 'Fading Blocks';

  @override
  String get visualizerBlocksDescription =>
      'Segmented bars with softly fading trails';

  @override
  String get visualizerColors => 'Colors';

  @override
  String get visualizerMonochrome => 'Monochrome';

  @override
  String get visualizerMonochromeDescription =>
      'White and gray, independent of the album cover';

  @override
  String get visualizerRainbow => 'Rainbow';

  @override
  String get visualizerRainbowDescription =>
      'A spectrum of colors across the visualizer';

  @override
  String get visuals => 'Visuals';

  @override
  String get volume => 'Volume';

  @override
  String get volumeControl => 'Volume Control';

  @override
  String get volumeDipsWhileNotificationSoundsPlay =>
      'Volume dips while notification sounds play';

  @override
  String get volumeIsFixedWhileBitPerfect =>
      'Volume is fixed during bit-perfect passthrough because USB hardware volume is unavailable in Flick. Use the device controls, or play PCM with bit-perfect disabled for software volume.';

  @override
  String get volumeIsFixedWhileBitPerfect2 =>
      'Volume is fixed during bit-perfect passthrough because USB hardware volume is unavailable in Flick. Use the device controls, or play PCM with bit-perfect disabled for software volume.';

  @override
  String get directUsbFormatNotice =>
      'A direct USB DAC is registered. Direct USB bypasses Android\'s mixer and system volume. The format shown is requested content format, not a measured DAC output rate.';

  @override
  String get usbVolumeSafetyPaused =>
      'The DAC volume could not be confirmed. Press Play to retry at a low level. If it still fails, reconnect the DAC.';

  @override
  String get usbHardwareVolumeUnavailable =>
      'USB hardware volume is unavailable in Flick. During bit-perfect passthrough, use the device\'s physical controls. For software volume, play PCM with bit-perfect disabled.';

  @override
  String usbHardwareVolumeError(String reason) {
    return 'USB hardware volume: $reason';
  }

  @override
  String wAgo(Object arg1) {
    return '${arg1}w ago';
  }

  @override
  String get waitingForBrowserAuthorization =>
      'Waiting for browser authorization...';

  @override
  String get waitingForPlayback => 'Waiting for playback';

  @override
  String was(Object arg1) {
    return 'was: $arg1';
  }

  @override
  String get wave => 'Wave';

  @override
  String get waveform => 'Waveform';

  @override
  String get waveformHeight => 'Waveform Height';

  @override
  String get waveformHeightDescription =>
      'Adjust how tall the waveform bars appear.';

  @override
  String get waveformSeekbar => 'Waveform seekbar';

  @override
  String weLlKeepTheBestQuality(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count copies',
      one: '$count copy',
    );
    return 'We’ll keep the best-quality version in each group (prefers album art, then highest bitrate) and remove $_temp0. Files on disk are not deleted.';
  }

  @override
  String weLlKeepYourCheckedVersion(int kept, int removed) {
    String _temp0 = intl.Intl.pluralLogic(
      kept,
      locale: localeName,
      other: '$kept checked versions',
      one: '$kept checked version',
    );
    String _temp1 = intl.Intl.pluralLogic(
      removed,
      locale: localeName,
      other: '$removed copies',
      one: '$removed copy',
    );
    return 'We’ll keep your $_temp0 and remove the other $_temp1 from your library. Audio files on disk are not deleted.';
  }

  @override
  String get webdav => 'WebDAV';

  @override
  String get weekly => 'Weekly';

  @override
  String get welcomeBackLetSStartA => 'Welcome back — let\'s start a streak.';

  @override
  String get welcomeToFlick => 'Welcome to Flick!';

  @override
  String get whatItShows => 'What it shows';

  @override
  String get whatSNew => 'What\'s New';

  @override
  String get whenBitPerfectOutputIs =>
      'When bit-perfect output is active, a capsule shows the sample rate and bit depth being sent to your DAC.';

  @override
  String get whenYouPlayOverBluetoothAndroid =>
      'When you play over Bluetooth, Android negotiates the codec with your headphones or speaker.';

  @override
  String get whereShouldTheLrcFileBe => 'Where should the .lrc file be saved?';

  @override
  String get whereTheFocalSongSitsVertically =>
      'Where the focal song sits vertically';

  @override
  String get whereYourMoneyGoes => 'Where Your Money Goes';

  @override
  String get whisperWorld => 'Whisper World';

  @override
  String get whisperedSecrets => 'Whispered Secrets';

  @override
  String get white => 'White';

  @override
  String get wholeAlbum => 'Whole album';

  @override
  String get whyDonate => 'Why Donate';

  @override
  String wide(Object amount) {
    return '$amount% wide';
  }

  @override
  String get widgets => 'Widgets';

  @override
  String get width => 'Width';

  @override
  String get wildWeather => 'Wild Weather';

  @override
  String get willBeRemoved => 'Will be removed';

  @override
  String get willKeep => 'Will keep';

  @override
  String get wiredOutput => 'Wired output';

  @override
  String word(Object arg1, Object arg2) {
    return 'Word $arg1 · \"$arg2\"';
  }

  @override
  String word2(Object arg1, Object token) {
    return 'Word $arg1 · \"$token\"';
  }

  @override
  String get wordSync => 'Word Sync';

  @override
  String get wordSyncModeKaraoke => 'Word Sync mode (karaoke)';

  @override
  String wordTimelineLine(Object arg1) {
    return 'Word Timeline · Line $arg1';
  }

  @override
  String get wrapAroundAndQueueBehavior => 'Wrap-around and queue behavior';

  @override
  String get wrapAroundQueue => 'Wrap-around Queue';

  @override
  String get writeADescription => 'Write a description';

  @override
  String x(Object min) {
    return '${min}x';
  }

  @override
  String x2(Object max) {
    return '${max}x';
  }

  @override
  String x3(Object currentSpeed) {
    return '${currentSpeed}x';
  }

  @override
  String yAgo(Object arg1) {
    return '${arg1}y ago';
  }

  @override
  String get year => 'Year';

  @override
  String get releaseYear => 'Release year';

  @override
  String get yearly => 'Yearly';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get youAlreadyHaveTheLatestFlick =>
      'You already have the latest Flick release';

  @override
  String get youAlreadyHaveTheLatestPlay =>
      'You already have the latest Play Store release';

  @override
  String get youCanAlsoChangeTheCodec =>
      'You can also change the codec in Android Developer Options under \"Bluetooth Audio Codec\".';

  @override
  String get youCustomizedWhichVersionsToKeep =>
      'You customized which versions to keep. Nice — you\'re in control.';

  @override
  String get youHaveUnsavedChangesAreYou =>
      'You have unsaved changes. Are you sure you want to discard them?';

  @override
  String get youHaveUnsavedLyricEditsLeave =>
      'You have unsaved lyric edits. Leave the Sync Studio without saving?';

  @override
  String get youReOffline => 'You\'re offline';

  @override
  String get youReOfflineSomeOnlineFeatures =>
      'You\'re offline. Some online features may not work.';

  @override
  String get youVeHitTheThresholdKeep =>
      'You\'ve hit the threshold — keep it up!';

  @override
  String get yourCollectionAtAGlance => 'Your collection at a glance';

  @override
  String get yourCustomCollections => 'Your custom collections';

  @override
  String get yourHeaviestRotationRightNow => 'Your heaviest rotation right now';

  @override
  String get yourLatestLibraryScans => 'Your latest library scans';

  @override
  String get yourLibrary => 'Your Library';

  @override
  String get yourLibraryAtAGlance => 'Your library at a glance';

  @override
  String get yourLibraryIsTidyWeLl =>
      'Your library is tidy. We’ll let you know if new duplicates appear after the next scan.';

  @override
  String get yourListeningHistoryIsStillYours =>
      'Your listening history is still yours. Try loading it again.';

  @override
  String get yourListensWillRemainOnListenbrainz =>
      'Your listens will remain on ListenBrainz, but Flick will stop submitting them.';

  @override
  String get yourLogsAreUploadedToDpaste =>
      'Your logs are uploaded to dpaste.com as an unlisted link that expires in 30 days. Anyone you share the link with can read them — logs may contain file paths and device details.';

  @override
  String get yourMonthlyRecapNeedsABit =>
      'Your monthly recap needs a bit more listening time this month.';

  @override
  String get yourMostReplayedTrack => 'Your most replayed track';

  @override
  String get yourMusicIsBeingScrobbled => 'Your music is being scrobbled';

  @override
  String get yourMusicIsBeingSubmitted => 'Your music is being submitted';

  @override
  String get yourMusicOnRepeat => 'Your music. On repeat.';

  @override
  String get yourNewAudioEngineIsReady =>
      'Your new audio engine is ready. Restart Flick to apply it.';

  @override
  String get yourNextFavoriteIsWaiting => 'Your next favorite is waiting.';

  @override
  String get yourNextFavoriteNisWaiting => 'Your next favorite\nis waiting.';

  @override
  String get yourPlaylists => 'Your Playlists';

  @override
  String get yourScrobblingHistoryWillRemainOn =>
      'Your scrobbling history will remain on Last.fm, but Flick will stop sending scrobbles.';

  @override
  String get yourSessionHistory => 'Your session history';

  @override
  String get yourWeeklyRecapAppearsOnceYou =>
      'Your weekly recap appears once you start listening this week.';

  @override
  String get eqPresetUnsupportedSettings =>
      'This preset uses unsupported values, filter types, or band counts.';

  @override
  String eqPresetInvalidFilter(String line) {
    return 'Invalid filter line: $line';
  }

  @override
  String eqPresetUnsupportedFilter(String type) {
    return 'Unsupported filter type: $type';
  }

  @override
  String eqPresetDuplicateFilter(String number) {
    return 'Duplicate filter number: $number';
  }

  @override
  String eqPresetMissingGain(String number) {
    return 'Filter $number is missing its gain value.';
  }

  @override
  String eqPresetValueAdjusted(String field, String value, String adjusted) {
    return '$field: $value adjusted to $adjusted';
  }

  @override
  String get yourYearlyRecapFillsInAs =>
      'Your yearly recap fills in as you keep listening throughout the year.';

  @override
  String get audioAnalysis => 'Audio Analysis';

  @override
  String get audioAnalysisSubtitle =>
      'Read-only measurements from the source file.';

  @override
  String get analyzeTrack => 'Analyze track';

  @override
  String get analyzeTrackDescription =>
      'Measure levels, loudness, and spectrum from the source file. Playback and tags are not changed.';

  @override
  String get audioAnalysisAnalyzing => 'Analyzing…';

  @override
  String get audioAnalysisCancel => 'Cancel';

  @override
  String get audioAnalysisCancelled => 'Analysis cancelled.';

  @override
  String get audioAnalysisBusy =>
      'Another track analysis is still running. Try again in a moment.';

  @override
  String get audioAnalysisRetry => 'Analyze again';

  @override
  String get audioAnalysisFailed =>
      'Analysis failed. The file may be unreadable.';

  @override
  String get audioAnalysisUnsupportedFormat =>
      'This format is not supported by source analysis yet.';

  @override
  String get audioAnalysisUnsupportedMultichannel =>
      'Source analysis supports mono and stereo files only.';

  @override
  String get audioAnalysisUnavailable =>
      'Analysis is unavailable for this track.';

  @override
  String get audioAnalysisNoAudioStream =>
      'No decodable audio stream was found.';

  @override
  String get audioAnalysisUnreadable => 'The file could not be opened.';

  @override
  String get audioAnalysisNoSamples => 'The file contains no audio samples.';

  @override
  String get audioAnalysisLocalOnly =>
      'Source analysis is available for local files only.';

  @override
  String get audioAnalysisCueUnsupported =>
      'CUE tracks are not supported yet. Analyze the source file instead.';

  @override
  String get audioAnalysisDocumentProviderUnsupported =>
      'Files opened through a document provider cannot be analyzed.';

  @override
  String get audioAnalysisFileSection => 'File';

  @override
  String get audioAnalysisLevelsSection => 'Levels';

  @override
  String get audioAnalysisLoudnessSection => 'Loudness';

  @override
  String get audioAnalysisSilenceSection => 'Silence';

  @override
  String get audioAnalysisReplayGainSection => 'ReplayGain';

  @override
  String get audioAnalysisSpectrogramSection => 'Spectrogram';

  @override
  String get audioAnalysisDuration => 'Decoded duration';

  @override
  String get audioAnalysisFileSize => 'File size';

  @override
  String get audioAnalysisPeak => 'Peak';

  @override
  String get audioAnalysisRms => 'RMS';

  @override
  String get audioAnalysisCrest => 'Crest factor';

  @override
  String get audioAnalysisBalance => 'Balance';

  @override
  String get audioAnalysisSideMid => 'Side / mid';

  @override
  String get audioAnalysisIntegratedLoudness => 'Integrated loudness';

  @override
  String get audioAnalysisLoudnessRange => 'Loudness range';

  @override
  String get audioAnalysisTruePeak => 'True peak';

  @override
  String get audioAnalysisHeadroom => 'True-peak headroom';

  @override
  String get audioAnalysisDynamicRange => 'Dynamic range (est.)';

  @override
  String get audioAnalysisSuggestedGain => 'Suggested track gain';

  @override
  String audioAnalysisSuggestedGainTarget(String target) {
    return 'For a $target LUFS target; informational only, never applied.';
  }

  @override
  String get audioAnalysisClipping => 'Sample clipping check';

  @override
  String get audioAnalysisClippingNone => 'None';

  @override
  String audioAnalysisClippingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count samples at or above full scale',
      one: '1 sample at or above full scale',
    );
    return '$_temp0';
  }

  @override
  String get audioAnalysisLeadingSilence => 'Leading silence';

  @override
  String get audioAnalysisTrailingSilence => 'Trailing silence';

  @override
  String get audioAnalysisAllSilent =>
      'The entire track is below the silence threshold (−60 dBFS).';

  @override
  String get audioAnalysisReplayGainTag => 'Tag gain';

  @override
  String get audioAnalysisReplayGainPeak => 'Tag peak';

  @override
  String get audioAnalysisNoTag => 'No ReplayGain tag';

  @override
  String get audioAnalysisNotApplied =>
      'The tag is not applied to these measurements.';

  @override
  String get audioAnalysisSpectrogramUnavailable =>
      'Not enough audio for a spectrogram.';

  @override
  String get audioAnalysisSpectrogramCaption =>
      '0 dBFS to −120 dBFS · full track';

  @override
  String get audioAnalysisSourceNote =>
      'Measured from a separate source-file decode. Some formats include decoder padding, which can affect duration and silence measurements. Playback, DSP, and tags are unchanged.';

  @override
  String get integrationsPrivacyNoteTitle => 'What these services receive';

  @override
  String get integrationsPrivacyNoteSubtitle =>
      'Only what you turn on. Tap for details.';

  @override
  String get integrationsPrivacySheetTitle => 'What leaves this device';

  @override
  String get integrationsPrivacyIntro =>
      'Flick has no account or cloud. Data goes only to the services you connect.';

  @override
  String get integrationsLastFmHeading => 'Last.fm';

  @override
  String get integrationsLastFmBody =>
      'When you scrobble, Flick sends the track title, artist, album, and play time to Last.fm. Your sign-in key is stored encrypted on this phone.';

  @override
  String get integrationsListenBrainzHeading => 'ListenBrainz';

  @override
  String get integrationsListenBrainzBody =>
      'When you listen, Flick sends the same listening details to ListenBrainz. Your token is stored encrypted on this phone.';

  @override
  String get integrationsAppleMusicHeading => 'Apple Music catalog';

  @override
  String get integrationsAppleMusicBody =>
      'Album, artist, and song names are sent to Apple when Flick looks up artwork or metadata. No Apple account or password is used.';

  @override
  String get integrationsDisconnectHeading => 'After disconnecting';

  @override
  String get integrationsDisconnectBody =>
      'Flick stops sending new data. Past scrobbles stay on the service until you remove them there.';

  @override
  String get networkPrivacyNoteTitle => 'How connections work';

  @override
  String get networkPrivacyNoteSubtitle =>
      'Direct connection, stored sign-in. Tap for details.';

  @override
  String get networkPrivacySheetTitle => 'Your server, your data';

  @override
  String get networkPrivacyIntro =>
      'Flick connects directly to the server you add. Nothing passes through a Flick server.';

  @override
  String get networkCredentialsHeading => 'Sign-in';

  @override
  String get networkCredentialsBody =>
      'Usernames, passwords, and access tokens are stored encrypted on this phone, not in plain text.';

  @override
  String get networkLibraryHeading => 'Library';

  @override
  String get networkLibraryBody =>
      'Sync copies song details and artwork to this phone. Audio stays on your server and plays over the network.';

  @override
  String get networkHttpHeading => 'Plain HTTP';

  @override
  String get networkHttpBody =>
      'With HTTP, your sign-in and listening data can be read by others on that network. Use HTTPS when the server supports it. Allow HTTP only for a network you trust.';

  @override
  String get networkRemovalHeading => 'Removing a server';

  @override
  String get networkRemovalBody =>
      'Removing it deletes the saved sign-in and synced songs from this phone. It does not change anything on the server.';

  @override
  String get networkBackupHeading => 'Backup and transfer';

  @override
  String get networkBackupBody =>
      'Android backup and phone-to-phone transfer skip saved sign-ins and Flick\'s database. Add the server again on a new phone. Your music stays on the server.';

  @override
  String get castPrivacyNoteTitle => 'What the receiver can see';

  @override
  String get castPrivacyNoteSubtitle =>
      'Temporary track links, not your password. Tap for details.';

  @override
  String get castPrivacySheetTitle => 'How casting handles access';

  @override
  String get castPrivacyIntro =>
      'Casting sends playback from this phone to the device you choose.';

  @override
  String get castLinkHeading => 'Signed-in servers';

  @override
  String get castLinkBody =>
      'The receiver gets a temporary link from this phone for the current track. It never gets the server password or token.';

  @override
  String get castOpenHeading => 'Open sources';

  @override
  String get castOpenBody =>
      'UPnP tracks load directly from that source. Your server sign-in is not used.';

  @override
  String get castDownloadHeading => 'Before playback';

  @override
  String get castDownloadBody =>
      'Tracks from signed-in servers may download fully before casting starts, because the receiver cannot use the server sign-in.';

  @override
  String get castStopHeading => 'Stopping';

  @override
  String get castStopBody =>
      'Switching tracks, stopping the cast, or disconnecting closes the old link.';

  @override
  String get discordRichPresence => 'Discord Rich Presence';

  @override
  String get discordRichPresenceSubtitle =>
      'Show what you\'re listening to on your Discord profile. Tap for more information and setup steps.';

  @override
  String get discordPresenceSheetIntro =>
      'Show your current track, artist, album, artwork, and elapsed time on your Discord profile.';

  @override
  String get discordPresenceSetupHeading => 'Setup';

  @override
  String get discordPresenceSetupBody =>
      '1. Install the Discord Android app and sign in on this device.\n2. Play a track in Flick.\n3. Turn on Discord Rich Presence.\n4. Open your Discord profile to check it. Pausing or stopping clears it.\n\nIf it stays unavailable, this build was compiled without the Discord Social SDK. A custom build needs discord_partner_sdk.aar (Social SDK 1.10.18247 or newer; latest 1.11.24259 as of Nov 2026) and a Discord Application ID.';

  @override
  String get discordPresenceHowItWorksHeading => 'How it works';

  @override
  String get discordPresenceHowItWorksBody =>
      'Install and sign in to the Discord Android app on this device. Play a track, then turn this on. Your Discord profile shows the track, artist, album, album art, and elapsed time. Pausing or stopping clears it.';

  @override
  String get discordPresencePrivacyHeading => 'Privacy';

  @override
  String get discordPresenceDocsHeading => 'Official Discord documentation';

  @override
  String get discordPresenceDocsMobileLabel => 'Discord Social SDK on Mobile';

  @override
  String get discordPresenceDocsPresenceLabel =>
      'Rich Presence without authentication';

  @override
  String get discordPresenceDocsReleasesLabel => 'Social SDK release notes';

  @override
  String get integrationsDiscordHeading => 'Discord';

  @override
  String get integrationsDiscordBody =>
      'While playback is active, Flick sends Discord your current track, artist, album, and album art, plus a live elapsed timer. If the album art is stored only on your device, Flick looks the album up on the public Apple iTunes Search API. Nothing is sent until you turn this on.';

  @override
  String get showOutlineBorders => 'Show outline borders';

  @override
  String get showOutlineBordersDescription =>
      'Draw borders around cards, bars, and controls';

  @override
  String get outlineBordersDisabledGlobally =>
      'Turn on Show outline borders in Interface settings first.';

  @override
  String get networkIntegrations => 'Network Integrations';

  @override
  String get networkIntegrationsBody =>
      'Optional integrations send data directly to the services you enable: Last.fm, ListenBrainz, your Subsonic/Jellyfin/Emby/WebDAV/UPnP/DLNA/SMB servers, LRCLib lyrics, Discord Rich Presence, and casting receivers. These services receive the request data needed for the feature, plus standard technical data such as your IP address and request time. Flick does not operate a server that receives your library or listening data.';

  @override
  String get otherDevicePermissions => 'Other Device Permissions';

  @override
  String get otherDevicePermissionsBody =>
      'Notifications and foreground services keep playback running and show controls. Bluetooth access reports connected devices and codecs. Overlay permission powers the floating mini-player. Microphone permission is used only for the visualizer and opt-in App Router playback capture, never to record from the microphone. Media projection is used only for opt-in App Router capture. You can deny optional permissions, though some features will be unavailable.';

  @override
  String get privacyContact => 'Contact';

  @override
  String get privacyContactBody =>
      'Questions or concerns? Open an issue for problems and concrete improvements, or a discussion for open-ended topics, at github.com/moss-apps/Flick. You can also email moss_apps@proton.me. For security vulnerabilities, use the private reporting process in SECURITY.md.';

  @override
  String get hearingSafetyTitle => 'Volume lowered for your safety';

  @override
  String hearingSafetyBodyPercent(int percent) {
    return 'Flick set the volume to $percent% for this device to help protect your hearing. You can raise it anytime.';
  }

  @override
  String hearingSafetyBodyPercentDb(int percent, String db) {
    return 'Flick set the volume to $percent% ($db dB) for this device to help protect your hearing. You can raise it anytime.';
  }

  @override
  String get hearingSafetyGotIt => 'Got it';

  @override
  String get usbDacCompatibility => 'USB DAC compatibility';

  @override
  String get usbDacCompatibilitySubtitle =>
      'See which DACs users have tested with Flick';

  @override
  String get usbDacCompatibilityScope =>
      'Community reports from Discord and GitHub. Results can vary by device, firmware, and playback mode. DACs that aren’t listed may still work.';

  @override
  String get usbDacCompatibilityReportedWorking => 'Reported working';

  @override
  String usbDacCompatibilityReportedOn(String devices) {
    return 'Reported on $devices';
  }

  @override
  String usbDacCompatibilityStereoReport(String mode, String device) {
    return 'Stereo $mode on $device';
  }

  @override
  String get usbDacCompatibilityReportDetails =>
      'When reporting a result, include the DAC model, your device and Android version, your Flick version, the playback mode (PCM, DoP, or native DSD), and what happened.';

  @override
  String get usbDacCompatibilityShareResult => 'Share your result';

  @override
  String get usbDacCompatibilityMyDacWorks => 'My DAC works';

  @override
  String get usbDacCompatibilityMyDacDoesNotWork => 'My DAC doesn’t work';

  @override
  String get usbDacCompatibilityGitHubDiscussions => 'GitHub Discussions';

  @override
  String get usbDacCompatibilityGitHubIssues => 'GitHub Issues';

  @override
  String experimentalDsdTitle(String rate) {
    return 'Experimental $rate playback';
  }

  @override
  String experimentalDsdBody(String rate) {
    return 'Flick can decode $rate sources, but playback at this resolution has not been verified on compatible hardware yet.';
  }

  @override
  String get experimentalDsdSymptoms =>
      'You may hear dropouts, distortion, or no sound at all. Start at a low volume before continuing.';

  @override
  String experimentalDsdOncePerResolution(String rate) {
    return 'This warning appears once for $rate. If you cancel, Flick will ask again the next time you play a $rate track.';
  }

  @override
  String get experimentalDsdCancel => 'Cancel';

  @override
  String get experimentalDsdContinue => 'Play anyway';

  @override
  String get experimentalDsdBadge => 'Experimental';

  @override
  String get experimentalDsdSignalPathHint =>
      'Playback at this resolution has not been verified on hardware yet. Tap for details.';

  @override
  String experimentalDsdAutoPlayNotice(String rate) {
    return '$rate is experimental and has not been verified on hardware.';
  }

  @override
  String get experimentalDsdDetails => 'Details';

  @override
  String get tvListeningTitle => 'TV Listening';

  @override
  String get tvListeningSubtitle =>
      'Experimental · Receive TV audio over your local network and play it through wired earphones.';

  @override
  String get tvListeningReceiverSection => 'Receiver';

  @override
  String get tvListeningStatusSection => 'Status';

  @override
  String get tvListeningSession => 'Session';

  @override
  String get tvListeningHelpSection => 'Good to know';

  @override
  String get tvListeningStart => 'Start listening';

  @override
  String get tvListeningStop => 'Stop listening';

  @override
  String get tvListeningStarting => 'Starting receiver…';

  @override
  String get tvListeningWaiting => 'Waiting for the TV relay';

  @override
  String get tvListeningReceiving => 'Receiving TV audio';

  @override
  String get tvListeningStopping => 'Stopping…';

  @override
  String get tvListeningStopped => 'Not listening';

  @override
  String get tvListeningError => 'TV Listening stopped with an error';

  @override
  String get tvListeningWiredOutput => 'Wired output';

  @override
  String get tvListeningWiredRequired =>
      'Connect wired earphones or a USB DAC before starting.';

  @override
  String get tvListeningNoWiredOutput => 'No wired output detected';

  @override
  String get tvListeningRelayAddress => 'Relay address';

  @override
  String get tvListeningPairingCode => 'Pairing code';

  @override
  String get tvListeningNoAddress => 'Connect to Wi‑Fi first';

  @override
  String get tvListeningSecurityTitle => 'Local and private';

  @override
  String get tvListeningSecurityHint =>
      'Only devices on your local network can pair. Audio is not recorded or sent to the internet. The code changes every time you start.';

  @override
  String get tvListeningLatencyTitle => 'Lip sync and fidelity';

  @override
  String get tvListeningLatencyHint =>
      'Audio is buffered for smooth playback, so video lip sync is approximate. Android may resample the output; this is not bit-perfect music playback.';

  @override
  String get tvListeningHowItWorks => 'How to connect';

  @override
  String get tvListeningHowItWorksBody =>
      'Run the TV relay on a computer or small Linux box connected to the TV\'s audio output. Enter the address and pairing code in the relay, then you can lock the screen or switch apps while listening.';

  @override
  String tvListeningStats(int seconds, int buffer, int underruns) {
    return '$seconds s · Buffer: $buffer ms · Underruns: $underruns';
  }

  @override
  String tvListeningPeer(String peer) {
    return 'Relay: $peer';
  }

  @override
  String get tvListeningRefresh => 'Refresh';

  @override
  String get tvListeningCopy => 'Copy';

  @override
  String get tvListeningCopied => 'Copied';

  @override
  String get tvListeningStartHint =>
      'Flick playback pauses when the receiver starts.';

  @override
  String get tvListeningUnsupported =>
      'TV Listening needs a recent Flick build on Android.';

  @override
  String get tvListeningStartFailed =>
      'Could not start TV Listening. Check the wired output and try again.';

  @override
  String get tvListeningStopAppRouter =>
      'Stop App Router before starting TV Listening.';

  @override
  String get appRouterStopTvListening =>
      'Stop TV Listening before starting App Router.';

  @override
  String get audioAnalysisOpenInspector => 'Open full-screen spectrogram';

  @override
  String get spectrogramInspectorTitle => 'Spectrogram inspector';

  @override
  String get spectrogramInspectorSubtitle =>
      'Decoded source file · drag to inspect';

  @override
  String get spectrogramInspectorTime => 'Time';

  @override
  String get spectrogramInspectorFrequency => 'Frequency';

  @override
  String get spectrogramInspectorLevel => 'Level';

  @override
  String get spectrogramInspectorCursorHint =>
      'Drag across the plot to read time, frequency, and level.';

  @override
  String get spectrogramInspectorWhatShowsTitle => 'What this shows';

  @override
  String get spectrogramInspectorWhatShowsBody =>
      'Frequency energy measured from a separate decode of the source file. Brighter areas are louder at that frequency and moment.';

  @override
  String get spectrogramInspectorLimitsTitle => 'What it can’t prove';

  @override
  String get spectrogramInspectorLimitsBody =>
      'A roll-off or cutoff can be a clue, not proof. Lossy encoding, resampling, low-pass mastering, and the original recording can all limit high frequencies. Source history is unknown, so this does not certify lossless quality or whether a file was upsampled.';

  @override
  String get spectrogramInspectorMethodTitle => 'How it is measured';

  @override
  String get spectrogramInspectorMethodBody =>
      'Hann-windowed 2048-sample FFT with 50% overlap, grouped into 192 logarithmic bands from 20 Hz to Nyquist and up to 1024 time columns. Each cell keeps the strongest level in its range, mapped from 0 to −120 dBFS. Left and right channels are measured separately.';

  @override
  String get artworkDoubleTapToggleCd => 'Toggle CD player';

  @override
  String get artworkDoubleTapToggleCdDescription =>
      'Double-tap anywhere on the album art.';

  @override
  String get artworkDoubleTapNavigate => 'Previous / next track';

  @override
  String get artworkDoubleTapNavigateDescription =>
      'Double-tap the left or right third to change tracks, or the center to toggle the CD player.';

  @override
  String get artworkDoubleTapSeek5 => 'Seek 5 seconds';

  @override
  String get artworkDoubleTapSeek5Description =>
      'Double-tap the left or right third, or the margin beside the album art, to rewind or forward 5 seconds. Double-tap the center to toggle the CD player.';

  @override
  String get artworkDoubleTapSeek10 => 'Seek 10 seconds';

  @override
  String get artworkDoubleTapSeek10Description =>
      'Double-tap the left or right third, or the margin beside the album art, to rewind or forward 10 seconds. Double-tap the center to toggle the CD player.';

  @override
  String get progressiveSweep => 'Progressive sweep';

  @override
  String get progressiveSweepDescription =>
      'A soft highlight sweeps through each word as it is sung.';

  @override
  String get smoothWordByWord => 'Smooth word-by-word';

  @override
  String get smoothWordByWordDescription =>
      'Each word smoothly lights up as it is sung.';

  @override
  String get flickInsights => 'Flick Insights';

  @override
  String get flickInsightsSubtitle =>
      'Plain-language audio explanations, available offline.';

  @override
  String get insightsIntro =>
      'Short, evidence-based explanations of common audio questions. Everything here works offline, with no scores and no interruptions — just context for your own ears.';

  @override
  String get insightShortAnswer => 'Short answer';

  @override
  String get insightHowItWorks => 'How it works';

  @override
  String get insightInPractice => 'What matters in practice';

  @override
  String get insightEvidence => 'Evidence and sources';

  @override
  String get insightLosslessTitle => 'Lossless and lossy formats';

  @override
  String get insightLosslessShort =>
      'Lossless files keep the complete audio data; lossy files discard some detail to save space. For most listeners, a well-made high-quality lossy file can be very difficult to tell apart from lossless.';

  @override
  String get insightLosslessHow =>
      'Lossless codecs such as FLAC store samples so they can be reconstructed exactly. Lossy codecs such as AAC, MP3 and Opus use perceptual coding to remove components that are considered less audible, and usually need more care at low bitrates or with difficult material.';

  @override
  String get insightLosslessPractice =>
      'Bitrate, encoder quality and the recording matter more than the label alone. Choose lossless when you want a stable archive or exact transcoding source; choose lossy when space or streaming makes it practical. Let your ears decide without assuming one format always wins.';

  @override
  String get insightLosslessEvidence =>
      'Perceptual coding is based on psychoacoustic research, and published blind tests commonly use ABX methods to check whether listeners can distinguish two versions. Results vary with the listener, sample, encoder and bitrate, so they do not support a universal ranking.';

  @override
  String get insightHiResTitle => 'Hi-Res audio';

  @override
  String get insightHiResShort =>
      'Hi-Res audio means sample rates or bit depths above the CD format. It can preserve a high-resolution master faithfully, but it does not automatically sound better than a well-made CD-quality release.';

  @override
  String get insightHiResHow =>
      'A recording’s audible detail is limited by the original microphones, mix and mastering as well as by the delivery format. Higher sample rates move the Nyquist frequency upward, and greater bit depth lowers the theoretical noise floor; neither recovers detail that was not captured or was removed earlier.';

  @override
  String get insightHiResPractice =>
      'Use Hi-Res files when you have a genuine high-resolution master and your output path can carry it. If a release is remastered differently, compare the mastering rather than assuming the higher number is the better version. A good recording at CD quality can be fully satisfying.';

  @override
  String get insightHiResEvidence =>
      'The terms are defined around sample rate and bit depth (commonly above 44.1 kHz or 16-bit). Listening research has not shown a consistent audible advantage across listeners and material; differences that are heard may come from different masters or level matching as much as from bandwidth.';

  @override
  String get insightBitPerfectTitle => 'Bit-perfect playback';

  @override
  String get insightBitPerfectShort =>
      'Bit-perfect mode asks the audio path to deliver the decoded source samples without resampling, mixing or volume changes. Passing checks describe the configured path, not proof of what an external DAC receives.';

  @override
  String get insightBitPerfectHow =>
      'Flick’s path checks cover the active route, format and clock lock, payload health and transport continuity. Flick does not measure source-to-wire identity end to end, and external DAC receipt or analogue output is not established by these checks.';

  @override
  String get insightBitPerfectPractice =>
      'Use bit-perfect mode when you want the path kept simple and unprocessed, such as with an EQ bypassed and a compatible USB DAC. If a check is incomplete or a fallback is reported, the summary tells you what was observed without treating every non-bit-perfect route as a failure. DSP and volume features still have a place when you want them.';

  @override
  String get insightBitPerfectEvidence =>
      'Standards such as USB Audio Class 2.0 define transport and clock behavior, and diagnostics can report configuration and stream health. Confirming every bit from a file to an external device would require measurement at the device itself, which Flick does not claim.';

  @override
  String get insightSampleRatesTitle => 'Sample rates';

  @override
  String get insightSampleRatesShort =>
      'Higher sample rates capture or reproduce higher frequencies, but 44.1 kHz already covers the usual range of human hearing. A higher rate is not automatically a better-sounding file or setting.';

  @override
  String get insightSampleRatesHow =>
      'The Nyquist–Shannon theorem says a band-limited signal can be reconstructed from samples taken at more than twice its highest frequency. In practice, converters need filters near the top of the band, and moving to 96 kHz or 192 kHz gives those filters more room rather than adding audible content by itself.';

  @override
  String get insightSampleRatesPractice =>
      'Keep the source rate when your path supports it, or let output match the device for convenience. Avoid unnecessary conversions back and forth between rates. When comparing rates, match loudness first and check whether the files are actually different masters.';

  @override
  String get insightSampleRatesEvidence =>
      'Sampling theory is well established, and human hearing sensitivity falls at high frequencies with age and varies between people. Controlled listening studies have not established a general audible benefit from higher rates for ordinary playback; filter design and mastering often explain more.';

  @override
  String get insightBitDepthTitle => 'Bit depth';

  @override
  String get insightBitDepthShort =>
      'Bit depth sets the resolution of each sample and, with it, the available dynamic range. 16-bit is enough for most listening, while 24-bit gives more headroom for recording, mixing and quiet passages.';

  @override
  String get insightBitDepthHow =>
      'Each extra bit adds about 6 dB of theoretical dynamic range. A 16-bit signal has roughly 96 dB between the loudest and quietest representable levels; 24-bit gives roughly 144 dB, though real hardware noise floor usually limits what is achieved.';

  @override
  String get insightBitDepthPractice =>
      'Keep 24-bit sources when you have them, especially for recordings with a wide dynamic range or when processing might change gain. For quiet listening, real-world noise from the room, headphones and amplifier usually matters more than the last bits of the file; use the volume control comfortably.';

  @override
  String get insightBitDepthEvidence =>
      'Quantization and dither are well-understood parts of digital audio design, and standard formats define 16-bit and 24-bit PCM precisely. The theoretical numbers are fixed; the audible difference between them depends on noise floor, gain staging and listening level, not on bit depth alone.';

  @override
  String get insightEqTitle => 'Equalization and DSP';

  @override
  String get insightEqShort =>
      'Equalization and other DSP tools let you shape sound to fit your headphones, room or taste. Used with care, they can improve your listening; they are tools, not a sign that playback is compromised.';

  @override
  String get insightEqHow =>
      'A parametric equalizer adjusts level over frequency bands, while dynamic processing changes gain over time and convolution adds a measured spatial or correction response. Each changes the signal in a controlled way, which is expected when processing is enabled.';

  @override
  String get insightEqPractice =>
      'Adjust in small steps, cut broad peaks before pushing narrow boosts, and lower preamp gain to prevent clipping. Bypass processing when you want an unprocessed path or are troubleshooting. The best setting is the one that sounds right to you and protects your hearing.';

  @override
  String get insightEqEvidence =>
      'Filter design, equalization and convolution are standard audio engineering techniques with predictable behavior. Blind comparisons and in-ear measurements show that preference depends on the listener, transducer and recording; there is no universal target that suits every setup.';

  @override
  String get insightBluetoothTitle => 'Bluetooth codecs';

  @override
  String get insightBluetoothShort =>
      'Bluetooth audio re-encodes and compresses music for wireless transmission. Codec, phone and headphone support, signal conditions and implementation all affect the experience more than the codec name alone.';

  @override
  String get insightBluetoothHow =>
      'Bluetooth transports a compressed bitstream and typically synchronizes the link to a fixed sample rate. Lossy codecs such as SBC, AAC, aptX and LDAC differ in bitrate and algorithm, and connection quality can cause re-encoding, dropouts or fallback to a lower mode.';

  @override
  String get insightBluetoothPractice =>
      'Check what both the phone and headphones actually support, keep the device close, and treat codec choice as one factor among many. A stable connection with a well-implemented codec is often better than chasing a high-bitrate mode through a weak link. Bluetooth cannot be bit-perfect in the wired sense because the audio is compressed.';

  @override
  String get insightBluetoothEvidence =>
      'Codec specifications describe bitrate and coding behavior, not a complete listening outcome. Blind tests and real-world measurements show performance depends on implementation and conditions; Bluetooth SIG and codec documentation define the formats, but do not establish a universal sound-quality ranking.';

  @override
  String get insightDacsTitle => 'DACs and amplifiers';

  @override
  String get insightDacsShort =>
      'A DAC converts digital samples to analogue, and an amplifier supplies the power your headphones need. Price is not a reliable guide to audible performance; matching the output to the headphones matters more.';

  @override
  String get insightDacsHow =>
      'DACs differ in noise, distortion, clocking and output filtering, while amplifiers differ in power, output impedance, noise and gain. With sensitive headphones, too much noise or output impedance can affect frequency response and hiss; with demanding headphones, insufficient power can limit dynamics and headroom.';

  @override
  String get insightDacsPractice =>
      'Choose enough clean power for your headphones, keep gain and volume sensible, and match levels carefully when comparing gear. A transparent source and amp are usually a good foundation. Measure or read reliable specifications rather than judging by price or appearance alone.';

  @override
  String get insightDacsEvidence =>
      'Audio engineering standards and measurement techniques for output impedance, distortion and level are well established. Blind listening tests often find that competent devices at matched levels are difficult to distinguish; differences that remain depend on the transducer, output conditions and interaction, not price.';

  @override
  String get insightDsdTitle => 'DSD and PCM';

  @override
  String get insightDsdShort =>
      'DSD and PCM are two ways to represent digital audio. Neither format guarantees a better-sounding result; the recording, mastering and playback chain matter more than the format label.';

  @override
  String get insightDsdHow =>
      'PCM stores measured sample values at a fixed rate and bit depth. DSD uses very high-rate 1-bit sigma-delta modulation, with quantization noise shaped toward ultrasonic frequencies. DSD64 has a lower base sample rate than many PCM releases, while higher DSD rates increase bandwidth and data size.';

  @override
  String get insightDsdPractice =>
      'Flick can pass native DSD to supported USB DACs or use DoP where the device supports DSD over PCM; some routes require conversion to PCM. Use the path your device handles cleanly, and do not assume a DSD version of the same master will sound different if the mastering is equivalent.';

  @override
  String get insightDsdEvidence =>
      'The formats and their noise-shaping behavior are mathematically documented. Comparisons must account for the master, conversion and filters; not all DACs handle DSD natively, and DSD-to-PCM conversion is a normal compatibility step rather than a defect.';

  @override
  String get insightLoudnessTitle => 'Loudness bias';

  @override
  String get insightLoudnessShort =>
      'Louder usually sounds better at first, even when two recordings are otherwise similar. Matching loudness is the simplest way to make comparisons fair and protect your hearing.';

  @override
  String get insightLoudnessHow =>
      'Human hearing is not equally sensitive across frequencies or levels, and the ear’s response changes with loudness. A small level difference can be perceived as clearer detail or more bass, which is why unleveled comparisons tend to favor the louder option.';

  @override
  String get insightLoudnessPractice =>
      'Before comparing formats, devices or EQ settings, match loudness by ear or with a meter and switch quickly between options. Use replay or loudness normalization for everyday listening if it helps, while knowing that it changes gain, not the audio path’s processing state. Keep overall volume comfortable.';

  @override
  String get insightLoudnessEvidence =>
      'Loudness measurement and normalization are standardized in ITU-R BS.1770 and EBU R128, which describe how to measure perceived loudness and program loudness. Listening research consistently shows level differences bias preference, so level-matched blind comparisons are the standard approach for audio evaluation.';

  @override
  String get listeningLab => 'Listening Lab';

  @override
  String get labSubtitle =>
      'Try controlled listening experiments with music on your device and read a neutral explanation.';

  @override
  String get labIntro =>
      'Choose a song from your library and listen for a controlled difference. Flick prepares two versions at the same output rate, switches at the same sample position, and keeps the comparison neutral.';

  @override
  String get labFileA => 'Version A';

  @override
  String get labFileB => 'Version B';

  @override
  String get labStartSeconds => 'Start time (seconds)';

  @override
  String get labLength => 'Excerpt length';

  @override
  String labSeconds(int seconds) {
    return '$seconds seconds';
  }

  @override
  String get labPrepare => 'Prepare comparison';

  @override
  String get labPreparing => 'Decoding and matching loudness…';

  @override
  String get labStartTest => 'Start ABX test';

  @override
  String get labReadyTitle => 'Comparison ready';

  @override
  String get labReadyDetail =>
      'Both versions are decoded at the same sample rate and use the same playback path. The louder version is turned down to match the quieter one, with no boosts applied.';

  @override
  String get labChangeFiles => 'Change files';

  @override
  String labTrialLabel(int trial, int total) {
    return 'Trial $trial of $total';
  }

  @override
  String get labTestHint =>
      'Switch freely between A, B, and X at any point. X is randomly assigned to A or B for each trial.';

  @override
  String get labListenHint =>
      'You can replay the excerpt as often as you like before answering.';

  @override
  String get labButtonA => 'A';

  @override
  String get labButtonB => 'B';

  @override
  String get labButtonX => 'X';

  @override
  String get labReplay => 'Replay excerpt';

  @override
  String get labAnswerPrompt => 'Which version is X?';

  @override
  String get labXWasA => 'X was A';

  @override
  String get labXWasB => 'X was B';

  @override
  String get labNextTrial => 'Next trial';

  @override
  String get labTrialAnswered =>
      'Answer saved. The result is shown after all ten trials.';

  @override
  String labResultIdentified(int identified, int total) {
    return 'You identified $identified of $total samples.';
  }

  @override
  String get labResultStrong =>
      'That is strong evidence you could hear a difference under these conditions. It only describes this excerpt and setup, not your hearing in general.';

  @override
  String get labResultMixed =>
      'This suggests you may sometimes notice a difference, but ten trials are limited evidence. You can repeat the test or try another excerpt.';

  @override
  String get labResultNoStrong =>
      'This doesn\'t provide strong evidence you could distinguish these versions under these conditions. Enjoy whichever version you prefer.';

  @override
  String get labResultNote =>
      'This is an educational demonstration, not a hearing test. No score is saved.';

  @override
  String get labTryAnother => 'Try another comparison';

  @override
  String get labDone => 'Done';

  @override
  String get labErrorAudioBusy =>
      'Stop casting or other audio sharing before starting Listening Lab.';

  @override
  String get labErrorUnsupported =>
      'This file isn\'t supported in the lab yet. Choose a standard lossless or lossy file.';

  @override
  String get labErrorPrepare =>
      'Could not prepare this comparison. Check the files and excerpt length, then try again.';

  @override
  String get labErrorPlayback =>
      'Could not start playback for this comparison.';

  @override
  String get labErrorAnswer => 'Could not save that answer. Try again.';

  @override
  String get labModeSong => 'Experiment with a song';

  @override
  String get labModeVersions => 'Compare two versions';

  @override
  String get labSong => 'Song';

  @override
  String get labChooseSong => 'Choose a song';

  @override
  String get labChangeSong => 'Change song';

  @override
  String get labPickSongTitle => 'Choose from your library';

  @override
  String get labSongSearchHint => 'Search songs, artists, or albums';

  @override
  String get labSongSearchEmpty => 'No matching songs';

  @override
  String get labLibraryEmpty => 'No songs in your library yet.';

  @override
  String get labSongUnavailableNetwork =>
      'Network songs aren\'t available offline in Listening Lab.';

  @override
  String get labSongUnavailableDsd =>
      'DSD files aren\'t supported in Listening Lab yet.';

  @override
  String get labSongUnavailableWavPack =>
      'WavPack files aren\'t supported in Listening Lab yet.';

  @override
  String get labSongUnavailableMissing =>
      'This song has no local file to open.';

  @override
  String get labExperiment => 'Experiment';

  @override
  String get labExperimentLossy => 'Lossy compression';

  @override
  String get labExperimentLossyDesc =>
      'Encode one version with Opus, then compare it with the original.';

  @override
  String get labExperimentSampleRate => 'Sample rate';

  @override
  String get labExperimentSampleRateDesc =>
      'Resample one version to a lower rate and back to the output rate.';

  @override
  String get labExperimentBitDepth => 'Bit depth';

  @override
  String get labExperimentBitDepthDesc =>
      'Reduce one version to fewer bits with dither.';

  @override
  String get labExperimentEq => 'Gentle bass boost';

  @override
  String get labExperimentEqDesc =>
      'Compare the original with a subtle low-shelf boost.';

  @override
  String get labExperimentLoudness => 'Loudness bias';

  @override
  String get labExperimentLoudnessDesc =>
      'Make one version quieter and notice which one you prefer.';

  @override
  String get labExperimentUnavailable => 'Not available for this song';

  @override
  String get labUnavailableLossy =>
      'This experiment needs a lossless source file.';

  @override
  String get labUnavailableSampleRate =>
      'This song has no known higher sample rate to reduce.';

  @override
  String get labUnavailableBitDepth =>
      'This song has no known bit depth to reduce.';

  @override
  String get labBitrate => 'Bitrate';

  @override
  String get labSampleRateSetting => 'Target sample rate';

  @override
  String get labBitDepthSetting => 'Target bit depth';

  @override
  String get labEqSetting => 'Boost';

  @override
  String get labLoudnessSetting => 'Level difference';

  @override
  String labKbps(int kbps) {
    return '$kbps kbps';
  }

  @override
  String labKhz(String rate) {
    return '$rate kHz';
  }

  @override
  String labBits(int bits) {
    return '$bits-bit';
  }

  @override
  String labDb(int db) {
    return '$db dB';
  }

  @override
  String get labStartPosition => 'Start position';

  @override
  String get labPreview => 'Preview';

  @override
  String get labPreviewA => 'Play A';

  @override
  String get labPreviewB => 'Play B';

  @override
  String get labPreviewStop => 'Stop preview';

  @override
  String get labStartPreference => 'Start preference listen';

  @override
  String get labPreferenceHint =>
      'Listen to A and B as often as you like, then choose which one you prefer. There is no right answer.';

  @override
  String get labPreferA => 'Prefer A';

  @override
  String get labPreferB => 'Prefer B';

  @override
  String labPreferenceResult(String choice) {
    return 'You preferred $choice.';
  }

  @override
  String labPreferenceReveal(int db) {
    return 'Keeping it neutral: A was the original and B was turned down by $db dB. Louder often sounds better at first, which is why matching loudness matters.';
  }

  @override
  String get labWhatCompared => 'What was compared';

  @override
  String get labOriginal => 'A — original';

  @override
  String get labTransformed => 'B — comparison version';

  @override
  String labLoudnessMatched(String lufs) {
    return 'Both versions were matched to the same loudness (about $lufs LUFS).';
  }

  @override
  String labLoudnessBiasInfo(int db) {
    return 'Loudness was not matched in this experiment; B was made $db dB quieter on purpose.';
  }

  @override
  String get labOpenInsight => 'Read the related insight';

  @override
  String get labErrorParameter =>
      'This setting isn\'t possible for the current output rate. Choose a different value and try again.';

  @override
  String get labErrorNetwork =>
      'Network songs aren\'t available offline in Listening Lab.';

  @override
  String get labErrorFile => 'Could not open this song\'s local file.';

  @override
  String get labUseLibrary => 'Choose from library';

  @override
  String get labPickFileFromDevice => 'Choose file from device';

  @override
  String get labSuggestedVersions => 'Possible versions in your library';

  @override
  String get labExperimentWithSong => 'Experiment in Listening Lab';

  @override
  String get automaticDiscovery => 'Automatic discovery';

  @override
  String get findMusicAutomatically => 'Find music automatically';

  @override
  String get chooseMusicFolders => 'Choose folders';

  @override
  String get automaticDiscoverySubtitle =>
      'Find audio already indexed by Android, no folders needed';

  @override
  String get automaticDiscoveryEnabledSubtitle =>
      'Keep finding audio indexed by Android without choosing folders';

  @override
  String get excludeSystemAudioFolders => 'Skip system audio folders';

  @override
  String get excludeSystemAudioFoldersSubtitle =>
      'Ignore ringtones, notifications, alarms, and voice recordings';

  @override
  String get excludedFolders => 'Excluded folders';

  @override
  String get excludedFoldersSubtitle =>
      'Folders skipped by automatic discovery';

  @override
  String get excludedFolderPathUnavailable =>
      'Could not resolve a folder path. Try another folder.';

  @override
  String get scanIssueAutomaticPermission =>
      'Flick needs access to audio files to find music automatically. Allow audio access, then retry.';

  @override
  String get batterySaver => 'Battery saver';

  @override
  String get batterySaverDescription =>
      'Reduces motion and visual effects to save battery. Audio playback and output quality are unchanged.';

  @override
  String get batterySaverActiveStatus => 'Battery saver is active';

  @override
  String get batterySaverInactiveStatus => 'Battery saver is off';

  @override
  String get batterySaverSystemOn => 'Android Battery Saver is on';

  @override
  String get batterySaverSystemOff => 'Android Battery Saver is off';

  @override
  String get batterySaverFollowSystem => 'Follow system default';

  @override
  String get batterySaverFollowSystemDescription =>
      'Turn on automatically when Android Battery Saver turns on';

  @override
  String get batterySaverAlwaysOn => 'Always on';

  @override
  String get batterySaverAlwaysOnDescription =>
      'Use reduced effects whenever Flick is open';

  @override
  String get batterySaverOff => 'Off';

  @override
  String get batterySaverOffDescription =>
      'Keep all visual effects and animations';

  @override
  String get visualizerDisabledByBatterySaver =>
      'Audio visualizer is off while battery saver is active.';

  @override
  String get japaneseDraftDescription =>
      'Japanese. Draft translation pending native-speaker review.';

  @override
  String get networkSyncQueued => 'Queued';

  @override
  String get networkSyncRunning => 'Syncing';

  @override
  String get networkSyncSuccess => 'Synced';

  @override
  String get networkSyncPartial => 'Partially synced';

  @override
  String get networkSyncCancelled => 'Cancelled';

  @override
  String get networkSyncFailed => 'Sync failed';

  @override
  String get networkSyncDetails => 'Sync details';

  @override
  String get networkSyncSyncAll => 'Sync all servers';

  @override
  String get networkSyncFailureAuth =>
      'Sign-in failed. Check your credentials.';

  @override
  String get networkSyncFailurePermissionDenied =>
      'Access was denied by the server.';

  @override
  String get networkSyncFailureUnreachable => 'Could not reach the server.';

  @override
  String get networkSyncFailureTimeout =>
      'The server took too long to respond.';

  @override
  String get networkSyncFailureRateLimited =>
      'The server is busy. Try again shortly.';

  @override
  String get networkSyncFailureServerError => 'The server reported an error.';

  @override
  String get networkSyncFailureInvalidResponse =>
      'The server returned an unexpected response.';

  @override
  String get networkSyncFailureIncomplete =>
      'The scan was incomplete. Existing songs were kept.';

  @override
  String get networkSyncFailureStorage => 'Could not save synced data.';

  @override
  String get networkSyncFailureConfigurationChanged =>
      'Server settings changed during sync. Run it again.';

  @override
  String get networkSyncFailureInterrupted =>
      'Sync was interrupted. You can resume it.';

  @override
  String get networkSyncFailureEmptyLibrary =>
      'The server returned no songs. Run sync again to confirm.';

  @override
  String get networkSyncFailureUnknown => 'Sync failed.';

  @override
  String get networkSyncStageConnecting => 'Connecting';

  @override
  String get networkSyncStageAuthenticating => 'Signing in';

  @override
  String get networkSyncStageDiscovering => 'Discovering';

  @override
  String get networkSyncStageFetchingTracks => 'Fetching tracks';

  @override
  String get networkSyncStageFetchingPlaylists => 'Fetching playlists';

  @override
  String get networkSyncStageReconciling => 'Updating library';

  @override
  String get networkSyncStageFinalizing => 'Finishing';

  @override
  String networkSyncProgressCount(int done, int total) {
    return '$done / $total';
  }

  @override
  String networkSyncSongsCount(int count) {
    return '$count songs';
  }

  @override
  String networkSyncItemsProcessed(int count) {
    return '$count processed';
  }

  @override
  String get networkSyncModeAutomatic => 'Automatic sync';

  @override
  String get networkSyncModeFull => 'Full sync';

  @override
  String get networkSyncModeIncremental => 'Incremental sync';

  @override
  String get networkSyncModePlaylistsOnly => 'Playlists only';

  @override
  String get networkSyncLastAttempt => 'Last attempt';

  @override
  String get networkSyncServerLabel => 'Server';

  @override
  String get networkSyncMode => 'Mode';

  @override
  String get networkSyncStage => 'Stage';

  @override
  String get networkServerOnline => 'Online';

  @override
  String get networkServerUnreachable => 'Unreachable';

  @override
  String get networkServerNeedsAttention => 'Needs attention';

  @override
  String get networkConnectionDiagnostics => 'Connection diagnostics';

  @override
  String get networkDiagnosticsEndpoint => 'Server address';

  @override
  String get networkDiagnosticsConnecting => 'Server reachable';

  @override
  String get networkDiagnosticsAuthenticating => 'Sign-in';

  @override
  String get networkDiagnosticsLibraryAccess => 'Library access';

  @override
  String get networkDiagnosticsLastChecked => 'Last checked';

  @override
  String get networkDiagnosticsNote =>
      'Checks run directly from this phone. Sign-in details stay in secure storage and are never shown here.';

  @override
  String get networkCachedAudio => 'Cached audio';

  @override
  String get networkPermanentDownloads => 'Permanent downloads';

  @override
  String get networkNoOfflineDownloads => 'Not downloaded for offline use';

  @override
  String get networkSyncSettings => 'Sync settings';

  @override
  String get networkCheckConnections => 'Check connections';

  @override
  String get networkChooseServerType => 'Choose a server type';

  @override
  String get networkChooseServerTypeSubtitle =>
      'Pick how your music server is accessed. You test the connection and set up sync next.';

  @override
  String get networkScanLocalNetwork => 'Scan local network';

  @override
  String get networkNoServersFound => 'No servers found';

  @override
  String get networkNoServersFoundSubtitle =>
      'Try again, or set up your server manually.';

  @override
  String get networkScanHint =>
      'Make sure your phone and server are on the same Wi-Fi network.';

  @override
  String get networkManualSetup => 'Set up manually';

  @override
  String get networkSaveAndSync => 'Save & Sync';

  @override
  String get networkServerRemovalFailed =>
      'Could not remove the server. Try again.';

  @override
  String get networkDiscoveryTapToContinue =>
      'Tap a discovered server to set it up.';

  @override
  String get networkSmbHost => 'Host';

  @override
  String get networkSmbPort => 'Port';

  @override
  String get networkSmbShare => 'Share';

  @override
  String get networkSmbFolder => 'Folder (optional)';

  @override
  String get networkSmbHostHint => '192.168.1.20 or nas.local';

  @override
  String get networkSmbShareHint => 'music';

  @override
  String get networkSmbFolderHint => 'Music/Albums';

  @override
  String get networkCheckConnectionsSubtitle =>
      'Re-test reachability, sign-in, and library access.';

  @override
  String get networkBrowseLibrary => 'Browse library';

  @override
  String get networkBrowseEmpty => 'No songs synced yet';

  @override
  String get networkSongsLabel => 'Songs';

  @override
  String get networkSmbBrowse => 'Browse shares and folders';

  @override
  String get networkSmbBrowseSubtitle => 'Pick a share and the folder to sync';

  @override
  String get networkSmbChooserTitle => 'Choose a folder';

  @override
  String get networkSmbChooseShare => 'Choose a share';

  @override
  String get networkSmbUseFolder => 'Use this folder';

  @override
  String get networkSmbNoFolders => 'No subfolders here';

  @override
  String get networkSmbParentFolder => 'Up one level';

  @override
  String get networkSmbBrowseFailed => 'Could not load this folder.';

  @override
  String get networkSmbNoShares => 'No shares found';

  @override
  String get unknownGenre => 'Unknown genre';

  @override
  String get librarySource => 'Source';

  @override
  String get librarySourceAllMusic => 'All music';

  @override
  String get librarySourceOnDevice => 'On this device';

  @override
  String get librarySourceServers => 'Servers';

  @override
  String get librarySourceBrowseServer => 'Browse server';

  @override
  String get librarySourceManageSources => 'Manage network sources';

  @override
  String get genreBrowserTitle => 'Genres';

  @override
  String get networkBrowseSyncedLibrary => 'Synced library';

  @override
  String get networkBrowseOnServer => 'On server';

  @override
  String get networkBrowseChooseSync => 'Choose what to sync';

  @override
  String get networkBrowseScopeTitle => 'Choose what to sync';

  @override
  String get networkBrowseScopeEntire => 'Entire server';

  @override
  String get networkBrowseScopeSelected => 'Selected libraries and folders';

  @override
  String get networkBrowseScopeHint =>
      'Deselected music is hidden after the next successful sync. Your edits and playlists are kept.';

  @override
  String get networkBrowseSaveScope => 'Save & Sync';

  @override
  String get networkBrowseLoadMore => 'Load more';

  @override
  String get networkBrowseUnsupported =>
      'This server does not support remote browsing.';

  @override
  String get networkBrowseOpenFailed =>
      'Could not load this folder from the server.';

  @override
  String get networkBrowseSyncNow => 'Sync now';

  @override
  String networkBrowseSelectedRoots(Object count) {
    return '$count selected';
  }

  @override
  String get networkStorage => 'Network storage';

  @override
  String get offlineDownloadsSection => 'Offline downloads';

  @override
  String get downloadedMusic => 'Downloaded music';

  @override
  String get downloadLocation => 'Download location';

  @override
  String get availableSpace => 'Available space';

  @override
  String get manageDownloads => 'Manage downloads';

  @override
  String get streamingCache => 'Streaming cache';

  @override
  String get cacheUsage => 'Cache usage';

  @override
  String get cacheLimit => 'Cache limit';

  @override
  String get clearCache => 'Clear cache';

  @override
  String get clearCacheConfirmTitle => 'Clear streaming cache?';

  @override
  String get clearCacheConfirmBody =>
      'Temporary cached audio will be removed. Permanent offline downloads are kept.';

  @override
  String get clearedCache => 'Streaming cache cleared';

  @override
  String get networkPreferences => 'Network preferences';

  @override
  String get downloadWifiOnly => 'Download over Wi-Fi only';

  @override
  String get downloadWifiOnlySubtitle =>
      'Wait for Wi-Fi or Ethernet before downloading offline music.';

  @override
  String get prefetchWifiOnly => 'Prefetch over Wi-Fi only';

  @override
  String get prefetchWifiOnlySubtitle =>
      'Wait for Wi-Fi or Ethernet before preparing upcoming tracks.';

  @override
  String get storageByServer => 'Storage by server';

  @override
  String get downloadForOffline => 'Download for offline';

  @override
  String get removeDownload => 'Remove download';

  @override
  String get removeDownloadConfirmTitle => 'Remove saved copy?';

  @override
  String get removeDownloadConfirmBody =>
      'The saved original will be deleted from this device.';

  @override
  String get downloadQueued => 'Queued for offline download';

  @override
  String get downloadRemoved => 'Offline download removed';

  @override
  String get downloadQueue => 'Download queue';

  @override
  String get waitingForWifi => 'Waiting for Wi-Fi';

  @override
  String get waitingForStorage => 'Waiting for storage';

  @override
  String get waitingForSdCard => 'Waiting for SD card';

  @override
  String get failedDownloads => 'Failed downloads';

  @override
  String get clearQueue => 'Clear queue';

  @override
  String get offlineAvailable => 'Available offline';

  @override
  String get offlineUpdateAvailable => 'Update available';

  @override
  String get offlineServerCopyMissing => 'Server copy missing';

  @override
  String get offlineStorageUnavailable => 'SD card unavailable';

  @override
  String get downloadAlbumForOffline => 'Download album for offline';

  @override
  String get downloadPlaylistForOffline => 'Download playlist for offline';

  @override
  String get removeAlbumDownloads => 'Remove album downloads';

  @override
  String get removePlaylistDownloads => 'Remove playlist downloads';

  @override
  String get downloadInProgress => 'Downloading offline copy';

  @override
  String get librarySourceDownloaded => 'Downloaded';

  @override
  String get internalStorage => 'Internal storage';

  @override
  String get sdCardStorage => 'SD card';

  @override
  String get upnpResourceUnavailable => 'UPnP resource unavailable';

  @override
  String get saveLocalCopy => 'Save local copy';

  @override
  String get reloadFromServer => 'Reload from server';

  @override
  String get reloadedPlaylistFromServer => 'Reloaded playlist from server.';

  @override
  String get couldNotReloadPlaylist => 'Could not reload the playlist.';

  @override
  String get playlistSavedLocally => 'Saved a local copy in your playlists.';

  @override
  String get playlistChangedReorder =>
      'The playlist changed on the server. Reorder was not saved.';

  @override
  String get playlistChangedRemove =>
      'The playlist changed on the server. The song was not removed.';

  @override
  String get couldNotReorderPlaylist => 'Could not reorder the playlist.';

  @override
  String get couldNotRemoveSong => 'Could not remove the song.';

  @override
  String get couldNotDeletePlaylist => 'Could not delete the playlist.';

  @override
  String get downloadCompleteTitle => 'Download complete';

  @override
  String downloadCompleteBody(String title) {
    return '$title is available offline';
  }

  @override
  String get downloadsCompleteTitle => 'Downloads complete';

  @override
  String downloadsCompleteBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks are available offline',
      one: '$count track is available offline',
    );
    return '$_temp0';
  }

  @override
  String get downloadsFinishedTitle => 'Downloads finished';

  @override
  String downloadsFinishedBody(int completed, int failed) {
    return '$completed downloaded, $failed failed';
  }

  @override
  String get restoreFolderAccess => 'Restore folder access';

  @override
  String scanMetadataProgress(int processed, int total) {
    return '$processed of $total metadata files';
  }

  @override
  String scanCueTracksFound(int count) {
    return '$count CUE tracks';
  }

  @override
  String get networkAutoSync => 'Automatic sync';

  @override
  String get networkAutoSyncSubtitle =>
      'Refresh this server\'s library in the background on a schedule.';

  @override
  String get networkAutoSyncRequiresSync =>
      'Run a library sync once before enabling automatic sync.';

  @override
  String get networkAutoSyncFrequency => 'Frequency';

  @override
  String networkAutoSyncEveryHours(int hours) {
    return 'Every $hours hours';
  }

  @override
  String get networkAutoSyncWifiOnly => 'Wi-Fi or Ethernet only';

  @override
  String get networkAutoSyncWifiOnlySubtitle =>
      'Skip mobile data, VPN and unknown connections.';

  @override
  String get networkAutoSyncChargingOnly => 'Only while charging';

  @override
  String get networkAutoSyncChargingOnlySubtitle =>
      'Wait until the phone is charging.';

  @override
  String get networkAutoSyncLastSuccess => 'Last successful library sync';

  @override
  String get networkAutoSyncNextEligible => 'Next eligible sync';

  @override
  String get networkAutoSyncWaiting => 'Waiting';

  @override
  String get networkAutoSyncWaitingOffline => 'Waiting for a connection';

  @override
  String get networkAutoSyncWaitingWifi => 'Waiting for Wi-Fi or Ethernet';

  @override
  String get networkAutoSyncWaitingCharging => 'Waiting for charging';

  @override
  String get networkAutoSyncWaitingSuspended => 'Automatic sync is paused';

  @override
  String get networkAutoSyncWaitingPendingScope =>
      'Waiting until you review the selected sync scope';

  @override
  String get networkAutoSyncWaitingNotDue => 'Waiting for the next interval';

  @override
  String get networkAutoSyncPausedAuth =>
      'Paused because sign-in failed. Update credentials, then resume.';

  @override
  String get networkAutoSyncPausedEmpty =>
      'Paused because the server returned an empty library. Check the server, then resume.';

  @override
  String get networkAutoSyncResume => 'Resume automatic sync';

  @override
  String get networkAutoSyncAndroidNote =>
      'Android may delay background syncs while the phone is in Doze mode, low on battery or when Flick is force-stopped. Successful scheduled syncs stay quiet.';

  @override
  String get networkAutoSyncSaveFailed =>
      'Could not save automatic sync settings.';

  @override
  String get networkSyncTriggerManual => 'Manual';

  @override
  String get networkSyncTriggerScheduled => 'Scheduled';

  @override
  String get networkSyncTriggerRetry => 'Retry';

  @override
  String get networkSyncTriggerSyncAll => 'Sync all';

  @override
  String get networkSyncTriggerScopeChange => 'Scope change';

  @override
  String get networkSyncReconciliationAuthoritative => 'Full inventory';

  @override
  String get networkSyncReconciliationDelta => 'Changed items';

  @override
  String get networkSyncReconciliationUnchanged => 'No track changes';

  @override
  String get networkSyncHistory => 'Sync history';

  @override
  String get networkSyncHistorySubtitle => 'Recent manual and scheduled runs';

  @override
  String get networkSyncHistoryEmpty => 'No sync runs recorded yet';

  @override
  String get networkSyncHistoryViewAll => 'View all';

  @override
  String get networkSyncHistoryClear => 'Clear history';

  @override
  String get networkSyncHistoryClearConfirm =>
      'Remove all sync history for this server? Current library and downloads are kept.';

  @override
  String get networkSyncHistoryCleared => 'Sync history cleared';

  @override
  String get networkSyncHistoryCounters => 'Changes';

  @override
  String networkSyncHistoryChanges(int added, int updated, int removed) {
    return '$added added · $updated updated · $removed removed';
  }

  @override
  String networkSyncHistoryRetries(int count) {
    return '$count retries';
  }

  @override
  String get networkSyncHistoryDuration => 'Duration';

  @override
  String networkSyncHistoryDurationValue(int seconds) {
    return '${seconds}s';
  }

  @override
  String get networkSyncHistoryCommitted => 'Library updated';

  @override
  String get networkSyncHistoryNotCommitted => 'Library unchanged';

  @override
  String networkSyncHistoryRunTitle(int generation) {
    return 'Sync run #$generation';
  }

  @override
  String get networkSyncHistoryRequestedMode => 'Requested mode';

  @override
  String get networkSyncHistoryEffectiveMode => 'Applied mode';

  @override
  String get networkSyncHistoryReconciliation => 'Reconciliation';

  @override
  String get networkSyncHistoryProtocol => 'Protocol';

  @override
  String get networkSyncHistoryTrigger => 'Trigger';

  @override
  String get networkSyncHistoryFinishedAt => 'Finished';

  @override
  String get networkSyncActionUpdateCredentials => 'Update credentials';

  @override
  String get networkSyncActionTestConnection => 'Test connection';

  @override
  String get networkSyncActionCheckAccess => 'Check server access';

  @override
  String get networkSyncActionRunDiagnostics => 'Run diagnostics';

  @override
  String get networkSyncActionManageStorage => 'Manage storage';

  @override
  String get networkSyncActionRetrySync => 'Retry sync';

  @override
  String get networkSyncActionReviewLibrary => 'Review library';

  @override
  String get networkSyncCredentialsUpdatedMessage =>
      'Credentials updated. Retry the sync now, or resume automatic sync if it was paused.';

  @override
  String get networkStorageReserveNote =>
      'Flick keeps 512 MiB free on the download volume so playback and system updates do not fail.';

  @override
  String get networkStorageCacheNote =>
      'Clearing temporary cache frees space and keeps permanent offline downloads.';

  @override
  String networkStorageUnavailableFiles(int count) {
    return '$count downloaded files are unavailable because their storage volume is offline.';
  }

  @override
  String get networkStorageSourceMissingHint =>
      'The server no longer has these tracks. Review them to remove stale downloads.';

  @override
  String get networkStorageUpdateAvailableHint =>
      'Newer copies are available on the server. Refresh downloads to update them.';

  @override
  String get networkStorageRefreshDownloads => 'Refresh available updates';

  @override
  String get networkStorageNoVolume =>
      'Download storage is unavailable. Connect the SD card or choose another location.';

  @override
  String get networkStorageWaitingJobs =>
      'Some downloads are waiting for storage or Wi-Fi.';

  @override
  String get networkStorageChangeLocationNote =>
      'Changing location affects new downloads only; existing downloads stay where they are.';

  @override
  String get networkStorageFlaggedDownloads => 'Downloads needing attention';

  @override
  String offlineDownloadedOfTotal(int downloaded, int total) {
    return '$downloaded of $total downloaded';
  }

  @override
  String get matchSource => 'Match source';

  @override
  String get matchSourceFormatDescription =>
      'Keep the song\'s own sample rate and bit depth when the DAC supports it';

  @override
  String get usbDacChooseOutputTitle => 'USB DAC connected';

  @override
  String usbDacChooseOutputMessage(String device) {
    return 'How should Flick play through $device?';
  }

  @override
  String get usbDacAndroidShared => 'Android audio (shared mixer)';

  @override
  String get usbDacAndroidSharedSubtitle =>
      'Uses Android\'s USB audio path and system volume.';

  @override
  String get usbDacDirectDsp => 'Direct USB with DSP';

  @override
  String get usbDacDirectDspSubtitle =>
      'Flick controls the DAC directly with EQ, DSP, and software volume. Bit-perfect is off.';

  @override
  String get usbDacDirectBitPerfect => 'Direct USB bit-perfect';

  @override
  String get usbDacDirectBitPerfectSubtitle =>
      'Bypasses Android mixing and DSP for the cleanest path.';

  @override
  String get usbDacDirectVolumeOnly => 'Direct USB — Volume only';

  @override
  String get usbDacDirectVolumeOnlySubtitle =>
      'Keeps the source sample rate when supported, bypasses Android mixing and effects, and enables volume control. Bit-perfect is off.';

  @override
  String get disabledInVolumeOnlyUsbDac =>
      'Disabled in Volume only mode (source rate is preserved)';

  @override
  String get enableSoftwareVolume => 'Enable software volume';

  @override
  String get enableSoftwareVolumeTitle => 'Use software volume?';

  @override
  String get enableSoftwareVolumeMessage =>
      'Volume only turns off Bit Perfect and applies software attenuation, which changes the audio samples. Flick keeps the source sample rate when your DAC supports it.';

  @override
  String get sourceFormat => 'Source format';

  @override
  String get requestedOutputFormat => 'Requested format';

  @override
  String get negotiatedUsbFormat => 'Negotiated USB format';

  @override
  String get usbOutputFormatStrategy => 'Output format strategy';

  @override
  String get resamplingActiveLabel => 'Resampling active';

  @override
  String get resamplingInactiveLabel => 'No resampling';

  @override
  String get dspProcessingActive => 'DSP processing active';

  @override
  String get bitPerfectProcessingBypassed => 'Bit-perfect path · DSP bypassed';

  @override
  String usbDacOutputModeApplied(String mode, String device) {
    return '$mode enabled for $device.';
  }

  @override
  String usbDacOutputModeFailed(String mode, String device) {
    return 'Could not switch $device to $mode. Check the USB diagnostics.';
  }

  @override
  String get buildFlavorCanary => 'nightly — test build';

  @override
  String get canaryUpdateAvailable => 'Nightly Update Available';

  @override
  String get canaryUpdateSubtitle =>
      'A new nightly build is available for testing.';

  @override
  String get downloadCanaryUpdate => 'Download Nightly';

  @override
  String get getCanaryUpdate => 'Get the latest nightly build from GitHub.';

  @override
  String get flickChecksCanaryChannelFor =>
      'Flick checks the nightly release on GitHub whenever you are online';

  @override
  String get canaryUpdateDownloading => 'Downloading nightly update…';

  @override
  String canaryUpdateDownloadingPercent(int percent) {
    return 'Downloading nightly update… $percent%';
  }

  @override
  String get canaryUpdateVerifying => 'Verifying nightly update…';

  @override
  String get canaryUpdateVerificationFailed =>
      'The downloaded update could not be verified.';

  @override
  String get canaryUpdatePermissionRequired =>
      'Allow installs for Flick Nightly, then return to Flick to continue.';

  @override
  String get canaryUpdateAllowInstalls => 'Allow installs';

  @override
  String get canaryUpdateInstalling =>
      'Confirm the update in the system installer.';

  @override
  String get canaryUpdateFailed => 'Could not install the nightly update.';

  @override
  String get canaryUpdateCanceled => 'Nightly update canceled.';

  @override
  String get canaryUpdateInstalled => 'Nightly update installed.';

  @override
  String get reduceVolumeOnStartup => 'Reduce volume on startup';

  @override
  String get reduceVolumeOnStartupSubtitle =>
      'Lower playback to a safe level when Flick opens with headphones connected. New connections are always lowered.';

  @override
  String get scrobbleToLastFm => 'Scrobble to Last.fm';

  @override
  String get scrobbleToLastFmSubtitle =>
      'Only send plays while connected and this is on. Turning it off discards unsent scrobbles.';

  @override
  String get scrobbleToListenBrainz => 'Scrobble to ListenBrainz';

  @override
  String get scrobbleToListenBrainzSubtitle =>
      'Only send listens while connected and this is on. Turning it off discards unsent listens.';

  @override
  String get scrobblingPaused => 'Scrobbling is paused';

  @override
  String get autoeqProviderOpra => 'OPRA';

  @override
  String get autoeqProviderSquiglink => 'Squiglink';

  @override
  String autoeqOnlinePartialFailure(Object arg1) {
    return 'Some online providers failed: $arg1';
  }

  @override
  String autoeqSquiglinkMeasurements(Object arg1) {
    return '$arg1 Squiglink measurements. Pick one to fit EQ.';
  }

  @override
  String get autoeqFitSheetTitle => 'Fit EQ from measurement';

  @override
  String get autoeqFlatTarget => 'Flat target';

  @override
  String get autoeqImportTarget => 'Import target';

  @override
  String get autoeqFitAction => 'Fit EQ';

  @override
  String get autoeqFitting => 'Fitting...';

  @override
  String autoeqFitResult(Object arg1, Object arg2, Object arg3) {
    return '$arg1 bands · residual $arg2 dB RMS · preamp $arg3 dB';
  }

  @override
  String get autoeqFitFailed => 'Could not fit this measurement.';

  @override
  String get autoeqTargetImportFailed => 'Could not read that target curve.';

  @override
  String autoeqMeasurementAttribution(Object arg1, Object arg2) {
    return 'Measurement by $arg1 via $arg2. Preset generated on this device.';
  }

  @override
  String get autoeqOpraAttribution =>
      'OPRA presets by their credited creators via OPRA (Open Profiles for Revealing Audio). OPRA data is licensed CC BY-SA 4.0.';

  @override
  String get autoeqOpraOpenProject => 'Open OPRA project';

  @override
  String get couldNotEmbedArtwork =>
      'Could not embed artwork in the audio file.';

  @override
  String couldNotEmbedArtworkWithReason(String error) {
    return 'Could not embed artwork: $error';
  }

  @override
  String get couldNotRestoreOriginalAudioFile =>
      'Could not restore the original audio file. The file may be damaged.';

  @override
  String get couldNotVerifyEmbeddedArtwork =>
      'Could not verify the embedded artwork; the original file was restored.';

  @override
  String get fileChangedWhileEmbeddingArtwork =>
      'The audio file changed while embedding artwork. Try again.';

  @override
  String get onlyLocalSongsCanEmbedArtwork =>
      'Only local songs can have artwork embedded.';

  @override
  String get onlyFlacAndMp3SupportArtworkEmbedding =>
      'Embedding artwork is currently supported for FLAC and MP3 files only.';

  @override
  String get embedInAudioFile => 'Embed in audio file';

  @override
  String get embedArtworkOnlySong => 'Embedding affects only this song.';

  @override
  String get embedArtworkOnlineUnavailable =>
      'Online artwork can\'t be embedded. Pick a local JPEG or PNG you own or have permission to use.';

  @override
  String get embedArtworkConfirmTitle => 'Embed artwork in this file?';

  @override
  String get embedArtworkConfirmBody =>
      'Flick will replace the front cover embedded in this audio file. Other tags, pictures, and the audio data are preserved. The original file is restored if the write fails.';

  @override
  String get embedArtworkRightsConfirmation =>
      'I own this image or have permission to use it.';

  @override
  String get embedArtworkConfirmButton => 'Embed';

  @override
  String embeddedArtworkFor(String title) {
    return 'Embedded artwork in $title';
  }

  @override
  String get gridColumns => 'Grid columns';

  @override
  String get gridColumnsAutomaticHint => 'Fits the screen width';

  @override
  String albumGridColumnsValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count columns',
      one: '1 column',
    );
    return '$_temp0';
  }

  @override
  String get songViewGrid => 'Song View: Grid';

  @override
  String get useTheGridSongsBrowser => 'Use the grid songs browser';
}
