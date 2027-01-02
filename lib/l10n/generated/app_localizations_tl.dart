// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tagalog (`tl`).
class AppLocalizationsTl extends AppLocalizations {
  AppLocalizationsTl([String locale = 'tl']) : super(locale);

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
      'Smooth na full-screen visualizer lang sa purong itim sa ibabaw ng lock screen. AOD-style, hindi system AOD. Naka-lock pa rin ang device. Hindi ito kusang bubukas.';

  @override
  String get lockScreenVisualizerOpen => 'Open visualizer screen';

  @override
  String get lockScreenVisualizerInstructions =>
      'Buksan dito, saka i-lock at gisingin ang phone. Susundin ang visualizer style, colors, frequency at movement mo. I-tap o mag-Back para isara. Normal pa rin ang screen timeout; walang animation sa system AOD.';

  @override
  String get lockScreenVisualizerHint =>
      'I-tap o mag-Back para isara. Naka-lock pa rin ang device. Walang animation sa system AOD.';

  @override
  String get lockScreenVisualizerNoTrack =>
      'Mag-play ng kanta sa Flick para makita ang spectrum.';

  @override
  String get lockScreenVisualizerPaused => 'Naka-pause ang playback';

  @override
  String get lockScreenVisualizerOpenFailed =>
      'Hindi mabuksan. Panatilihing naka-unlock ang Flick, gamitin ang Standard (just_audio) o Flick\'s High Quality Engine PCM, at payagan ang microphone access kung hiniling.';

  @override
  String get lockScreenVisualizerSimulatedTitle =>
      'Simulated AOD (experimental)';

  @override
  String get lockScreenVisualizerSimulatedDescription =>
      'Binubuhay ang display kapag ni-lock mo habang tumutugtog ang kanta at ipinapakita ang parehong visualizer. Hindi ito system AOD: nananatiling bukas ang screen, mas malakas sa battery, at kailangan ang Display over other apps. Humihinto pagkalipas ng 30 minuto o kapag low battery.';

  @override
  String get lockScreenVisualizerSimulatedPermission =>
      'Payagan ang Display over other apps sa system settings para magamit ang Simulated AOD.';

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
      'Opsyonal ang equalizer at iba pang DSP tool. Binabago ng processing ang signal at nilalaktawan ito sa bit-perfect mode. Tuklasin ang mga control nang hindi nagbubukas ng kahit ano, at iayon sa gusto.';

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
  String get filipinoDonationNote =>
      'Donations will help me a lot! Hehehe. Sana masarap ulam mo lagi!';

  @override
  String get playingLabel => 'Tumutugtog';

  @override
  String get aDraggableOverlayShowsWhileUsing =>
      'May naigagalaw na overlay habang gumagamit ng ibang app';

  @override
  String get aLittleRecordOfWhatStayed =>
      'Munting tala ng mga paulit-ulit mong pinakinggan.';

  @override
  String get aNewerFlickBuildIsOn =>
      'May mas bagong bersiyon ng Flick sa Play Store.';

  @override
  String get aPlaylistWithThisNameAlready =>
      'May talaan ng kanta na may ganitong pangalan';

  @override
  String get aPremiumMusicPlayerWithCustom =>
      'De-kalidad na music player na may pasadyang UAC 2.0 at Rust para sa napakagandang tunog.';

  @override
  String get aSmoothContinuousWaveAcrossFrequencies =>
      'Makinis at tuloy-tuloy na alon sa iba\'t ibang frequency';

  @override
  String get aSongWithALongTitle =>
      'Kantang may mahabang pamagat para sa paunang tingin';

  @override
  String get aSwipeGestureWhenConfigured =>
      'Kung visualizer ang naka-set na swipe action mo, isang swipe lang sa mini player para i-on o i-off ito doon mismo.';

  @override
  String get aTighterMixOfFavoritesAnd =>
      'Mas piling halo ng mga paborito at kantang lagi mong binabalikan.';

  @override
  String get aWeekAndCountingYourDedication =>
      'Isang linggo na at tuloy pa — kitang-kita ang iyong tiyaga.';

  @override
  String get aaudio => 'AAudio';

  @override
  String get aaudioAndroid81 => 'AAudio (Android 8.1+)';

  @override
  String get aaudioWithOpenslEsFallbackDefault =>
      'AAudio na may OpenSL ES bilang pamalit (default)';

  @override
  String get about => 'Tungkol';

  @override
  String get aboutFlickPlayer => 'Tungkol sa Flick Player';

  @override
  String get aboutThisAlbum => 'Tungkol sa album na ito';

  @override
  String get aboutThem => 'Tungkol sa kanila';

  @override
  String get absoluteVolumeSync => 'Pagsabay ng absolute volume';

  @override
  String get accentColor => 'Kulay ng diin';

  @override
  String get accuraterip => 'AccurateRip';

  @override
  String achieved(Object arg1) {
    return 'Nakamit noong $arg1';
  }

  @override
  String get achievementUnlocked => 'NAKAMIT NA TAGUMPAY';

  @override
  String get activateFallback => 'Gamitin ang pamalit';

  @override
  String get active => 'Aktibo';

  @override
  String activeBands(Object activeCount) {
    return '$activeCount aktibong band';
  }

  @override
  String get activeDays => 'Mga araw na aktibo';

  @override
  String get activeQueue => 'Aktibong pila';

  @override
  String get adaptive => 'Umaangkop';

  @override
  String get add => 'Idagdag';

  @override
  String get addANextTrackButton =>
      'Magdagdag ng pindutan para sa susunod na kanta';

  @override
  String get addAPreviousTrackButton =>
      'Magdagdag ng pindutan para sa nakaraang kanta';

  @override
  String get addAtLeastOneLyricLine =>
      'Magdagdag muna ng kahit isang linya ng lirika.';

  @override
  String get addDescription => 'Magdagdag ng paglalarawan';

  @override
  String get addDescription2 => 'Magdagdag ng paglalarawan';

  @override
  String get addMusicFolder => 'Magdagdag ng folder ng musika';

  @override
  String get addMusicFoldersInSettings =>
      'Magdagdag ng mga folder ng musika sa Mga pagsasaayos';

  @override
  String get addMusicWithAlbumTagsTo =>
      'Magdagdag ng musikang may album tag para makita rito';

  @override
  String get addMusicWithArtistTagsTo =>
      'Magdagdag ng musikang may tag ng kumanta para makita rito';

  @override
  String get addServer => 'Magdagdag ng server';

  @override
  String get addSongsFromThePlayerMenu =>
      'Magdagdag ng mga kanta mula sa menu ng player';

  @override
  String get addSongsFromThePlayerOr =>
      'Magdagdag ng mga kanta mula sa player o menu ng mga aksiyon sa kanta.';

  @override
  String addSongsToPlaylist(Object arg1) {
    return 'Idagdag ang $arg1 kanta sa talaan';
  }

  @override
  String addSongsToPlaylist2(Object arg1) {
    return 'Idagdag ang $arg1 kanta sa talaan';
  }

  @override
  String get addTheSearchTabVia =>
      'Wala pang Search tab? Long-press sa nav bar, tapos buksan ang Bottom Bar Settings para idagdag ito.';

  @override
  String get addToFavorites => 'Idagdag sa mga paborito';

  @override
  String get addToFavorites2 => 'Idagdag sa mga paborito';

  @override
  String get addToPlaylist => 'Idagdag sa talaan ng kanta';

  @override
  String get addToPlaylist2 => 'Idagdag sa talaan ng kanta';

  @override
  String get addToQueue => 'Idagdag sa pila';

  @override
  String get addToQueue2 => 'Idagdag sa pila';

  @override
  String addedSongsTo(Object arg1, Object arg2) {
    return 'Naidagdag ang $arg1 kanta sa \"$arg2\"';
  }

  @override
  String addedSongsTo2(Object arg1, Object playlistName) {
    return 'Naidagdag ang $arg1 kanta sa $playlistName';
  }

  @override
  String addedSongsToFavorites(Object arg1) {
    return 'Naidagdag ang $arg1 kanta sa mga paborito';
  }

  @override
  String addedSongsToFavorites3(Object arg1) {
    return 'Naidagdag ang $arg1 kanta sa mga paborito';
  }

  @override
  String addedTo(Object arg1) {
    return 'Naidagdag sa $arg1';
  }

  @override
  String addedTo2(Object arg1) {
    return 'Naidagdag sa \"$arg1\"';
  }

  @override
  String get addedToFavorites => 'Goods, na sa favorites mo na.';

  @override
  String addedToFavorites2(Object arg1) {
    return 'Naidagdag ang \"$arg1\" sa mga paborito';
  }

  @override
  String get addingFavorites => 'Pagdaragdag ng mga paborito';

  @override
  String get addingTheWidget => 'Pagdaragdag ng widget';

  @override
  String get addsPreDriveAndCatchesPeaks =>
      'Nagdaragdag ng pre-drive at nililimitahan ang mga peak sa huling output ceiling.';

  @override
  String get adjustAudioFrequencies =>
      'Iayon ang tunog sa iyong mga headphones, pandinig, at gusto';

  @override
  String get adjustPlaybackSpeed05x =>
      'Mas mabagal o mas mabilis? Sa speed control mo i-adjust ang playback mula 0.5x hanggang 2x. Hindi magbabago ang pitch.';

  @override
  String get adjustSpacingBetweenButtons =>
      'Ayusin ang pagitan ng mga pindutan';

  @override
  String get adjustTheMiniPlayerSurface => 'Ayusin ang hitsura ng mini player';

  @override
  String get adjustTheSizeOfTheBottom => 'Ayusin ang laki ng bar sa ibaba';

  @override
  String get adjustTheSizeOfTheIcons => 'Ayusin ang laki ng mga icon';

  @override
  String get adjustTheWidthOfTheBottom =>
      'Iurong ang bar mula sa karaniwang gilid';

  @override
  String get advanceToARandomCategory => 'Lumipat sa sapalarang kategorya';

  @override
  String get advanceToTheNextCategoryAlphabetically =>
      'Lumipat sa susunod na kategorya ayon sa alpabeto';

  @override
  String get advanceToTheNextMostRecently =>
      'Lumipat sa susunod na pinakabagong idinagdag na kategorya';

  @override
  String get advanced => 'Mas masinsin';

  @override
  String get advancedMode => 'Mas masinsing mode';

  @override
  String get afterHours => 'Pagkatapos ng oras';

  @override
  String get afterScanningMatchFilesWithMissing =>
      'Pagkatapos mag-scan, itugma sa Apple Music ang mga file na kulang sa tag. Tanging mga tiyak na tugma ang awtomatikong ilalapat.';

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
  String get albumArt => 'Larawan ng album';

  @override
  String get albumArt2 => 'Larawan ng album';

  @override
  String get albumArtImport => 'Pag-import ng larawan ng album';

  @override
  String get albumArtist => 'Kumanta sa album';

  @override
  String get albumArtists => 'Mga kumanta sa album';

  @override
  String get albumArtwork => 'Larawan ng album';

  @override
  String get albumColors => 'Mga kulay ng album';

  @override
  String get albumComplete => 'Kumpleto ang album (ayon sa tags)';

  @override
  String get albumCompleteExplanation =>
      'Nasa library mo ang lahat ng inaasahang track at disc, ayon sa mga naka-embed na tag.';

  @override
  String get albumCompleteShort => 'Kumpleto';

  @override
  String get albumCompleteTitle => 'Kumpleto ang album';

  @override
  String get albumCompleteVerificationNote =>
      'Batay ito sa tags ng mga file, hindi sa isang online na tracklist.';

  @override
  String get albumCompletenessUnknown =>
      'Hindi matukoy kung kumpleto ang album mula sa mga tag ng kanta.';

  @override
  String get albumCount => 'Bilang ng album';

  @override
  String get albumDetail => 'Detalye ng album';

  @override
  String get albumIncompleteShort => 'Hindi kumpleto';

  @override
  String get albumLimit => 'LIMITASYON NG ALBUM';

  @override
  String albumMissingDiscNumbers(String numbers) {
    return 'Kulang na disc number: $numbers';
  }

  @override
  String albumMissingDiscs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Kulang ang $count disc',
      one: 'Kulang ang $count disc',
    );
    return '$_temp0';
  }

  @override
  String albumMissingPositions(String positions) {
    return 'Kulang na posisyon (disc:track): $positions';
  }

  @override
  String albumMissingTrackNumbers(String numbers) {
    return 'Kulang na track number: $numbers';
  }

  @override
  String albumMissingTracks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Kulang ang $count kanta',
      one: 'Kulang ang $count kanta',
    );
    return '$_temp0';
  }

  @override
  String get albumName => 'Pangalan ng album';

  @override
  String get albumOptions => 'Mga opsiyon sa album';

  @override
  String get albums => 'Mga album';

  @override
  String albums2(Object arg1) {
    return '$arg1 album';
  }

  @override
  String albums3(Object _totalAlbums) {
    return '$_totalAlbums album';
  }

  @override
  String get albumsAppearAsAGrid =>
      'Cover art ang makikita mo sa Albums grid. I-tap ang album na gusto mo para makita ang details at buong tracklist nito.';

  @override
  String get albumsShownPerPage => 'Mga album na ipinapakita bawat pahina';

  @override
  String albumsSongs(Object arg1, Object arg2) {
    return '$arg1 album • $arg2 kanta';
  }

  @override
  String get alignLyricTextToTheCenter => 'Ihanay sa gitna ang lirika';

  @override
  String get alignLyricTextToTheLeft => 'Ihanay sa kaliwa ang lirika';

  @override
  String get alignLyricTextToTheRight => 'Ihanay sa kanan ang lirika';

  @override
  String get all => 'Lahat';

  @override
  String get allArtists => 'Lahat ng kumanta';

  @override
  String get allClearNoDuplicates => 'Ayos na — walang magkakapareho';

  @override
  String get allDataIsStoredLocallyOn =>
      'Nakaimbak nang lokal sa iyong aparato ang metadata ng library, kasaysayan ng pakikinig, mga playlist, preset ng equalizer, at mga kagustuhan sa app. Ang mga kredensiyal para sa Last.fm, ListenBrainz, at mga network music source ay nakaimbak sa secure storage na sinusuportahan ng Android Keystore. Hindi kailanman iniimbak ang password sa Last.fm. Umaalis lamang ang datos sa iyong aparato kapag nag-enable ka ng integrasyon.';

  @override
  String get allFavoritedTracksInOne =>
      'Lahat ng ni-heart mo, nandito na sa Favorites. Dito ka puwedeng mag-play, mag-shuffle, o mag-ayos ng favorites mo.';

  @override
  String get allFolders => 'Lahat ng folder';

  @override
  String get allFormats => 'Lahat ng format';

  @override
  String get allFrequenciesEqually => 'Pantay sa lahat ng frequency';

  @override
  String get allPass => 'All Pass';

  @override
  String get allResultsAreHiddenByActive =>
      'Nakatago ang lahat ng resulta dahil sa mga aktibong filter.';

  @override
  String get allSongs => 'Lahat ng kanta';

  @override
  String get allWordsStamped => 'Nalagyan na ng oras ang lahat ng salita';

  @override
  String get allowFlickToRunWithoutAggressive =>
      'Payagang gumana ang Flick nang walang mahigpit na limitasyon sa background para magpatuloy ang pag-scan at iba pang tampok';

  @override
  String get allowed => 'Pinapayagan';

  @override
  String get alphabetical => 'Ayon sa alpabeto';

  @override
  String get alphabeticalIndexRailOnTheSongs =>
      'Indeks ng alpabeto sa gilid ng pahina ng mga kanta';

  @override
  String get alsoRespectsYourSystemTextSize =>
      'Sinusunod din ang laki ng teksto ng sistema';

  @override
  String alt(Object arg1) {
    return 'Alt $arg1';
  }

  @override
  String get amber => 'Amber';

  @override
  String get analyzeLoudnessAndWriteReplaygainTags =>
      'Suriin ang lakas at isulat ang mga ReplayGain tag para sa lahat ng kanta';

  @override
  String get analyzingAudio => 'Sinusuri ang tunog';

  @override
  String get analyzingLoudness => 'Sinusuri ang lakas ng tunog';

  @override
  String get andArtwork => ' at larawan';

  @override
  String andMoreInRotation(Object arg1) {
    return '$arg1 at iba pang pinakikinggan';
  }

  @override
  String get android => 'Android';

  @override
  String get androidAudioApi => 'Android Audio API';

  @override
  String get androidBlockedWritingToThisFile =>
      'Hinarang ng Android ang pagsulat sa file na ito. Alisin at idagdag muli ang folder sa Mga pagsasaayos upang payagang baguhin ito, saka subukan muli.';

  @override
  String get androidDeveloperOptionsTheReliableWay =>
      'Android Developer Options — ang maaasahang paraan ng pagpapalit ng codec (gumagamit ang pagpilit sa app ng nakatagong system API na hinaharang sa stock Android)';

  @override
  String get androidDidNotReturnGalleryPath =>
      'Walang ibinalik na gallery path ang Android para sa na-save na larawan.';

  @override
  String get androidDockRoute => 'Ruta ng Android dock';

  @override
  String get androidManagedRustPlaybackPathUsing =>
      'Ruta ng pagpapatugtog sa Rust na pinamamahalaan ng Android gamit ang native na Oboe backend.';

  @override
  String get androidUsbRoute => 'Ruta ng Android USB';

  @override
  String get animatedAlbumArt => 'Gumagalaw na larawan ng album';

  @override
  String get animationStyle => 'Estilo ng galaw';

  @override
  String get animationStyleAndFrequencyFocus =>
      'Estilo ng galaw at pokus ng frequency';

  @override
  String get animations => 'Mga galaw';

  @override
  String get animationsAndHapticFeedback => 'Mga galaw at tugong panginginig';

  @override
  String get animationsAndHapticFeedbackToggles =>
      'Dito mo puwedeng i-on o i-off ang animations at haptic feedback, depende sa komportable sa iyo.';

  @override
  String get apiKey => 'API Key';

  @override
  String get appInfo => 'Impormasyon ng app';

  @override
  String get appTitle => 'Flick Player';

  @override
  String get appearance => 'Hitsura';

  @override
  String get appearsInTheOverflowMenu => 'Makikita sa menu ng iba pang opsiyon';

  @override
  String get appleMusicDataUnavailable =>
      'Hindi makuha ang datos ng Apple Music';

  @override
  String get appleMusicDataUpdated => 'Na-update ang datos ng Apple Music';

  @override
  String get appleMusicLookupFailedCheckYour =>
      'Hindi matagumpay ang paghahanap sa Apple Music. Suriin ang iyong koneksiyon.';

  @override
  String get appleMusicMotionArtOnAlbums =>
      'I-play ang mga animated na cover at magdagdag ng banayad na zoom at glow sa static na artwork';

  @override
  String appliedAutoeqFor(Object arg1) {
    return 'Nailapat ang AutoEQ para sa $arg1';
  }

  @override
  String get apply => 'Ilapat';

  @override
  String apply2(Object arg1) {
    return 'Ilapat ang $arg1';
  }

  @override
  String get applySelected => 'Ilapat ang pinili';

  @override
  String applyTo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kanta',
      one: '$count kanta',
    );
    return 'Ilapat sa $_temp0';
  }

  @override
  String get applyingNewAudioEngine => 'Inilalapat ang bagong audio engine…';

  @override
  String get apr => 'Abr';

  @override
  String get aptxAdaptive => 'aptX Adaptive';

  @override
  String get aptxHd => 'aptX HD';

  @override
  String get areYouSureYouWantTo =>
      'Sigurado ka bang buburahin ang talaan ng kantang ito?';

  @override
  String get areYouSureYouWantTo2 =>
      'Sigurado ka bang buburahin ang buong kasaysayan ng pakikinig? Hindi ito maibabalik.';

  @override
  String get areYouSureYouWantTo3 =>
      'Sigurado ka bang ire-reset ang lahat ng kagustuhan sa UAC2? Hindi ito maibabalik.';

  @override
  String get artResolution => 'Resolusyon ng larawan';

  @override
  String get artist => 'Kumanta';

  @override
  String get artistDetail => 'Detalye ng kumanta';

  @override
  String get artistIsNotAvailableForThis =>
      'Walang impormasyon ng kumanta para sa kantang ito';

  @override
  String get artistList => 'Listahan ng mga kumanta';

  @override
  String get artistName => 'Pangalan ng kumanta';

  @override
  String artistUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'kumanta',
      one: 'kumanta',
    );
    return '$_temp0';
  }

  @override
  String get artists => 'Mga kumanta';

  @override
  String artists2(Object arg1) {
    return '$arg1 kumanta';
  }

  @override
  String get artistsInRotation => 'Mga kumantang pinakikinggan';

  @override
  String get artwork => 'Larawan';

  @override
  String get artworkCacheLimit => 'Limitasyon ng Artwork Cache';

  @override
  String artworkCacheLimit2(Object size) {
    return 'Limitasyon ng artwork cache: $size';
  }

  @override
  String get artworkCacheLimitUnlimited =>
      'Walang limitasyon ang artwork cache';

  @override
  String artworkCachePartialClear(int count) {
    return 'Hindi matanggal ang $count artwork file';
  }

  @override
  String get artworkCacheSizeUnavailable => 'Hindi available ang laki';

  @override
  String get artworkLoading => 'Pag-load ng Artwork';

  @override
  String get artworkLoadingFullLibrary => 'Buong library';

  @override
  String get artworkLoadingFullLibrarySubtitle =>
      'I-preload ang lahat ng cover sa background sa loob ng limitasyon ng cache';

  @override
  String get artworkLoadingSmart => 'Matalino';

  @override
  String get artworkLoadingSmartSubtitle =>
      'I-load lamang ang mga cover para sa nakikita at tumutugtog na musika';

  @override
  String get clearCachedAlbumArtGeneric =>
      'Aalisin ang mga naka-cache na album art. Mananatili ang mga kanta at orihinal na artwork file.';

  @override
  String get artworkCacheCleared => 'Nabura ang cache ng larawan';

  @override
  String get artworkCard => 'Card ng larawan';

  @override
  String get fluidBackground => 'Fluid na background';

  @override
  String get fluidBackgroundSubtitle =>
      'Ginagamit ang fluid renderer ng Diffuse. I-install ang Diffuse para i-enable ito';

  @override
  String get getDiffuseForFluidBackgrounds =>
      'Kunin ang Diffuse para sa fluid backgrounds';

  @override
  String get diffuseInstallBody =>
      'Ang Diffuse ang nagre-render ng fluid na background. I-install ang Diffuse, pagkatapos piliin muli ang Fluid background.';

  @override
  String get getDiffuse => 'Kunin ang Diffuse';

  @override
  String get notNow => 'Mamaya na';

  @override
  String get installDiffuse => 'I-install ang Diffuse';

  @override
  String get installDiffuseSubtitle =>
      'Ina-unlock ang fluid renderer ng Diffuse para sa dalawang player layouts';

  @override
  String artworkLookupFailed(int status) {
    return 'Hindi mahanap ang larawan (HTTP $status).';
  }

  @override
  String get artworkLookupInvalidData =>
      'Hindi wastong datos ang ibinalik ng paghahanap ng larawan.';

  @override
  String get artworkLookupTemporarilyUnavailable =>
      'Pansamantalang hindi magamit ang paghahanap ng larawan.';

  @override
  String get artworkPlacement => 'Puwesto ng larawan';

  @override
  String get artworkPlacement2 => 'Puwesto ng larawan';

  @override
  String get artworkSize => 'Laki ng larawan';

  @override
  String get artworkSize2 => 'Laki ng larawan';

  @override
  String get asmrDreams => 'Mga panaginip ng ASMR';

  @override
  String atKhzBit(Object arg1, Object arg2) {
    return ' sa ${arg1}kHz/${arg2}bit';
  }

  @override
  String get atLeastOneVersionMustStay =>
      'Dapat may matirang kahit isang bersiyon.';

  @override
  String get attack => 'Attack';

  @override
  String get audio => 'Tunog';

  @override
  String get audioFocus => 'Pokus ng tunog';

  @override
  String get audioFormat => 'Format ng tunog';

  @override
  String get audioFormatIsDisabled => 'Naka-off ang format ng tunog';

  @override
  String get audioPathSummaryTitle => 'Ang audio path mo';

  @override
  String get audioPathProcessing => 'Processing';

  @override
  String get audioProcessingBypassed =>
      'Nilaktawan ang mga sinusuportahang processing';

  @override
  String get audioProcessingResampling => 'Aktibo ang resampling';

  @override
  String get audioProcessingDsdToPcm => 'Naka-convert ang DSD sa PCM';

  @override
  String get audioProcessingVolumeOnly => 'Volume lang';

  @override
  String get audioProcessingDspActive => 'Aktibo ang DSP';

  @override
  String get audioProcessingFallback => 'Aktibo ang fallback route';

  @override
  String get audioPathChecksBitPerfectOff => 'Naka-off ang Bit Perfect';

  @override
  String get passthroughDisabledBySelectedMode =>
      'Hindi pinagana ng napiling mode';

  @override
  String get audioPathExplanationVolumeOnly =>
      'Napili ang Volume lang mode para sa Direct USB. Nalaktawan ang DSP, ngunit sadyang hindi pinagana ang Bit Perfect.';

  @override
  String get audioPathExplanationDspActive =>
      'Aktibo ang DSP processing para sa Direct USB, kaya hindi available ang Bit Perfect.';

  @override
  String get audioProcessingNotReported => 'Hindi iniuulat ng route na ito';

  @override
  String get pcmConversion => 'PCM conversion';

  @override
  String get audioPathChecksIncomplete =>
      'Hindi kumpleto ang mga check ng pag-playback';

  @override
  String get dsdFallbackDopVerificationFailed =>
      'Hindi ma-verify ang DoP sa route na ito; nagpatuloy ang DSD bilang conversion sa PCM';

  @override
  String get dsdFallbackDopUnavailable =>
      'Hindi available ang DoP para sa route na ito; naka-convert ang DSD sa PCM';

  @override
  String get dsdFallbackNativeUnavailable =>
      'Hindi available ang native DSD para sa route na ito; gagamitin ang susunod na available na mode';

  @override
  String get dsdFallbackMultichannelFolddown =>
      'Naka-fold down ang multichannel DSD sa stereo PCM';

  @override
  String get audioPathExplanationDirectUsbPassed =>
      'Aktibo ang direktang USB playback. Saklaw ng mga nakapasang check ang configuration, format/clock lock, payload health, at transport continuity — hindi ang source-to-wire byte identity.';

  @override
  String get audioPathExplanationDirectUsbIncomplete =>
      'Nakapili ang direktang USB, pero hindi pa nakapasa ang lahat ng check sa pag-playback. Ipinapakita ng mga detalye sa ibaba ang naobserbahan.';

  @override
  String get audioPathExplanationResampling =>
      'Nire-resample ng route na ito ang track. Maaaring sinasadya ang resampling, pero hindi bit-perfect ang stream na ito.';

  @override
  String get audioPathExplanationDsdNative =>
      'Ipinapadala ang native DSD sa aktibong path. Hindi sinusukat ng mga nakapasang check ang source-to-wire byte identity.';

  @override
  String get audioPathExplanationDsdDop =>
      'Ipinapadala ang DSD bilang DSD over PCM (DoP). Hindi sinusukat ng mga nakapasang check ang source-to-wire byte identity.';

  @override
  String get audioPathExplanationDsdToPcm =>
      'Naka-convert ang DSD sa PCM para sa route na ito. Maaaring kailangan ito para sa multichannel o compatibility ng device.';

  @override
  String get audioPathExplanationFallback =>
      'Gumagamit ang Flick ng fallback na output path. Ipinapaliwanag ng mga detalye sa ibaba kung bakit.';

  @override
  String get audioPathExplanationManaged =>
      'Pamahalaan ng Android o ng device ang route na ito. Maaaring iulat ng Flick ang napiling configuration, pero hindi saklaw ng mga check na ito ang USB payload health o source-to-wire byte identity.';

  @override
  String get audioPathExplanationAndroidShared =>
      'Pamahalaan ng Android ang route na ito. Maaaring ilarawan ng Flick ang napiling configuration, pero hindi nito maobserbahan ang USB payload o ma-verify ang source-to-wire byte identity.';

  @override
  String get audioPathExplanationNoDiagnostics =>
      'Wala pang available na playback diagnostics. Mag-a-update ang summary na ito kapag nagsimula ang pag-playback.';

  @override
  String get audioPathChecksPassed => 'Nakapasa ang mga check';

  @override
  String get audioSignalPath => 'Daan ng signal ng tunog';

  @override
  String get audioTestingEquipment => 'Kagamitan sa pagsubok ng tunog';

  @override
  String get aug => 'Ago';

  @override
  String get auroraSounds => 'Mga tunog ng aurora';

  @override
  String get authenticationResponseMissingToken =>
      'Walang token sa tugon ng pagpapatunay';

  @override
  String get auto => 'Awtomatiko';

  @override
  String get autoAdvance => 'Awtomatikong paglipat';

  @override
  String get autoBeMsbDefaultOnlyChange =>
      'Awtomatiko — BE-MSB ang default; baguhin lamang kung sumasagitsit ang native DSD';

  @override
  String get autoBitPerfectForUsbDacs =>
      'Awtomatikong bit-perfect para sa mga USB DAC';

  @override
  String get autoCollapse => 'Awtomatikong pagtiklop';

  @override
  String get autoFill => 'Awtomatikong punan';

  @override
  String get autoFocusSearch => 'Awtomatikong ituon sa paghahanap';

  @override
  String get autoFullView => 'Awtomatikong buong tanaw';

  @override
  String get autoHideTimeout => 'Oras bago awtomatikong itago';

  @override
  String get autoIdentifyUntaggedAlbums =>
      'Awtomatikong kilalanin ang mga album na walang tag';

  @override
  String get autoNativeDsdOnDapsDop =>
      'Awtomatiko (inirerekomenda) — gumagamit ng native DSD, DoP, o PCM conversion batay sa suporta ng device';

  @override
  String get autoReconnect => 'Awtomatikong muling kumonekta';

  @override
  String get autoShowFullViewAfterInactivity =>
      'Awtomatikong buong tanaw kapag walang ginagawa';

  @override
  String get autoShowTheSpotifyStyleImmersive =>
      'Awtomatikong ipakita ang buong tanaw na istilong Spotify kapag walang ginagawa';

  @override
  String get autoU8ByteInterleavedRecommended =>
      'Awtomatiko — U8 byte-interleaved (inirerekomenda)';

  @override
  String get autoeqHeadphones => 'Mga headphone ng AutoEQ';

  @override
  String get autoeqHeadphones2 => 'Mga headphone ng AutoEQ';

  @override
  String get autoeqOnlineSearchFailed =>
      'Hindi ma-load ang online preset. Gumagana pa rin ang mga kasamang preset offline; tingnan ang model o koneksyon.';

  @override
  String get automatic => 'Awtomatiko';

  @override
  String get albumCompletenessBadge => 'Badge ng pagkakumpleto ng album';

  @override
  String get albumCompletenessBadgeDescription =>
      'Ipakita ang icon ng katayuan sa kanang ibabang sulok ng album art';

  @override
  String get automaticUpdateChecks => 'Awtomatikong pagsuri ng update';

  @override
  String get automaticallyOpenKeyboardWhenSwitchingTo =>
      'Awtomatikong buksan ang keyboard kapag lumipat sa paghahanap';

  @override
  String get autoplayOnQueueEnd => 'Awtomatikong patugtugin sa dulo ng pila';

  @override
  String get availableDevices => 'Mga magagamit na aparato';

  @override
  String b(Object arg1) {
    return 'B$arg1';
  }

  @override
  String get back => 'Bumalik';

  @override
  String get backOnline => 'Okay, connected ka na ulit!';

  @override
  String get backToLocker => 'Bumalik sa Latch';

  @override
  String get backToReplay => 'Bumalik sa Replay';

  @override
  String get backend => 'Backend';

  @override
  String get background => 'Likuran';

  @override
  String get blurGradient => 'Gradient ng blur';

  @override
  String get blurGradientHint =>
      'Ang blurred na artwork ay dahan-dahang lumalapit sa detalye ng kanta.';

  @override
  String get blackGradient => 'Black gradient';

  @override
  String get blackGradientHint =>
      'Malalim na black scrim para sa classic na itsura.';

  @override
  String get albumArtColorGradient => 'Kulay ng album art';

  @override
  String get albumArtColorGradientHint =>
      'Kulayan ang card gamit ang mga kulay mula sa cover.';

  @override
  String get cardBackground => 'Background ng card';

  @override
  String get colorGradient => 'Gradient ng kulay';

  @override
  String get backgroundOpacity => 'Pagkalabo ng likuran';

  @override
  String get backgroundPlaybackAnchor =>
      'Pangpanatili ng pagtugtog sa background';

  @override
  String get balance => 'Balanse';

  @override
  String balance2(Object arg1) {
    return 'Balanse $arg1';
  }

  @override
  String get balanceTempoDampFilterDelaysSize =>
      'Mga kontrol sa balanse, tempo, damp, filter, delay, laki, halo, at dagdag na lawak.';

  @override
  String get balancedQualityAndStability => 'Balanse ang bitrate (660 kbps)';

  @override
  String get band => 'Band';

  @override
  String get bandControls => 'Mga kontrol ng band';

  @override
  String get bandEditors => 'Mga pang-edit ng band';

  @override
  String get bandPass => 'Band Pass';

  @override
  String bandU2022(Object arg1, Object arg2) {
    return 'Band $arg1  •  $arg2';
  }

  @override
  String bands(Object arg1) {
    return '$arg1/31 band';
  }

  @override
  String bandsActive(Object activeCount, Object arg1) {
    return '$activeCount/$arg1 aktibong band';
  }

  @override
  String bandsAdjusted(Object adjustedBands) {
    return '$adjustedBands band ang naayos';
  }

  @override
  String bandsAdjusted2(Object adjustedCount, Object arg1) {
    return '$adjustedCount/$arg1 band ang naayos';
  }

  @override
  String bandsPreampDb(Object arg1, Object arg2, Object arg3) {
    return '$arg1 band · preamp $arg2 dB · $arg3';
  }

  @override
  String get barHeight => 'Taas ng bar';

  @override
  String get bars => 'Mga bar';

  @override
  String get baseAlbumArtSizeForEach =>
      'Batayang laki ng larawan ng album sa bawat card ng kanta';

  @override
  String get bass => 'Bass';

  @override
  String get bassMidTreble => 'Bass, Mid at Treble';

  @override
  String get bassTreble => 'Bass + Treble';

  @override
  String battery(Object battery) {
    return '$battery% baterya';
  }

  @override
  String get baybayinHeadings => 'Mga label sa Baybayin';

  @override
  String get baybayinHeadingsDescription =>
      'Eksperimento: piling pamagat, browse shortcut at navigation label lang ang nasa Baybayin. Latin pa rin ang babasahin ng screen reader.';

  @override
  String get baybayinPilotDescription =>
      'Halo ng Tagalog at English. Burador ng salin para sa pagsusuri.';

  @override
  String get beLsbBigEndianSubslotLsb =>
      'BE-LSB — big-endian subslot, LSB muna';

  @override
  String get beMsbBigEndianSubslotMsb =>
      'BE-MSB — big-endian subslot, MSB muna (default)';

  @override
  String get beMsbPackingTheDefaultWire =>
      'BE-MSB packing — ang default na ayos sa wire';

  @override
  String get besideTheSong => 'Katabi ng kanta';

  @override
  String get bigEndian32BitSubslotMsb =>
      'Big-endian 32-bit subslot, MSB-first na mga bit';

  @override
  String get bigEndianSubslotLsbFirstBit =>
      'Big-endian subslot, LSB-first (baligtad na bit)';

  @override
  String bit(Object depth) {
    return '${depth}bit';
  }

  @override
  String get bitDepth => 'Bit depth';

  @override
  String get bitDepth2 => 'Bit depth';

  @override
  String get bitDepths => 'Mga bit depth';

  @override
  String get bitPerfect => 'BIT-PERFECT';

  @override
  String get bitPerfectBadge => 'Bit-perfect';

  @override
  String get processedBadge => 'Naproseso';

  @override
  String get fileInfoLayout => 'Layout ng impormasyon ng file';

  @override
  String get fileInfoStacked => 'Naka-stack';

  @override
  String get fileInfoStackedFlipped => 'Naka-stack (baligtad)';

  @override
  String get fileInfoInline => 'Naka-inline';

  @override
  String get fileBadgeSize => 'Laki ng badge';

  @override
  String get formatBadge => 'Badge ng format';

  @override
  String get rateBadge => 'Badge ng rate';

  @override
  String get playbackStatusBadge => 'Katayuan ng playback';

  @override
  String get bitPerfect2 => 'Bit-perfect mode';

  @override
  String get bitPerfectCapsule => 'Bit-Perfect Capsule';

  @override
  String get bitPerfectDapInternal => 'Bit-perfect (loob ng DAP)';

  @override
  String get bitPerfectDapInternalDisabledSoftware =>
      'Naka-off ang Bit-perfect (DAP Internal) — aktibo ang processing ng Flick.';

  @override
  String get bitPerfectDapInternalEnabledAll =>
      'Naka-on ang Bit-perfect (DAP Internal) — nilalaktawan ang mga sinusuportahang processing.';

  @override
  String get bitPerfectEnabledParametricEqIs =>
      'Naka-on ang bit-perfect — nilalaktawan ang parametric EQ sa direktang USB path. I-restart ang app upang ilapat ang mga pagbabago sa pagtugtog.';

  @override
  String get bitPerfectUsbDac => 'Bit-perfect (USB DAC)';

  @override
  String get bitPerfectUsbDacCouldNot =>
      'Hindi ma-on ang bit-perfect (USB DAC). Suriin ang USB diagnostics para sa dahilan.';

  @override
  String bitPerfectUsbDacCouldNot2(Object arg1) {
    return 'Hindi ma-on ang bit-perfect (USB DAC) para sa $arg1. Suriin ang USB diagnostics.';
  }

  @override
  String bitPerfectUsbDacEnabledFor(Object arg1) {
    return 'Naka-on ang bit-perfect (USB DAC) para sa $arg1.';
  }

  @override
  String get bitPerfectVerified => 'Nakapasa ang mga check ng pag-playback';

  @override
  String get verificationStage => 'Yugto ng pagpapatunay';

  @override
  String get evidenceScope => 'Saklaw ng ebidensya';

  @override
  String get configurationPlusHealth => 'Configuration + kalusugan ng signal';

  @override
  String get configurationOnly => 'Configuration lang';

  @override
  String get sourceToWireIdentity =>
      'Pagkakakilanlan mula source hanggang wire';

  @override
  String get notMeasured => 'Hindi sinusukat';

  @override
  String get verificationStageIdle => 'Walang aktibidad';

  @override
  String get verificationStageNotEligible => 'Hindi karapat-dapat';

  @override
  String get verificationStageConfigured => 'Naka-configure';

  @override
  String get verificationStageFormatClockLocked =>
      'Naka-lock ang format at clock';

  @override
  String get verificationStagePayloadHealthy => 'Malusog ang payload';

  @override
  String get verificationStageTransportContinuous =>
      'Tuloy-tuloy ang transport';

  @override
  String get bitSubslotsLlRrPer => '16-bit subslot: LL|RR bawat frame';

  @override
  String get bitSubslotsLlllRrrrPer =>
      '32-bit subslot: LLLL|RRRR bawat frame (luma)';

  @override
  String get bitrateAdjustsToSignalQuality =>
      'Umaangkop ang bitrate sa kalidad ng signal';

  @override
  String get blocked => 'Hinarang';

  @override
  String get blue => 'Asul';

  @override
  String get bluetooth => 'Bluetooth';

  @override
  String get bluetoothCodecInfo => 'Impormasyon ng Bluetooth codec';

  @override
  String get bluetoothOutput => 'Bluetooth output';

  @override
  String get boldSaturatedColorsFromAlbumArt =>
      'Matitingkad na kulay mula sa larawan ng album.';

  @override
  String get boostBeyond100UpTo200 =>
      'Palakasin nang lampas 100% (hanggang 200%)';

  @override
  String get border => 'Gilid';

  @override
  String get bothBitPerfectOptionsAreOff =>
      'Parehong naka-off ang dalawang bit-perfect na opsiyon sa DAP na ito, kaya hindi magamit ang Standard (just_audio). Maaari pa ring gamitin ang Flick\'s High Quality Engine o Flick\'s Bit-Perfect Engine.';

  @override
  String get bottom => 'Ibaba';

  @override
  String get bottomBar => 'Bar sa ibaba';

  @override
  String get bottomBarAlwaysVisible => 'Laging ipakita ang bar sa ibaba';

  @override
  String get bottomBarWidth => 'Lapad ng bar sa ibaba';

  @override
  String get bouncy => 'Tumalbog';

  @override
  String get browseAllArtistsInYour =>
      'Dito mo makikita ang artists sa library mo. I-tap ang pangalan nila para silipin ang albums at tracks nila.';

  @override
  String get browseByArtworkOpenAnyAlbum =>
      'Mag-browse ayon sa larawan, buksan ang alinmang album, at dumiretso sa mga kanta.';

  @override
  String get browseByFolder => 'Tingnan ayon sa folder';

  @override
  String get browseMore => 'Tumingin pa';

  @override
  String get browseTheFullControlsGuide =>
      'Tingnan ang buong gabay sa mga kontrol';

  @override
  String get browseYourArtistLibrary =>
      'Tingnan ang iyong aklatan ng mga kumanta';

  @override
  String get browseYourArtistsExploreTheirDiscographies =>
      'Tingnan ang mga kumanta, tuklasin ang kanilang mga album, at patugtugin ang kanilang mga kanta.';

  @override
  String get browsingYourLibrary => 'Pag-browse sa iyong aklatan';

  @override
  String get buffer => 'Buffer';

  @override
  String build(Object kAppVersion, Object kAppBuild) {
    return '$kAppVersion (build $kAppBuild)';
  }

  @override
  String get buildFlavor => 'Uri ng build';

  @override
  String get buildFlavorFull => 'full — build para sa direktang pag-download';

  @override
  String get buildFlavorPlay => 'play — build para sa Google Play';

  @override
  String get buildingYourMusicHome => 'Inihahanda ang tahanan ng iyong musika';

  @override
  String get builtIn => 'Nakapaloob';

  @override
  String get buttonSpacing => 'Pagitan ng mga pindutan';

  @override
  String get buttons => 'Mga pindutan';

  @override
  String get buyMeACoffee => 'Buy Me a Coffee';

  @override
  String by(Object arg1, Object arg2) {
    return '\"$arg1\" ni $arg2';
  }

  @override
  String get bypassAllDspEqDynamicsCrossfade =>
      'Ipadala ang sinusuportahang audio sa native DAP internal path nang walang EQ, dynamics, crossfade, o speed processing ng Flick. I-off para magamit ang mga tool na ito. Ang pag-off sa Bit-perfect (USB DAC) ay nag-aalis din nito.';

  @override
  String get byteInterleavedLrlrStream => 'Byte-interleaved: LRLR stream';

  @override
  String get cacheWaveformsAndLoudnessForAll =>
      'I-cache ang waveform at lakas ng lahat ng kanta';

  @override
  String cachedAlbumArtWillBeRemoved(Object arg1) {
    return 'Buburahin ang naka-cache na larawan ng album ($arg1). Awtomatikong ilo-load muli ang mga larawan habang nagba-browse.';
  }

  @override
  String cachedWavConversionsWillBeRemoved(Object size) {
    return 'Buburahin ang mga naka-cache na WAV conversion ($size). Iko-convert muli ang mga file sa susunod na pagtugtog.';
  }

  @override
  String get calculatingSize => 'Kinakalkula ang laki...';

  @override
  String get calmFrequencies => 'Mga payapang frequency';

  @override
  String get camera => 'Kamera';

  @override
  String get cameraAccessIsNeededYouCan =>
      'Kailangan ng pahintulot sa kamera. Maaari itong i-on sa mga setting ng Android.';

  @override
  String get cameraAndPhotoLibraryAccessIs =>
      'Ginagamit lamang ang kamera at mga larawan para sa Flick Replay upang gumawa ng pasadyang likuran ng mga poster ng buod ng pakikinig. Gagamitin lamang ang mga larawan kapag hiniling mo at mananatili ang mga ito sa iyong aparato. Walang larawang ina-upload o ipinapadala.';

  @override
  String get cameraAndPhotos => 'Kamera at mga larawan';

  @override
  String get cancel => 'Kanselahin';

  @override
  String get capAt60hzBalancedSmoothnessAnd =>
      'Limitahan sa 60Hz — balanse sa kinis at baterya';

  @override
  String capMs(Object arg1) {
    return 'hanggang $arg1 ms';
  }

  @override
  String get capabilities => 'Mga kakayahan';

  @override
  String get capabilitiesNotAvailable => 'Hindi makuha ang mga kakayahan';

  @override
  String get capabilityState => 'Kalagayan ng kakayahan';

  @override
  String get cardSize => 'Laki ng card';

  @override
  String get cardWidth => 'Lapad ng card';

  @override
  String get cast => 'I-cast';

  @override
  String get casting => 'Nagka-cast';

  @override
  String get castingTapToManage => 'Nagka-cast — pindutin upang pamahalaan';

  @override
  String castingTo(Object deviceName) {
    return 'Nagka-cast sa $deviceName';
  }

  @override
  String castingTo2(Object arg1) {
    return 'Nagka-cast sa $arg1';
  }

  @override
  String get categories => 'Mga kategorya';

  @override
  String get ceiling => 'Ceiling';

  @override
  String get center => 'Gitna';

  @override
  String get centerTheTitleAndInfoIn =>
      'Igitna ang pamagat at impormasyon sa ulunan ng detalye';

  @override
  String get centeredHeaderTitle => 'Nakasentrong pamagat';

  @override
  String get centeredWidensToFitYourControls =>
      'Nasa gitna; lumalapad para magkasya ang mga kontrol';

  @override
  String get centralTransportControlsPreviousRestarts =>
      'Nasa gitna ang Play, Pause, Next, at Previous. Tandaan: kapag lampas 3 seconds na ang kanta, ibabalik muna ng Previous sa simula ang current track.';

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
  String get changeCover => 'Palitan ang pabalat';

  @override
  String get changingSampleRateBitDepthOr =>
      'Ang pagpapalit ng sample rate, bit depth, o channel handling ay maaaring mag-resample ng mga kanta at makaapekto sa pitch, bilis, o katatagan sa ilang device.';

  @override
  String get channels => 'Mga channel';

  @override
  String channels2(Object arg1) {
    return '$arg1 channel';
  }

  @override
  String channels3(Object ch) {
    return '$ch channel';
  }

  @override
  String get checkAgain => 'Suriin muli';

  @override
  String get checkTheVersionsYouWantTo =>
      'Lagyan ng tsek ang mga bersiyong ititira — aalisin sa iyong aklatan ang hindi napili. Dapat may matirang kahit isa.';

  @override
  String get checkVersionsToKeepUncheckedWill =>
      'Piliin ang mga bersiyong ititira — aalisin ang hindi napili';

  @override
  String get checking => 'Sinusuri…';

  @override
  String get checkingForUpdates => 'Sinusuri kung may update';

  @override
  String get checkingForUpdates2 => 'Sinusuri kung may update...';

  @override
  String get childrenSPrivacy => 'Pagkapribado ng mga bata';

  @override
  String get chooseAction => 'Pumili ng aksiyon';

  @override
  String get chooseAudioEngine => 'Pumili ng audio engine';

  @override
  String get chooseFromBuiltInPresets =>
      'Puwede kang magsimula sa built-in preset gaya ng Flat, Bass Boost, Treble Boost, o Vocal. May sarili kang timpla? I-save mo bilang preset.';

  @override
  String get chooseLocationU2026 => 'Pumili ng lokasyon…';

  @override
  String get chooseWhichToKeep => 'Piliin ang ititira';

  @override
  String get chromecast => 'Chromecast';

  @override
  String get circularDotsRadiusFollowsAmplitude =>
      'Mga bilog na tuldok — sumusunod ang laki sa amplitude';

  @override
  String get cityBeats => 'Mga ritmo ng lungsod';

  @override
  String get claimedByFlick => 'Hawak ng Flick';

  @override
  String get cleanStraightLineWithPrecisionScrubbing =>
      'Malinis na tuwid na linya na may eksaktong paglilipat ng puwesto.';

  @override
  String get clear => 'Burahin';

  @override
  String get clearAll => 'Burahin lahat';

  @override
  String get clearAllUac2Settings => 'Burahin ang lahat ng pagsasaayos sa UAC2';

  @override
  String get clearArtworkCache => 'Burahin ang cache ng larawan?';

  @override
  String get clearArtworkCache2 => 'Burahin ang cache ng larawan';

  @override
  String get clearConvertedAudio => 'Burahin ang na-convert na tunog';

  @override
  String get clearConvertedAudioCache =>
      'Burahin ang cache ng na-convert na tunog?';

  @override
  String get clearFilters => 'Alisin ang mga filter';

  @override
  String get clearHistory => 'Burahin ang kasaysayan';

  @override
  String get clearLogs => 'Burahin ang mga log?';

  @override
  String get clearTheCounterAndAnyUnlocked =>
      'I-reset ang bilang at mga nakamit na sunod-sunod na araw ng pakikinig';

  @override
  String get clearWord => 'Burahin ang oras ng salita';

  @override
  String get clearWords => 'Burahin ang mga oras ng salita';

  @override
  String get clearing => 'Binubura...';

  @override
  String get close => 'Isara';

  @override
  String get closePreview => 'Isara ang paunang tingin';

  @override
  String codecApplied(Object arg1) {
    return 'Nailapat na codec: $arg1';
  }

  @override
  String get codecControl => 'Kontrol ng codec';

  @override
  String get codecForcingUnavailableOnThisDevice =>
      'Hindi maaaring ipilit ang codec sa aparatong ito — itakda ito sa Developer Options → Bluetooth Audio Codec.';

  @override
  String get codecInfo => 'Impormasyon ng codec';

  @override
  String get codecU0026Audio => 'Codec at tunog';

  @override
  String get collapseAfter => 'Tiklopin pagkalipas ng';

  @override
  String get collapsed => 'Nakatiklop';

  @override
  String get collection => 'Koleksiyon';

  @override
  String get color => 'Kulay';

  @override
  String get comingSoon => 'Malapit na';

  @override
  String get comment => 'Komento';

  @override
  String get compatibility => 'Pagkakatugma';

  @override
  String get compatibleWithPowerampEq => 'Katugma sa Poweramp EQ';

  @override
  String get completelyHiddenFromTheBottomBar =>
      'Ganap na nakatago sa bar sa ibaba';

  @override
  String get compressor => 'Compressor';

  @override
  String get compressorOff => 'Naka-off ang compressor';

  @override
  String get compressorOn => 'Naka-on ang compressor';

  @override
  String get configureDefaultStyleAndSensitivity =>
      'Sa Settings → Visualizer mo puwedeng piliin ang default style at sensitivity.';

  @override
  String get configureLyricsSavingAndFetching =>
      'Piliin mo rito kung paano kukuha at magse-save ng lyrics ang Flick.';

  @override
  String get configureSwipeBehaviorInSettings =>
      'Piliin mo kung ano ang gagawin ng swipe sa Settings → Player Layout → Mini Player Swipe.';

  @override
  String get configureUsbDacAmpDevices => 'Ayusin ang mga USB DAC/AMP';

  @override
  String get configureWidgetAppearanceAndShown =>
      'Punta sa Settings → Widgets para palitan ang itsura at piliin ang controls na makikita sa widget mo.';

  @override
  String get configureYourMusicExperience =>
      'Dito mo ayusin mga configuration ng settings mo.';

  @override
  String get connect => 'Kumonekta';

  @override
  String get connectAMusicServer => 'Kumonekta sa server ng musika';

  @override
  String get connectASubsonicJellyfinWebdavUpnp =>
      'Kumonekta sa Subsonic, Jellyfin, WebDAV, o UPnP server upang i-stream ang iyong malayuang aklatan.';

  @override
  String get connectAUsbDacOrAudio => 'Ikonekta ang USB DAC o audio interface';

  @override
  String get connectListenbrainz => 'Ikonekta ang ListenBrainz';

  @override
  String get connectToScrobbleYourListeningHistory =>
      'Kumonekta upang i-scrobble ang iyong kasaysayan ng pakikinig';

  @override
  String get connectToScrobbleYourMusic =>
      'Kumonekta upang i-scrobble ang iyong musika';

  @override
  String get connectToSubmitYourListeningHistory =>
      'Kumonekta upang isumite ang iyong kasaysayan ng pakikinig';

  @override
  String get connectToTheInternetToCheck =>
      'Kumonekta sa internet upang tingnan kung may update.';

  @override
  String get connected => 'Nakakonekta';

  @override
  String get connectedAccount => 'Nakakonektang account';

  @override
  String connectedAs(Object username) {
    return 'Nakakonekta bilang $username';
  }

  @override
  String get connecting => 'Kumokonekta';

  @override
  String get connection => 'Koneksiyon';

  @override
  String get connectionBehavior => 'Kilos ng koneksiyon';

  @override
  String get connectionFailedRetry => 'Hindi makakonekta — subukan muli';

  @override
  String get connectionManagement => 'Pamamahala ng koneksiyon';

  @override
  String get connectionNotices => 'Mga abiso sa koneksiyon';

  @override
  String get connectionNoticesDescription =>
      'Ipakita ang mga abiso kapag nawala o bumalik ang koneksiyon';

  @override
  String get connectionOk => 'Maayos ang koneksiyon';

  @override
  String get connectionStatus => 'Kalagayan ng koneksiyon';

  @override
  String containsValuesOutsideTheSupportedRanges(Object presetName) {
    return 'May mga halaga sa \"$presetName\" na lampas sa suportadong saklaw; inayos ang mga ito:';
  }

  @override
  String get content => 'Nilalaman';

  @override
  String get contentControls => 'Nilalaman at mga kontrol';

  @override
  String get contentPlacement2 => 'Puwesto ng nilalaman';

  @override
  String get continueLabel => 'Magpatuloy';

  @override
  String get continueThroughTheSearchResults =>
      'Magpatuloy sa mga resulta ng paghahanap';

  @override
  String get continueThroughYourEntireLibrary =>
      'Magpatuloy sa iyong buong aklatan';

  @override
  String get contributors => 'Contributors';

  @override
  String get controls => 'Mga kontrol';

  @override
  String conversionFailed(Object error) {
    return 'Hindi matagumpay ang conversion: $error';
  }

  @override
  String get convertedAudioCacheCleared =>
      'Nabura ang cache ng na-convert na tunog';

  @override
  String convertedSuccessfully(Object fileName) {
    return 'Matagumpay na na-convert ang $fileName';
  }

  @override
  String get convertingAudio => 'Kino-convert ang tunog...';

  @override
  String convertingToWav(Object fileName) {
    return 'Kino-convert ang $fileName sa WAV...';
  }

  @override
  String get convolverImpulseResponse => 'Convolver / Impulse Response';

  @override
  String copies(Object arg1, Object arg2) {
    return '$arg1 • $arg2 kopya';
  }

  @override
  String get copy => 'Kopyahin';

  @override
  String get copyLink => 'Kopyahin ang link';

  @override
  String get copyYourUserTokenFromListenbrainz =>
      'Kopyahin ang iyong user token mula sa mga setting ng ListenBrainz at idikit sa ibaba.';

  @override
  String get copyright => 'Karapatang-ari';

  @override
  String get cornerRadius => 'Pagkabilog ng sulok';

  @override
  String get cosmicOrchestra => 'Orkestra ng kalawakan';

  @override
  String get couldNotCheckForUpdates => 'Hindi masuri kung may update';

  @override
  String get couldNotConnectToLastFm =>
      'Hindi makakonekta sa Last.fm. Suriin ang iyong API credentials at subukan muli.';

  @override
  String get couldNotConnectToListenbrainzCheck =>
      'Hindi makakonekta sa ListenBrainz. Suriin ang iyong token at subukan muli.';

  @override
  String get couldNotLoadAlbumSongs => 'Hindi ma-load ang mga kanta ng album';

  @override
  String get couldNotCreateThePosterImage =>
      'Hindi magawa ang larawan ng poster.';

  @override
  String get couldNotLoadArtistSongs =>
      'Hindi ma-load ang mga kanta ng kumanta';

  @override
  String couldNotLoadIr(Object e) {
    return 'Hindi ma-load ang IR: $e';
  }

  @override
  String get couldNotLoadSession => 'Hindi ma-load ang sesyon';

  @override
  String get couldNotOpenBrowser => 'Hindi mabuksan ang browser.';

  @override
  String get couldNotOpenKoFiPlease =>
      'Hindi mabuksan ang Ko-fi. Subukan muli.';

  @override
  String get couldNotOpenLink => 'Hindi mabuksan ang link';

  @override
  String couldNotOpenLink2(Object e) {
    return 'Hindi mabuksan ang link: $e';
  }

  @override
  String get couldNotOpenThatPhotoTry =>
      'Hindi mabuksan ang larawang iyon. Sumubok ng ibang larawan.';

  @override
  String get couldNotOpenTheLink => 'Hindi mabuksan ang link';

  @override
  String couldNotOpenTheLink2(Object e) {
    return 'Hindi mabuksan ang link: $e';
  }

  @override
  String get couldNotOpenThePlayStore => 'Hindi mabuksan ang Play Store.';

  @override
  String couldNotOpenThePlayStore2(Object error) {
    return 'Hindi mabuksan ang Play Store: $error';
  }

  @override
  String get couldNotOpenThePlayStore3 => 'Hindi mabuksan ang Play Store';

  @override
  String couldNotPrepareTheEditedFile(String error) {
    return 'Hindi maihanda ang binagong file: $error';
  }

  @override
  String get couldNotReachTheServer =>
      'Hindi maabot ang server. Suriin ang URL at mga kredensiyal, saka subukan muli.';

  @override
  String get couldNotReadTheCoverColors =>
      'Hindi mabasa ang mga kulay ng pabalat. Magagamit pa rin ang Signal.';

  @override
  String get couldNotReadTheSelectedImage =>
      'Hindi mabasa ang napiling larawan.';

  @override
  String get couldNotReadTheSelectedLyrics =>
      'Hindi mabasa ang napiling file ng lirika.';

  @override
  String get couldNotResolveTheAlbum =>
      'Hindi matukoy ang album ng kantang ito.';

  @override
  String get couldNotRenamePlaylist =>
      'Hindi mapalitan ang pangalan ng talaan ng kanta.';

  @override
  String get couldNotSaveTheLyricsFile => 'Hindi ma-save ang file ng lirika.';

  @override
  String get couldNotSaveYourRecapPlease =>
      'Hindi ma-save ang iyong buod. Subukan muli.';

  @override
  String get couldNotUpdatePlaylistCover =>
      'Hindi ma-update ang pabalat ng talaan ng kanta. Sumubok ng ibang larawan.';

  @override
  String get couldNotUseTheSelectedLyrics =>
      'Hindi magamit ang napiling file ng lirika.';

  @override
  String get countingFiles => 'Binibilang ang mga file…';

  @override
  String covers(Object done, Object total) {
    return '$done / $total pabalat';
  }

  @override
  String get creatingPlaylists => 'Paggawa ng mga talaan ng kanta';

  @override
  String get cropCoverHint => 'Kurutin upang mag-zoom, i-drag upang ipuwesto';

  @override
  String get customActionButtons => 'Mga pasadyang action button';

  @override
  String get customizeTheHomeScreenWidget =>
      'Dito ka magpapalit ng itsura ng home-screen widget mo para bumagay sa setup mo.';

  @override
  String get customizing => 'Pagpapasadya';

  @override
  String get dedicatedSearchTab => 'Dedikadong tab ng Search';

  @override
  String get drag => 'I-drag';

  @override
  String get dragAnywhereOnTheWaveform =>
      'May part kang gustong balikan? I-drag ang waveform para lumipat sa gusto mong oras sa kanta. Yung hugis nito ang nagpapakita kung gaano kalakas ang audio sa bawat part.';

  @override
  String get dragEachFrequencyBandSlider =>
      'I-drag ang sliders para timplahin ang bawat frequency band. Maaapektuhan nito ang sound ng Flick kapag active ang EQ.';

  @override
  String get dragScrollHandle => 'I-drag ang scroll handle';

  @override
  String get dragTheScrollHandleOn =>
      'Mahaba ang library mo? I-drag ang scroll handle sa right edge para dumiretso sa isang letter. Makikita mo sa bubble kung nasaan ka na.';

  @override
  String get dragTracksByTheirHandle =>
      'Gusto mong mauna ang ibang kanta? Hawakan ang drag handle at ilipat ang track sa gusto mong puwesto. Updated agad ang queue.';

  @override
  String get eachBrowseTabHasIts =>
      'May search bar sa taas ng bawat browse tab. Type ka lang at kusa nang liliit ang listahan habang naghahanap ka. Content lang ng tab na iyon ang sini-search nito.';

  @override
  String get editCover => 'Baguhin ang pabalat';

  @override
  String get editArtwork => 'I-edit ang larawan';

  @override
  String get crop => 'I-crop';

  @override
  String get adjust => 'Ayusin';

  @override
  String get editing => 'Pag-edit';

  @override
  String get enableDisable => 'I-on / I-off';

  @override
  String get fastScroll => 'Mabilisang pag-scroll';

  @override
  String get fastScrollThroughLongLists =>
      'Sa Songs tab, i-drag ang scroll handle para mabilis kang makalipat sa mahabang listahan.';

  @override
  String get favoritesTab => 'Tab ng mga paborito';

  @override
  String get fetchingLyrics => 'Pagkuha ng lirika';

  @override
  String get filters => 'Mga filter';

  @override
  String get brightness => 'Liwanag';

  @override
  String get contrast => 'Contrast';

  @override
  String get flickFetchesLyricsAutomaticallyWhen =>
      'Kukuha ang Flick ng lyrics kapag available. Kung may sarili kang copy o may gusto kang itama, puwede mo ring i-paste o i-edit ang text.';

  @override
  String get folderPlayback => 'Pagtugtog ayon sa folder';

  @override
  String get fromAnySongsLong =>
      'Kung gusto mong isunod agad ang isang kanta, piliin ang Play Next sa long-press menu nito. Mapupunta ito pagkatapos ng current track.';

  @override
  String get gaplessPlaybackCrossfadeViewModes =>
      'Dito mo aayusin ang gapless playback at crossfade. Nandito rin ang view modes at theme appearance kung gusto mong baguhin ang itsura.';

  @override
  String get generateAShareCardWith =>
      'May gusto kang pasahan ng kanta? Gumawa ng share card na may album art at track info, o i-share mismo ang audio file.';

  @override
  String get gestures => 'Mga galaw';

  @override
  String get gridView => 'Grid view';

  @override
  String get homeScreenWidget => 'Widget sa home screen';

  @override
  String get ifSearchIsInYour =>
      'Kung naka-add ang Search sa nav bar mo, doon ka puwedeng maghanap ng songs, albums, at artists nang sabay. Naka-group ang results para hindi ka malito.';

  @override
  String get immersiveView => 'Immersive view';

  @override
  String get inAppInfoU2192Interactive =>
      'Gusto mong ulitin ang tour? Punta sa App Info → Interactive Tutorial. Kung welcome screens naman ang gusto mong balikan, piliin ang View Onboarding.';

  @override
  String get inTabSearch => 'Paghahanap sa loob ng tab';

  @override
  String get inTheFullPlayerTap =>
      'Nasa full player ang visualizer icon. I-tap mo lang para i-on o i-off ang visualizer.';

  @override
  String get interface => 'Interface';

  @override
  String get lastFmAndListenBrainzScrobbling =>
      'Gumagamit ka ng Last.fm o ListenBrainz? Dito mo ise-set up ang scrobbling para sa account mo.';

  @override
  String get layoutModeSizingMiniPlayer =>
      'Ayusin mo rito ang player layout at sizing. Puwede mo ring piliin ang swipe action ng mini player at kung anong quick action buttons ang lalabas.';

  @override
  String get library => 'Aklatan';

  @override
  String get longPressASong => 'Matagal na pindot sa kanta';

  @override
  String get longPressOrTapAgain =>
      'Subukan ang long-press o tap ulit sa visualizer para magpalit ng style, gaya ng bars, wave, o radial. Piliin mo kung alin ang bagay sa music mo.';

  @override
  String get longPressTheNavBar =>
      'Long-press sa nav bar o pumunta sa Settings → Bottom Bar. Doon mo pipiliin kung aling tabs ang lalabas at kung anong order nila.';

  @override
  String get longPressYourHomeScreen =>
      'Sa phone home screen mo, long-press → Add widget → Flick. Piliin ang size na kasya sa setup mo, tapos ilagay ang widget kung saan mo gusto.';

  @override
  String get manageScanFoldersTriggerRescans =>
      'Dito mo pipiliin ang scan folders at sisimulan ang rescan kung may bagong files. May duplicate cleaner din para sa mga nadobleng kanta.';

  @override
  String get manualBands => 'Manwal na bands';

  @override
  String get manualBitPerfectCapsule => 'Bit-perfect capsule';

  @override
  String get manualBottomBar => 'Bar sa ibaba';

  @override
  String get manualLongPress => 'Matagal na pindot';

  @override
  String get manualLyricsSyncStudio => 'Lirika at Sync Studio';

  @override
  String get manualPlayNext => 'Isunod sa pagtugtog';

  @override
  String get manualPlaybackSpeed => 'Bilis ng pagtugtog';

  @override
  String get manualQueue2 => 'Pila';

  @override
  String get manualRemoving => 'Pag-alis';

  @override
  String get manualSongs => 'Mga kanta';

  @override
  String get manualSwipeLeftRightOnThe =>
      'Puwede ka ring mag-swipe left o right sa main page para lumipat sa katabing tab sa nav bar.';

  @override
  String get manualTap => 'Pindutin';

  @override
  String get nextPreviousTrackOrToggle =>
      'Swipe sa mini player para lumipat sa next o previous track. Kung visualizer ang naka-set sa settings mo, iyon ang i-o-on o i-o-off ng swipe.';

  @override
  String get openAPlaylistToReorder =>
      'Buksan ang playlist mo para ayusin ang tracks. I-drag ang handle para mag-reorder, o mag-swipe o long-press para mag-remove. Nasa menu ang rename at delete kung iyon ang kailangan mo.';

  @override
  String get openFromTheLyricsEdit =>
      'I-tap ang edit icon sa lyrics para buksan ang studio. Habang nakikinig, i-stamp ang bawat line sa tamang oras para sumabay sa kanta. Huwag kalimutang mag-Save para ma-keep ang timing mo.';

  @override
  String get openTheActionsSheetFor =>
      'Long-press sa kanta para sa actions menu nito. Sa nav bar naman, long-press para baguhin ang setup ng tabs mo.';

  @override
  String get openTheFullPlayer => 'Buksan ang buong player';

  @override
  String get openTheQueueFromThe =>
      'Buksan ang Queue mula sa full player. Naka-highlight ang current track mo, at nasa ibaba ang mga kantang susunod.';

  @override
  String get openingTheFullPlayer => 'Pagbubukas ng buong player';

  @override
  String get opensTheActionsSheetPlay =>
      'Long-press ka sa isang kanta para lumabas ang actions nito. Dito ka puwedeng magdagdag sa queue o playlist, tumingin ng metadata, mag-share, o mag-delete.';

  @override
  String get playASongOpenAn =>
      'Isang tap lang para mag-play ng kanta, magbukas ng album, o i-on at i-off ang isang control.';

  @override
  String get playPauseNextPrevious => 'Play / Pause / Next / Previous';

  @override
  String get playTheWholeAlbumShuffle =>
      'Buong album ba o isang kanta muna? Puwede mong i-play lahat, i-shuffle, o pumili ng track. Nasa taas ang cover art, year, at artist kung gusto mong silipin ang details.';

  @override
  String get playing => 'Pagtugtog';

  @override
  String get playingASong => 'Pagtugtog ng kanta';

  @override
  String get reSyncALineBy =>
      'Kung mali ang timing, piliin ulit ang line at i-stamp sa tamang oras.';

  @override
  String get removeItFromTheQueue =>
      'I-swipe ang track para alisin ito sa queue mo.';

  @override
  String get reordering => 'Pagbabago ng ayos';

  @override
  String get replayTutorial => 'Ulitin ang tutorial';

  @override
  String get saturation => 'Saturation';

  @override
  String get scrubTheWaveformSeekbarReorder =>
      'Drag ang gamit mo para lumipat ng oras sa waveform, mag-reorder ng queue, o ayusin ang track order sa playlist.';

  @override
  String get seeYourMusicOrganizedBy =>
      'Kung mas sanay kang maghanap by folder, dito ka pumunta. Susundin ng view na ito ang pagkakaayos ng music files mo sa storage.';

  @override
  String get selectionMode => 'Selection mode';

  @override
  String get setACountdownAfterWhich =>
      'Music muna bago matulog? Mag-set ng sleep timer para kusang huminto ang playback. Pumili ng 5, 10, 15, 30, 45, o 60 minutes, o hintaying matapos ang current track.';

  @override
  String get showOrHideHomeScreen =>
      'Piliin mo kung aling home sections at tabs ang gusto mong makita. Itago mo lang ang hindi mo ginagamit.';

  @override
  String get showsTheArtistsAlbums =>
      'Nasa artist page ang albums at kumpletong tracklist nila. Puwede mong i-play lahat, mag-shuffle, o magsimula sa paborito mong kanta.';

  @override
  String get shuffleFromTheHeaderPlays =>
      'Buong library ang isi-shuffle kapag ginamit mo ang shuffle sa header.';

  @override
  String get shuffleRepeat => 'Shuffle at Repeat';

  @override
  String get sort => 'Ayusin';

  @override
  String get sortAlbumsByTitleArtist =>
      'I-tap ang sort icon para ayusin ang albums by title, artist, year, o date added. Piliin mo kung alin ang mas madaling hanapin para sa iyo.';

  @override
  String get sortPersistsAcrossSessions =>
      'Saved ang sort choice mo, kaya ganoon pa rin ang ayos pagbalik mo.';

  @override
  String get starRateTheCurrentTrack =>
      'Bigyan mo ng star rating ang current track. Saved ang ratings mo, at puwede mo silang gamitin pang-sort ng library.';

  @override
  String get styles => 'Mga estilo';

  @override
  String get swipeATrackLeftOr =>
      'Ayaw mo muna ng isang track? Swipe left o right sa row nito para alisin sa queue.';

  @override
  String get swipeBetweenTabs => 'Mag-swipe sa pagitan ng mga tab';

  @override
  String get swipeHorizontallyOnMiniPlayer =>
      'Mag-swipe pahalang sa mini player';

  @override
  String get swipeLeftRightOnThe =>
      'Puwede kang mag-swipe left o right sa mini player para lumipat ng kanta. I-enable muna ang swipe action sa settings kung hindi pa ito gumagana.';

  @override
  String get swipeOnAQueueItem => 'Mag-swipe sa item sa pila';

  @override
  String get swipeToSwitch => 'Mag-swipe upang lumipat';

  @override
  String get syncStudio => 'Sync Studio';

  @override
  String get tapAFolderToPlay =>
      'Piliin ang folder na gusto mong pakinggan. Kasama sa folder playback ang tracks sa loob nito at sa mga subfolder.';

  @override
  String get tapAPlaylistToPlay =>
      'Buksan ang playlist at gamitin ang Play para sundan ang track order. Gusto mong may surprise? Shuffle naman ang piliin mo.';

  @override
  String get tapAnySongToPlay =>
      'May napili ka nang kanta? I-tap mo lang para tumugtog agad. Doon magsisimula ang bagong queue mo.';

  @override
  String get tapAnywhereOnTheMini =>
      'Gusto mo ng mas malaking player? I-tap ang mini player para buksan ang full player.';

  @override
  String get tapShuffleToToggleRandom =>
      'Shuffle ang i-tap mo para random ang sunod na kanta. Sa Repeat naman, bawat tap ay magpapalit ng mode: off → all → one. Long-press sa alinman para sa advanced options.';

  @override
  String get tapTheAlbumArtTo =>
      'Sa Artwork Card, i-double tap ang gitna ng album art para maglagay ng CD. I-double tap ulit para bumalik sa album art. I-tap ang CD nang isang beses at paikutin ito para sumulong o umatras sa kanta. I-tap ulit kapag tapos na.';

  @override
  String get tapTheButtonToCreate =>
      'Gawa tayo ng playlist? Sa Playlists, buksan ang three-dot menu at piliin ang Create playlist. Bigyan mo ng pangalan, tapos long-press sa isang kanta at piliin ang Add to Playlist para magdagdag.';

  @override
  String get tapTheCheckIconIn =>
      'Maraming kanta ang aasikasuhin? I-tap ang check icon sa header para mag-selection mode. Piliin ang tracks mo, tapos sabay-sabay silang idagdag sa queue o playlist, o i-delete.';

  @override
  String get tapTheEQIconTo =>
      'I-tap ang EQ icon para buksan ang equalizer. Puwede kang pumili ng preset o ikaw mismo ang mag-adjust ng bawat band.';

  @override
  String get tapTheEditIconIn =>
      'Gusto mong ayusin ang timing? I-tap ang edit icon sa lyrics para buksan ang Lyrics Sync Studio.';

  @override
  String get tapTheHeartOnA =>
      'Gusto mo ang kantang ito? I-tap ang heart sa full player o sa long-press menu para mapunta sa Favorites mo.';

  @override
  String get tapTheLyricsIconIn =>
      'I-tap ang lyrics icon sa full player. Synced lyrics? Kusa silang mag-scroll at mag-highlight. Kung walang timing, plain text muna ang makikita mo.';

  @override
  String get tapTheLyricsIconTo =>
      'I-tap ang lyrics icon kung gusto mong sumabay sa kanta. Kapag may synced lyrics, kusa nang magha-highlight ang lines kasabay ng music.';

  @override
  String get tapTheMiniPlayerThe =>
      'I-tap ang mini player para buksan ang full player. Dito mo makikita ang malaking album art, waveform seekbar, at playback controls mo.';

  @override
  String get tapTheQueueIconTo =>
      'Ano kaya ang susunod? I-tap ang Queue para makita ang upcoming tracks. Puwede mong i-drag para mag-reorder o i-swipe para mag-remove.';

  @override
  String get tapTheSortIconTop =>
      'Gusto mong iba ang pagkakaayos? I-tap ang sort icon sa upper-right para buksan ang Sort & Filter. Puwede kang mag-sort by title, artist, album, date added, o last played. May file-type filter din kung FLAC, MP3, o ibang format lang ang gusto mong makita.';

  @override
  String get tapToHideControlsFor =>
      'Album art lang muna? I-tap para itago ang controls at mas makita ang cover. I-tap ulit kapag kailangan mo na ang controls.';

  @override
  String get theLeftAndRightAction =>
      'Ikaw ang pipili ng action buttons sa kaliwa at kanan, sa taas ng playback controls. Punta lang sa Settings → Player Layout → Quick Actions para palitan sila.';

  @override
  String get theMiniPlayerSitsAbove =>
      'Yung maliit na player sa taas ng nav bar ang mini player. Nandoon ang cover art, title, artist, at progress ng kasalukuyang kanta mo.';

  @override
  String get theSongsTabListsEvery =>
      'Nasa Songs tab lahat ng tracks na na-scan ng Flick. Scroll ka lang para mag-browse. May hinahanap ka? I-type ang title o artist sa search bar para mas mabilis.';

  @override
  String get theWidgetShowsCurrentTrack =>
      'Makikita mo sa widget ang cover art at title ng current track, kasama ang Play/Pause at skip controls. I-tap ang art kapag gusto mong buksan ang Flick.';

  @override
  String get thisScreenReopenAnytimeFrom =>
      'Ito mismo ang manual na binabasa mo ngayon. Kung kailangan mo ulit ng tulong, balikan lang ang Settings → Help & Manual.';

  @override
  String get toggleTheAudioVisualizerOn =>
      'Sa visualizer icon ka mag-o-on o mag-o-off ng audio visualizer. Dito ka rin puwedeng magpalit ng style.';

  @override
  String get toggleTheMasterSwitchAt =>
      'Gusto mong ikumpara sa original sound? I-off ang master switch sa taas para i-bypass ang EQ. Hindi mabubura ang settings mo.';

  @override
  String get toggling => 'Pag-toggle';

  @override
  String get uac2USBDACPreferencesAnd =>
      'May USB DAC ka? Dito mo makikita ang UAC2 preferences. Nandito rin ang equalizer settings para sa sound na gusto mo.';

  @override
  String get useTheWaveformScrubberTo =>
      'May na-miss kang line? Gamitin ang waveform scrubber para balikan ang part na iyon.';

  @override
  String get viewingLyrics => 'Pagtingin sa lirika';

  @override
  String get viewingTheQueue => 'Pagtingin sa pila';

  @override
  String get cdPlayer => 'CD player';

  @override
  String get visualizerToggle => 'Toggle ng visualizer';

  @override
  String get warmth => 'Init ng kulay';

  @override
  String get vignette => 'Vignette';

  @override
  String get rotateLeft => 'Ikutin pakaliwa';

  @override
  String get rotateRight => 'Ikutin pakanan';

  @override
  String get flipHorizontal => 'Baligtarin nang pahalang';

  @override
  String get flipVertical => 'Baligtarin nang patayo';

  @override
  String get filterOriginal => 'Orihinal';

  @override
  String get filterMono => 'Mono';

  @override
  String get filterWarm => 'Mainit';

  @override
  String get filterCool => 'Malamig';

  @override
  String get filterFade => 'Kupas';

  @override
  String get filterPunch => 'Matingkad';

  @override
  String get filterNoir => 'Noir';

  @override
  String get create => 'Gumawa';

  @override
  String get createACollection => 'Gumawa ng koleksiyon';

  @override
  String get createACustomPreset => 'Gumawa ng pasadyang preset';

  @override
  String get createAPlaylistImportAnM3u =>
      'Gumawa ng talaan ng kanta, mag-import ng M3U, o gamitin ang mga halo sa itaas para sa sesyon.';

  @override
  String get createLyrics => 'Gumawa ng lirika';

  @override
  String get createNewPlaylist => 'Gumawa ng bagong talaan ng kanta';

  @override
  String get createNewPlaylist2 => 'Gumawa ng bagong talaan ng kanta';

  @override
  String get createOrRefreshPlaylistsFoundInside =>
      'Gumawa o i-refresh ang mga talaan ng kanta sa mga na-scan na folder';

  @override
  String get createPlaylist => 'Gumawa ng talaan ng kanta';

  @override
  String get createPlaylistFromSelected =>
      'Gumawa ng talaan mula sa mga pinili';

  @override
  String get createYourFirstPlaylistOrJump =>
      'Gumawa ng unang talaan ng kanta o buksan ang iyong mga naka-save na koleksiyon.';

  @override
  String get createYourFirstPlaylistToOrganize =>
      'Gumawa ng unang talaan upang ayusin\nang iyong mga paboritong kanta';

  @override
  String created(Object arg1) {
    return 'Nagawa ang $arg1';
  }

  @override
  String createdAndAddedSong(Object arg1) {
    return 'Nagawa ang $arg1 at naidagdag ang kanta';
  }

  @override
  String createdAndAddedSongs(Object name, Object arg1) {
    return 'Nagawa ang $name at naidagdag ang $arg1 kanta';
  }

  @override
  String get creativeFx => 'Malikhaing FX';

  @override
  String credentialsRejectedByReEnterThe(Object arg1) {
    return 'Tinanggihan ng $arg1 ang mga kredensiyal. Ilagay muli ang password.';
  }

  @override
  String get credentialsSavedSuccessfully =>
      'Matagumpay na na-save ang mga kredensiyal!';

  @override
  String get crispestHeavierDuringFastScrolling =>
      'Pinakamalinaw — mas mabigat sa mabilis na pag-scroll';

  @override
  String get crossfade => 'Crossfade';

  @override
  String get crossfadeIsMostReliableOnThe =>
      'Pinakamaaasahan ang crossfade sa Standard (just_audio). Maaaring hindi ito matatag sa Flick\'s High Quality Engine — lumipat sa Standard (just_audio) para sa tuloy-tuloy na crossfade.';

  @override
  String get crossfeed => 'Crossfeed';

  @override
  String get crossfeedBs2b => 'Crossfeed (BS2B)';

  @override
  String get crossfeedEasy => 'Madaling crossfeed';

  @override
  String get crossfeedRunsOnTheHighQuality =>
      'Sa Flick\'s High Quality Engine lamang gumagana ang crossfeed. Walang crossfeed ang pagtugtog sa Standard (just_audio).';

  @override
  String get crystalCaverns => 'Mga yungib na kristal';

  @override
  String get cueSheetTracksCannotBeEdited =>
      'Hindi maaaring baguhin ang mga kanta sa CUE sheet.';

  @override
  String get cueSheetTracksCannotBeEdited2 =>
      'Hindi maaaring baguhin ang mga kanta sa CUE sheet';

  @override
  String get currentArtwork => 'Kasalukuyang larawan';

  @override
  String get currentCustomArt => 'Kasalukuyang pasadyang larawan';

  @override
  String get currentPlaybackMode => 'Kasalukuyang mode ng pagtugtog';

  @override
  String currentRoute(Object arg1) {
    return 'Kasalukuyang ruta: $arg1.';
  }

  @override
  String get currentSongPreviewOnly =>
      'Kasalukuyang kanta · paunang tingin lamang';

  @override
  String get currentStreak => 'Kasalukuyang sunod-sunod na araw';

  @override
  String get curvature => 'Pagkakurba';

  @override
  String get curvatureSizingDepthAndVisuals =>
      'Pagkakurba, laki, lalim, at hitsura';

  @override
  String get curve => 'Kurba';

  @override
  String get curveOfTheOrbitArcHigher =>
      'Kurba ng orbit — mas banayad kapag mas mataas';

  @override
  String get curvePreview => 'Paunang tingin ng kurba';

  @override
  String get curvedWave => 'Nakakurbang alon';

  @override
  String get custom => 'Pasadya';

  @override
  String get customFormat => 'Pasadyang format';

  @override
  String get customFormatForcesPlaybackToThe =>
      'Ipinipilit ng pasadyang format ang napiling output format. Kapag hindi angkop sa kanta o aparato ang sample rate, bit depth, o mga channel, maaaring magbago ang tunog, tono, bilis, o katatagan.';

  @override
  String get customFormatIsDisabledInBit =>
      'Naka-off ang pasadyang format sa Bit-perfect (USB DAC) mode dahil kailangang eksaktong tumugma ang sample rate. I-off ang Bit-perfect (USB DAC) upang magtakda ng pasadyang format.';

  @override
  String get customFormatIsUnavailableBecauseAudio =>
      'Hindi magamit ang pasadyang format dahil naka-off ang Format ng tunog sa Mga pagsasaayos.';

  @override
  String get customWidth => 'Pasadyang lapad';

  @override
  String get customizeBottomBar => 'Ipasadya ang bar sa ibaba';

  @override
  String get customizeHomeScreenWidgets =>
      'Ipasadya ang mga widget sa home screen';

  @override
  String get customizeOrbital => 'Ipasadya ang Orbital';

  @override
  String get customizeWhichTabsAppearAndTheir =>
      'Piliin ang mga tab na ipapakita at ang laki ng mga ito';

  @override
  String dAgo(Object arg1) {
    return '$arg1 araw ang nakalipas';
  }

  @override
  String dAgo2(Object arg1) {
    return '$arg1 araw ang nakalipas';
  }

  @override
  String get dacClaim => 'Pagkuha sa DAC';

  @override
  String dacWillBeOfferedAgain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count DAC',
      one: '$count DAC',
    );
    return 'Iaalok muli ang $_temp0.';
  }

  @override
  String get daily => 'Araw-araw';

  @override
  String get damp => 'Damp';

  @override
  String get dapNativeBitOrder => 'Native na pagkakasunod ng bit sa DAP';

  @override
  String get dapNativeByteGrouping => 'Native na pagpapangkat ng byte sa DAP';

  @override
  String get dark => 'Madilim';

  @override
  String get dataCollection => 'Pangangalap ng datos';

  @override
  String get date => 'Petsa';

  @override
  String get dateAdded => 'Petsa ng pagdagdag';

  @override
  String get dateAddedNewest => 'Petsa ng pagdagdag (pinakabago)';

  @override
  String get dateAddedOldest => 'Petsa ng pagdagdag (pinakaluma)';

  @override
  String get dayStreak => 'sunod-sunod na araw';

  @override
  String get dayStreak2 => 'Sunod-sunod na araw';

  @override
  String get dayStreak3 => 'Sunod-sunod na araw';

  @override
  String get dayStreaks => 'Mga sunod-sunod na araw';

  @override
  String dayUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'araw',
      one: 'araw',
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
    return 'bawas na $arg1 dB';
  }

  @override
  String dbMax(Object arg1) {
    return 'hanggang $arg1 dB';
  }

  @override
  String get deactivateFallback => 'I-off ang pamalit';

  @override
  String get dec => 'Dis';

  @override
  String get decode => 'I-decode';

  @override
  String get decodeSongsAfterScanningToCache =>
      'I-decode ang mga kanta pagkatapos mag-scan upang i-cache ang waveform peaks at sukat ng lakas';

  @override
  String get deepEarth => 'Kalaliman ng lupa';

  @override
  String get deepScan => 'Masusing pag-scan';

  @override
  String get deepScanOff => 'Naka-off ang masusing pag-scan';

  @override
  String get deepScanOn => 'Naka-on ang masusing pag-scan';

  @override
  String get defaultAndroidPlaybackEngineUsedBy =>
      'Default na audio engine ng Android na kasalukuyang ginagamit ng Flick.';

  @override
  String get defaultAndroidPlayerPlaysEverything =>
      'Default na player ng Android — maaasahang pinatutugtog ang lahat. Pinakaligtas na piliin para sa karamihan.';

  @override
  String get defaultLabel => 'Default';

  @override
  String get del => 'Burahin';

  @override
  String get delays => 'Mga delay';

  @override
  String get delete => 'Burahin';

  @override
  String deleteAndAllSongsAndPlaylists(Object arg1) {
    return 'Burahin ang \"$arg1\" at alisin ang mga na-sync na kanta at talaan, naka-cache na audio, at naka-save na sign-in? Hindi na ito maibabalik.';
  }

  @override
  String get deleteFile => 'Burahin ang file';

  @override
  String get deleteFiles => 'Burahin ang mga file';

  @override
  String get deletePlaylist => 'Burahin ang talaan ng kanta';

  @override
  String get deletePreset => 'Burahin ang preset?';

  @override
  String get deleteSelected => 'Burahin ang pinili';

  @override
  String get deleteSong => 'Burahin ang kanta';

  @override
  String get deleteSong2 => 'Burahin ang kanta?';

  @override
  String get deleteSong3 => 'Burahin ang kanta';

  @override
  String deleteSongs(Object arg1) {
    return 'Burahin ang $arg1 kanta?';
  }

  @override
  String get deleteSongs2 => 'Burahin ang mga kanta';

  @override
  String deleteThisCannotBeUndone(Object arg1) {
    return 'Burahin ang \"$arg1\"? Hindi ito maibabalik.';
  }

  @override
  String deleted(Object arg1) {
    return 'Nabura ang \"$arg1\"';
  }

  @override
  String deletedSongs(Object arg1) {
    return 'Nabura ang $arg1 kanta';
  }

  @override
  String get depth => 'Lalim';

  @override
  String get deselectAll => 'Alisin lahat ng pinili';

  @override
  String get designed => 'Dinisenyo';

  @override
  String get detailScreens => 'Mga pahina ng detalye';

  @override
  String get details => 'Mga detalye';

  @override
  String get developerMode => 'Mode ng developer';

  @override
  String get developerOptionsIsDisabledEnableIt =>
      'Naka-off ang Developer Options. I-on ito sa Settings → About phone (pindutin ang Build number nang 7 beses), saka subukan muli.';

  @override
  String get device => 'Aparato';

  @override
  String get deviceCapabilities => 'Mga kakayahan ng aparato';

  @override
  String get deviceConnected => 'Nakakonekta ang aparato';

  @override
  String get deviceDac => 'DAC ng aparato';

  @override
  String get deviceDacVolume => 'Lakas ng DAC ng aparato';

  @override
  String get deviceDisconnected => 'Nadiskonekta ang aparato';

  @override
  String get deviceInformation => 'Impormasyon ng aparato';

  @override
  String get deviceType => 'Uri ng aparato';

  @override
  String get devices => 'Mga aparato';

  @override
  String get direct => 'Direkta';

  @override
  String get directAlsaOutputIsActiveAnd =>
      'Aktibo ang direktang ALSA output at nilalaktawan nito ang audio server ng Android.';

  @override
  String get directLibusbIsochronousUsbEngineBest =>
      'Direktang libusb isochronous USB path. Gumagana kasama ng Bit-perfect (USB DAC) para direktang ipadala ang sinusuportahang audio sa panlabas na DAC.';

  @override
  String get directUsb => 'Direktang USB';

  @override
  String get directUsbDeviceManaged =>
      'Direktang USB na pinamamahalaan ng aparato';

  @override
  String get directUsbExperimental => 'Eksperimental na direktang USB';

  @override
  String get disableBatteryOptimization => 'I-off ang pag-optimize ng baterya';

  @override
  String get disableBatteryOptimizationRecommended =>
      'I-off ang pag-optimize ng baterya (inirerekomenda)';

  @override
  String get disabled => 'Naka-off';

  @override
  String get disabledInBitPerfectMode => 'Naka-off sa bit-perfect mode';

  @override
  String get disabledInBitPerfectUsbDac =>
      'Naka-off sa Bit-perfect (USB DAC) mode (kailangan ang eksaktong rate)';

  @override
  String get disabledWhileBothBitPerfectOptions =>
      'Hindi magagamit habang parehong naka-off ang bit-perfect sa DAP na ito.';

  @override
  String get disc => 'Disc';

  @override
  String get disc2 => 'Disc #';

  @override
  String get discard => 'Huwag ituloy';

  @override
  String get discardChanges => 'Huwag ituloy ang mga pagbabago?';

  @override
  String get discardChanges2 => 'Huwag ituloy ang mga pagbabago?';

  @override
  String get disconnect => 'Idiskonekta';

  @override
  String get disconnectBehaviorAndCodecInfo =>
      'Kilos kapag nadiskonekta at impormasyon ng codec';

  @override
  String disconnectFrom(Object arg1) {
    return 'Idiskonekta mula sa $arg1';
  }

  @override
  String get disconnectLastFm => 'Idiskonekta ang Last.fm?';

  @override
  String get disconnectListenbrainz => 'Idiskonekta ang ListenBrainz?';

  @override
  String get discord => 'Discord';

  @override
  String get discoversDlnaUpnpAndChromecastReceivers =>
      'Hinahanap ang mga DLNA, UPnP at Chromecast receiver sa iyong network';

  @override
  String get dismiss => 'Isara';

  @override
  String get display => 'Pagpapakita';

  @override
  String get displayTextLabelsBelowIcons =>
      'Ipakita ang mga label sa ilalim ng mga icon';

  @override
  String get distanceBetweenSongsAlongTheArc => 'Pagitan ng mga kanta sa kurba';

  @override
  String get dlnaAndUpnpReceiversAreControlled =>
      'Direktang kinokontrol sa Dart ang mga DLNA at UPnP receiver — walang dagdag na dependency. Native Cast SDK naman ang gamit sa Chromecast. Maaaring i-cast ang mga network source (Subsonic, WebDAV, Jellyfin, UPnP), lokal na file, at naka-cache na kanta — direktang ibinabahagi mula sa teleponong ito ang mga lokal na file. Habang nagka-cast, ang mga volume key at system volume panel ay kumokontrol sa nakakonektang aparato.';

  @override
  String get dlnaUpnp => 'DLNA / UPnP';

  @override
  String get dlnaUpnpAndChromecastReceivers =>
      'Mga DLNA, UPnP at Chromecast receiver';

  @override
  String get donTShowAgainToday => 'Huwag nang ipakita ngayong araw';

  @override
  String get donate => 'Mag-donate';

  @override
  String get donateFundFeaturesAndKeepThe =>
      'Mag-donate, suportahan ang mga tampok, at panatilihing buhay ang app';

  @override
  String get done => 'Tapos';

  @override
  String get dop => 'DoP';

  @override
  String get dots => 'Mga tuldok';

  @override
  String get doubleTapABandToReset =>
      'Pindutin nang dalawang beses ang band upang i-reset';

  @override
  String get doubleTapToReset => 'Pindutin nang dalawang beses upang i-reset';

  @override
  String get doubleTapToResetThisBand =>
      'Pindutin nang dalawang beses upang i-reset ang band na ito';

  @override
  String get downloadTheLatestApkFromFlick =>
      'I-download ang pinakabagong APK mula sa flick-player.site';

  @override
  String get downloadUpdate => 'I-download ang update';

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
      'I-drag ang hangganan upang pahabain o paikliin ang salitang nauuna rito. Ginagalaw ng huling hangganan ang susunod na linya.';

  @override
  String get dragBandsUpOrDown => 'I-drag ang mga band pataas o pababa';

  @override
  String get dragToChangeFrequencyGain =>
      'I-drag upang baguhin ang frequency at gain';

  @override
  String get dragToMovePinchToWiden =>
      'I-drag upang igalaw • Kurutin upang palaparin/pakitirin';

  @override
  String get dragVerticallyToChangeGain =>
      'I-drag nang patayo upang baguhin ang gain';

  @override
  String get drawTheCurvedArcBehindThe =>
      'Iguhit ang kurba sa likod ng mga kanta';

  @override
  String driftMs(Object arg1) {
    return 'Paglihis $arg1 ms';
  }

  @override
  String get dsdDsfPlayback => 'Pagtugtog ng DSD / DSF';

  @override
  String get dsdMode => 'Mode ng DSD';

  @override
  String get dsdOutputMode => 'Mode ng DSD output';

  @override
  String get dsdStream => 'DSD stream';

  @override
  String get duckOnNotifications => 'Hinaan kapag may abiso';

  @override
  String get duplicateCleaner => 'Panglinis ng magkakapareho';

  @override
  String get duplicatesRemovedUsingRecommendedPicks =>
      'Naalis ang mga magkakapareho gamit ang mga inirekomendang piliin.';

  @override
  String get duration => 'Tagal';

  @override
  String get durationMatch => 'Pagtugma ng tagal';

  @override
  String get dynamics => 'Dynamics';

  @override
  String get earlier => 'Mas maaga';

  @override
  String get earlierStandoutsPulledBackIntoView =>
      'Mga dating paboritong muling inilahad mula sa iyong kasaysayan ng pakikinig.';

  @override
  String get editCredentials => 'Baguhin ang mga kredensiyal';

  @override
  String get editDescription => 'Baguhin ang paglalarawan';

  @override
  String get editDescription2 => 'Baguhin ang paglalarawan';

  @override
  String get editMetadata => 'Baguhin ang metadata';

  @override
  String get editServer => 'Baguhin ang server';

  @override
  String get editSync => 'Baguhin at i-sync';

  @override
  String get editText => 'Baguhin ang teksto';

  @override
  String get editToken => 'Baguhin ang token';

  @override
  String get electricSunset => 'Elektrikong dapithapon';

  @override
  String get empty => 'Walang laman';

  @override
  String get emptyLine => '(Walang laman na linya)';

  @override
  String get emptyTheLibraryFilesOnDisk =>
      'Alisan ng laman ang aklatan; ititira ang mga file sa imbakan';

  @override
  String get enable => 'I-on';

  @override
  String get enable432HzTuning => 'I-on ang 432 Hz tuning?';

  @override
  String get enableAnimatedTransitionsAndEffects =>
      'I-on ang mga gumagalaw na paglipat at effect';

  @override
  String get enableEqToEdit => 'I-on ang EQ upang baguhin';

  @override
  String get enableFullLibraryAccess =>
      'Payagan ang buong pag-access sa aklatan';

  @override
  String get enableVibrationOnInteractions =>
      'I-on ang panginginig kapag may pinindot';

  @override
  String get enabled => 'Naka-on';

  @override
  String get endpoint => 'Endpoint';

  @override
  String get engine => 'Engine';

  @override
  String get engineSelector => 'Pagpili ng engine';

  @override
  String get english => 'Ingles';

  @override
  String get french => 'Pranses';

  @override
  String enterAValidNumber(Object label) {
    return 'Maglagay ng wastong numero para sa $label';
  }

  @override
  String enterAValueFromTo(Object arg1, Object arg2) {
    return 'Maglagay ng halaga mula $arg1% hanggang $arg2%';
  }

  @override
  String get enterAYear19999 => 'Maglagay ng taon (1–9999)';

  @override
  String get enterYourApiKey => 'Ilagay ang iyong API key';

  @override
  String get enterYourSharedSecret => 'Ilagay ang iyong shared secret';

  @override
  String ep(Object arg1) {
    return 'EP $arg1';
  }

  @override
  String get eqDynamics => 'EQ at Dynamics';

  @override
  String get equalPower => 'Pantay na power';

  @override
  String get equalizer => 'Equalizer';

  @override
  String error(Object error) {
    return 'May error: $error';
  }

  @override
  String error2(Object arg1) {
    return 'May error: $arg1';
  }

  @override
  String get error3 => 'May error';

  @override
  String errorLoadingCapabilities(Object error) {
    return 'Hindi ma-load ang mga kakayahan: $error';
  }

  @override
  String get errorLoadingPlaylists => 'Hindi ma-load ang mga talaan ng kanta';

  @override
  String errorLoadingPlaylists2(Object error) {
    return 'Hindi ma-load ang mga talaan ng kanta: $error';
  }

  @override
  String get errorLoadingPreference => 'Hindi ma-load ang kagustuhan';

  @override
  String get errorLoadingSongs => 'Hindi ma-load ang mga kanta';

  @override
  String get etherealTones => 'Mga himig na tila panaginip';

  @override
  String get everyAlbumHasArtistAndAlbum =>
      'May tag ng kumanta at album ang bawat album.';

  @override
  String get everySongIsRemovedFromYour =>
      'Aalisin ang bawat kanta sa iyong aklatan. Ititira ang mga file sa imbakan; i-scan muli ang mga folder upang idagdag ang mga ito.';

  @override
  String get exactMatch => 'Eksaktong tugma';

  @override
  String get bestMatches => 'Pinakamahusay na tugma';

  @override
  String get otherEditions => 'Iba pang edisyon';

  @override
  String get otherPossibleMatches => 'Iba pang posibleng tugma';

  @override
  String get showBroaderResults => 'Ipakita ang iba pang resulta';

  @override
  String get hideBroaderResults => 'Itago ang iba pang resulta';

  @override
  String get noConfidentMatch => 'Walang nahanap na eksaktong tugma';

  @override
  String get excludeTinyClipsPreviewsAndAccidental =>
      'Huwag isama ang maiikling clip, preview, at di-sinasadyang piraso';

  @override
  String get exclusiveDirectPcmIsActiveAnd =>
      'Aktibo ang eksklusibong direktang PCM at nilalaktawan ang mixer ng Android sa native rate ng kanta.';

  @override
  String get exclusiveUsbBitPerfectReEngaged =>
      'Naibalik ang eksklusibong USB bit-perfect.';

  @override
  String get exclusiveUsbDroppedToTheAndroid =>
      'Lumipat ang eksklusibong USB sa mixer ng Android. Pansamantalang naka-pause ang bit-perfect.';

  @override
  String get exclusiveUsbIsActiveAndBypassing =>
      'Aktibo ang eksklusibong USB at nilalaktawan ang mixer ng Android.';

  @override
  String get exclusiveUsbIsStillUnavailableCheck =>
      'Hindi pa rin magamit ang eksklusibong USB. Suriin ang USB diagnostics.';

  @override
  String get expanded => 'Pinalawak';

  @override
  String get expandedHeaderArt => 'Pinalawak na larawan sa ulunan';

  @override
  String get expectedAJsonObject => 'JSON object ang inaasahan.';

  @override
  String get experimental => 'Eksperimental';

  @override
  String get experimentalDownTunePlaybackBy432 =>
      'Eksperimental — ibaba ang tono ng pagtugtog sa 432/440. Ini-off nito ang bit-perfect passthrough at ginagamit ang DSP path.';

  @override
  String get exportAsM3u => 'I-export bilang .m3u';

  @override
  String get exportAsM3u8 => 'I-export bilang .m3u8';

  @override
  String get exportCsv => 'I-export ang CSV';

  @override
  String get exportCurrentPreset => 'I-export ang kasalukuyang preset';

  @override
  String get exportEqualizerPreset => 'I-export ang preset ng equalizer';

  @override
  String exportFailed(Object e) {
    return 'Hindi ma-export: $e';
  }

  @override
  String get exportFormat => 'Format ng pag-export';

  @override
  String get exportTxt => 'I-export ang TXT';

  @override
  String exportedPresetTo(Object savePath) {
    return 'Na-export ang preset sa $savePath';
  }

  @override
  String exportedPresetTo2(Object fallbackPath) {
    return 'Na-export ang preset sa $fallbackPath';
  }

  @override
  String exportedSongsTo(Object arg1, Object arg2) {
    return 'Na-export ang $arg1 kanta sa \"$arg2\".';
  }

  @override
  String get extendedVolume => 'Pinalawak na lakas ng tunog';

  @override
  String get externalLabel => 'Panlabas';

  @override
  String get externalSongsCannotBeEdited =>
      'Hindi maaaring baguhin ang mga panlabas na kanta.';

  @override
  String get externalSongsCannotBeEdited2 =>
      'Hindi maaaring baguhin ang mga panlabas na kanta';

  @override
  String get extraCovers => 'Mga dagdag na pabalat';

  @override
  String get failedToActivateFallback => 'Hindi ma-on ang pamalit';

  @override
  String failedToAddToFavorites(Object arg1) {
    return 'Hindi maidagdag ang \"$arg1\" sa mga paborito';
  }

  @override
  String failedToClearCache(Object e) {
    return 'Hindi mabura ang cache: $e';
  }

  @override
  String get failedToDeactivateFallback => 'Hindi ma-off ang pamalit';

  @override
  String failedToDownloadAlbumArt(int status) {
    return 'Hindi ma-download ang larawan ng album (HTTP $status).';
  }

  @override
  String failedToGetPersistedUris(String? error) {
    return 'Hindi makuha ang mga naka-save na URI: $error';
  }

  @override
  String get failedToImportPresetFile => 'Hindi ma-import ang file ng preset.';

  @override
  String failedToOpenAllFilesAccess(Object e) {
    return 'Hindi mabuksan ang mga setting ng All Files Access: $e';
  }

  @override
  String failedToOpenBatteryOptimizationSettings(Object e) {
    return 'Hindi mabuksan ang mga setting ng pag-optimize ng baterya: $e';
  }

  @override
  String failedToOpenFolderPicker(String? error) {
    return 'Hindi mabuksan ang pagpili ng folder: $error';
  }

  @override
  String get failedToPersistFolderAccess =>
      'Hindi ma-save ang pag-access sa folder';

  @override
  String failedToPersistPermission(String? error) {
    return 'Hindi ma-save ang pahintulot: $error';
  }

  @override
  String failedToReadBatteryOptimizationStatus(String? error) {
    return 'Hindi mabasa ang kalagayan ng pag-optimize ng baterya: $error';
  }

  @override
  String failedToReleasePermission(String? error) {
    return 'Hindi mabawi ang pahintulot: $error';
  }

  @override
  String failedToRemoveFolder(Object e) {
    return 'Hindi maalis ang folder: $e';
  }

  @override
  String failedToRemoveSongs(Object e) {
    return 'Hindi maalis ang mga kanta: $e';
  }

  @override
  String failedToRequestBatteryOptimizationBypass(String? error) {
    return 'Hindi mahiling ang paglaktaw sa pag-optimize ng baterya: $error';
  }

  @override
  String get failedToSave => 'Hindi ma-save';

  @override
  String failedToSaveMetadata(Object e) {
    return 'Hindi ma-save ang metadata: $e';
  }

  @override
  String get failedToSaveMetadata2 => 'Hindi ma-save ang metadata.';

  @override
  String get failedToSaveTheRecapImage =>
      'Hindi ma-save ang larawan ng buod sa iyong gallery.';

  @override
  String get failedToSearchAlbumArtOnline =>
      'Hindi mahanap online ang larawan ng album.';

  @override
  String get failedToStartStreaming => 'Hindi masimulan ang streaming';

  @override
  String get failedToStopStreaming => 'Hindi maihinto ang streaming';

  @override
  String get failedToWritePlaylistFile =>
      'Hindi maisulat ang file ng talaan ng kanta';

  @override
  String get failedToWriteTagsToTheFile =>
      'Hindi maisulat ang mga tag sa file.';

  @override
  String get faintHueShiftFromAlbumArt =>
      'Banayad na pagbabago ng kulay mula sa larawan ng album.';

  @override
  String get fallback => 'Pamalit';

  @override
  String get fallbackAudio => 'Pamalit na tunog';

  @override
  String get fallbackAudioActivated => 'Naka-on ang pamalit na tunog';

  @override
  String get fallbackAudioDeactivated => 'Naka-off ang pamalit na tunog';

  @override
  String get fallbackAudioWillBeUsedIf =>
      'Gagamitin ang pamalit na tunog kapag pumalya ang UAC2 device';

  @override
  String get fastDirectTrackingImmediateResponse =>
      'Mabilis at direktang pagsunod — agarang tugon';

  @override
  String get fastIndexScrolling => 'Mabilis na pag-scroll sa indeks';

  @override
  String get favoriteAll => 'Ipaborito lahat';

  @override
  String get favoriteRemoval => 'Pag-alis sa mga paborito';

  @override
  String get favoriteSongs => 'Mga paboritong kanta';

  @override
  String get favorites => 'Mga paborito';

  @override
  String get serverIntegration => 'Integrasyon ng server';

  @override
  String get syncFavorites => 'I-sync ang mga paborito';

  @override
  String get syncFavoritesSubtitle =>
      'Panatilihing naka-sync ang mga paborito sa server na ito. Naka-off bilang default.';

  @override
  String get reportPlayback => 'Iulat ang pag-play';

  @override
  String get reportPlaybackSubtitle =>
      'Ibahagi ang kasalukuyang tinutugtog at aktibidad sa pakikinig sa server na ito. Naka-off bilang default.';

  @override
  String get fullRescan => 'Buong muling pag-scan';

  @override
  String get fullRescanSubtitle =>
      'Muling buuin ang imbentaryo ng aklatan ng server na ito';

  @override
  String get metadataEnrichment => 'Pagpapayaman ng metadata';

  @override
  String get metadataEnrichmentSubtitle =>
      'Magbasa ng limitadong bahagi ng file pagkatapos ng listahan upang punan ang mga tag at detalye ng audio. Naka-off bilang default.';

  @override
  String get favoritesYouHaveNotRevisitedLately =>
      'Mga paboritong hindi mo pa nababalikan kamakailan';

  @override
  String get feb => 'Peb';

  @override
  String get feedback => 'Puna';

  @override
  String get file => 'File';

  @override
  String get fileInformation => 'Impormasyon ng file';

  @override
  String get fileIsNoLongerAvailable =>
      'Hindi na available ang file na ito. Maaaring nailipat o natanggal ito. I-scan muli ang library at subukan ulit.';

  @override
  String get filePath => 'Path ng file';

  @override
  String files(Object done, Object total) {
    return '$done / $total file';
  }

  @override
  String files2(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file',
      one: '$count file',
    );
    return '$_temp0';
  }

  @override
  String filesChecked(Object arg1) {
    return '$arg1 file na ang nasuri…';
  }

  @override
  String get filter => 'Filter';

  @override
  String get filterByFormat => 'SALAIN AYON SA FORMAT';

  @override
  String get filterFilesSizeLimitsAndPlaylist =>
      'Mga filter ng file, limitasyon ng laki, at opsiyon sa pag-import ng talaan';

  @override
  String get filterLogs => 'Salain ang mga log…';

  @override
  String get filterNonMusicFilesFolders =>
      'Salain ang mga file at folder na hindi musika';

  @override
  String get findAndCleanUpDuplicateSongs =>
      'Hanapin at linisin ang magkakaparehong kanta';

  @override
  String get findAndRemoveDuplicateSongs =>
      'Hanapin at alisin ang magkakaparehong kanta';

  @override
  String get findSongsArtistsAlbumsFolders =>
      'Maghanap ng kanta, kumanta, album, folder…';

  @override
  String get fineTuneTheOverallGain => 'Pinuhin ang kabuuang gain';

  @override
  String get finishingMetadataEnrichment =>
      'Tinatapos ang pagdagdag ng metadata…';

  @override
  String finishingMetadataForSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tinatapos ang metadata para sa $count kanta…',
      one: 'Tinatapos ang metadata para sa $count kanta…',
    );
    return '$_temp0';
  }

  @override
  String get finishingUp => 'Tinatapos…';

  @override
  String get fix => 'Ayusin';

  @override
  String get fixMissingMetadata => 'Ayusin ang kulang na metadata';

  @override
  String get fixedBands => '31 nakapirming band';

  @override
  String fixedCenterFrequenciesWithADb(Object arg1) {
    return 'Nakapirming center frequency na may saklaw na $arg1 dB. Pindutin upang baguhin.';
  }

  @override
  String get flat => 'Pantay';

  @override
  String get flatResponse => 'Pantay na tugon';

  @override
  String get flick => 'Flick';

  @override
  String get flickCanAttemptToPreferA =>
      'Maaaring subukan ng Flick na unahin ang napiling codec sa itaas, ngunit nakasalalay ang tagumpay sa iyong aparato, headset, at bersiyon ng Android. Gumagamit ng nakatagong system API ang pagpilit sa codec at maaaring hindi gumana sa mga aparatong hindi naka-root.';

  @override
  String get flickCanReceivePlaybackHandoffsFrom =>
      'Maaaring tumanggap ang Flick ng paglilipat ng pagtugtog mula sa Latch (isa pang Moss app). Mga file path at metadata lamang ng kanta ang laman ng playback intents. Walang personal na datos na ipinagpapalitan. Ganap na lokal ang integrasyon.';

  @override
  String get flickChecksFlickPlayerSiteFor =>
      'Sinusuri ng Flick ang GitHub Releases para sa mga update kapag may koneksiyon ka';

  @override
  String get flickIsBuiltAndMaintainedBy =>
      'Iisang tao ang gumagawa at nagpapanatili ng Flick nang walang badyet. Walang koponan, pondo, o patalastas.';

  @override
  String get flickLogs => 'Mga log ng Flick';

  @override
  String get flickNoLongerHasPermissionToEditThisFile =>
      'Wala nang pahintulot ang Flick na i-edit ang file na ito. Alisin at idagdag muli ang folder nito sa Mga pagsasaayos upang payagang baguhin ito, saka subukan muli.';

  @override
  String get flickPlayer => 'Flick Player';

  @override
  String get flickPlayerDoesNotCollectStore =>
      'Hindi nangangailangan ng account ang Flick Player at hindi ito nangongolekta ng personal na impormasyon, analytics ng paggamit, ulat ng pag-crash, o advertising identifier. Hindi namin ibinebenta ang iyong datos o ipinapadala ang iyong library o kasaysayan ng pakikinig sa aming mga server. Ang mga opsyonal na integrasyon ay direktang nagpapadala ng datos sa mga serbisyong iyong i-enable; tingnan ang mga seksiyon sa ibaba.';

  @override
  String get flickPreview => 'Paunang tingin ng Flick';

  @override
  String get flickReplay => 'Flick Replay';

  @override
  String get flickScansForPlayStoreUpdates =>
      'Sinusuri ng Flick ang mga update sa Play Store kapag may koneksiyon ka';

  @override
  String get flickWillAlwaysBeFreeDonations =>
      'Laging libre ang Flick. Pinananatiling buhay ng mga donasyon ang proyekto nang walang bayad na harang o subscription.';

  @override
  String get flickWillForceYourChosenCodec =>
      'Ipipilit ng Flick ang napiling codec kapag kumonekta';

  @override
  String get flickplayer => 'FlickPlayer';

  @override
  String get floatingIsland => 'Lumulutang na isla';

  @override
  String get floatingMiniPlayer => 'Lumulutang na mini player';

  @override
  String get folder => 'Folder';

  @override
  String get folderAccessLostReselect =>
      'Nawala ang access sa folder. Idagdag muli ang folder para maibalik ang access.';

  @override
  String get folderLimit => 'LIMITASYON NG FOLDER';

  @override
  String get folderName => 'Pangalan ng folder';

  @override
  String folderOf(Object current, Object total) {
    return 'Folder $current sa $total';
  }

  @override
  String folderOf2(Object current, Object total) {
    return 'Folder $current sa $total';
  }

  @override
  String get folderSongCount => 'Bilang ng kanta sa folder';

  @override
  String get folders => 'Mga folder';

  @override
  String folders2(Object arg1) {
    return '$arg1 folder';
  }

  @override
  String get foldersScanningAndDuplicates =>
      'Mga folder, pag-scan, at magkakapareho';

  @override
  String get foldersShownPerPage => 'Mga folder na ipinapakita bawat pahina';

  @override
  String get fontScale => 'Sukat ng teksto';

  @override
  String get footerLine => 'Linya sa ibaba';

  @override
  String get forceDop => 'Mas gustuhin ang DoP';

  @override
  String get forceDopAlwaysUseDsdOver =>
      'Mas gustuhin ang DoP — ipinapadala ang DSD sa PCM carrier patungo sa USB DAC';

  @override
  String get forcePcm => 'I-convert sa PCM';

  @override
  String get forcePcmAlwaysConvertDsdTo =>
      'I-convert sa PCM — palaging kino-convert ang DSD sa PCM para sa compatibility at DSP';

  @override
  String get format => 'Format';

  @override
  String get formatControlsAreDisabledTheEngine =>
      'Naka-off ang mga kontrol sa format. Ginagamit ng engine ang default nitong format.';

  @override
  String get formatStrategy => 'Paraan ng pagpili ng format';

  @override
  String get formatStrategyAndCustomFormatControls =>
      'Aktibo ang pagpili ng format at mga kontrol sa pasadyang format.';

  @override
  String get formatStrategyIsDisabledInBit =>
      'Naka-off ang pagpili ng format sa Bit-perfect (USB DAC) mode dahil kailangang eksaktong tumugma ang sample rate. I-off ang Bit-perfect (USB DAC) upang baguhin ang mga kagustuhan sa format.';

  @override
  String get formatStrategyIsUnavailableBecauseAudio =>
      'Hindi magamit ang pagpili ng format dahil naka-off ang Format ng tunog sa Mga pagsasaayos.';

  @override
  String foundOnline(Object arg1) {
    return 'Nahanap online ang \"$arg1\".';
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
  String get freeOpenSource => 'Libre at open source';

  @override
  String get freq => 'Freq';

  @override
  String get frequency => 'Frequency';

  @override
  String get frequencyFocus => 'Pokus ng frequency';

  @override
  String get freshAdditions => 'Mga bagong dagdag';

  @override
  String from(Object sourceLabel) {
    return 'Mula sa $sourceLabel';
  }

  @override
  String get fromSquareCornersToARounded =>
      'Mula sa parisukat na sulok hanggang sa bilugang bar';

  @override
  String get fullBleedAlbumArtWithThe =>
      'Sagad-sa-gilid na larawan ng album na may kasalukuyang mala-pelikulang hitsura.';

  @override
  String get fullLibrary => 'Buong aklatan';

  @override
  String get fullLibraryAccess => 'Buong pag-access sa aklatan';

  @override
  String get fullPlayer => 'Buong player';

  @override
  String get fullScan => 'Buong pag-scan';

  @override
  String get fullSpectrum => 'Buong spectrum';

  @override
  String get fullViewCardSize => 'Laki ng card sa buong tanaw';

  @override
  String get fullViewCardSize2 => 'Laki ng card sa buong tanaw';

  @override
  String get fullscreen => 'Buong screen';

  @override
  String get fundingNativeDsdDsfPlaybackDevelopment =>
      'Pagpopondo sa pagbuo ng native DSD/DSF playback — tampok na madalas hilingin ng mga audiophile.';

  @override
  String get fxOff => 'Naka-off ang FX';

  @override
  String get fxOn => 'Naka-on ang FX';

  @override
  String get gain => 'Gain';

  @override
  String get gallery => 'Gallery';

  @override
  String get gapAboveNavigation => 'Pagitan sa ibabaw ng nabigasyon';

  @override
  String get gaplessPlayback => 'Tuloy-tuloy na pagtugtog';

  @override
  String get gaplessViewModeAndAppearance =>
      'Tuloy-tuloy na pagtugtog, mode ng tanaw, at hitsura';

  @override
  String gb(Object arg1) {
    return '$arg1 GB';
  }

  @override
  String get generatedFromYourListeningHabitsFavorites =>
      'Binuo mula sa iyong gawi sa pakikinig, mga paborito, at pinakabagong dagdag.';

  @override
  String get genre => 'Uri ng musika';

  @override
  String get geometry => 'Heometriya';

  @override
  String get getTheLatestApkFromFlick =>
      'Kunin ang pinakabagong APK mula sa flick-player.site';

  @override
  String get getYourApiCredentials => 'Kunin ang iyong API credentials';

  @override
  String get github => 'GitHub';

  @override
  String get goToAlbum => 'Pumunta sa album';

  @override
  String get goToArtist => 'Pumunta sa kumanta';

  @override
  String get goodAfternoon => 'Magandang hapon';

  @override
  String get goodEvening => 'Magandang gabi';

  @override
  String get goodMorning => 'Magandang umaga';

  @override
  String get gotIt => 'Naintindihan ko';

  @override
  String get grantBluetoothAccess => 'Payagan ang pag-access sa Bluetooth';

  @override
  String get grantedScansReadEveryVolumeDirectly =>
      'Pinayagan — direktang binabasa ng pag-scan ang bawat imbakan, kabilang ang DSD/DSF/WavPack';

  @override
  String get graphic => 'Graphic';

  @override
  String get graphicEq => 'Graphic EQ';

  @override
  String get green => 'Berde';

  @override
  String get groupingByTitleArtistThisIs =>
      'Pinapangkat ayon sa pamagat at kumanta — karaniwang mabilis ito.';

  @override
  String get groups => 'Mga pangkat';

  @override
  String groupsToRemove(Object arg1, Object arg2) {
    return '$arg1 pangkat • $arg2 aalisin';
  }

  @override
  String groupsToRemove2(Object arg1, Object toRemove) {
    return '$arg1 pangkat • $toRemove aalisin';
  }

  @override
  String get growsFurtherIfLargerSystemText =>
      'Lumalaki pa kung kailangan ng puwang ang mas malaking teksto ng sistema';

  @override
  String hAgo(Object arg1) {
    return '$arg1 oras ang nakalipas';
  }

  @override
  String get hapticFeedback => 'Tugong panginginig';

  @override
  String get hardwareUsbDac => 'Hardware (USB DAC)';

  @override
  String get hardwareVolumeIsDetectedButWrites =>
      'Natukoy ang hardware volume, ngunit nakaharang ang pagsulat habang aktibo ang direktang USB playback.';

  @override
  String get hasArtwork => 'May larawan';

  @override
  String get havingMoreThan4ButtonsMay =>
      'Maaaring sumikip ang mga label kapag higit sa 4 ang pindutan. Subukang bawasan ang pagitan ng mga pindutan sa ibaba.';

  @override
  String get heavyRotation => 'Madalas na pinakikinggan';

  @override
  String get held => 'Hinawakan';

  @override
  String get help => 'Tulong';

  @override
  String get helpManual => 'Tulong at gabay';

  @override
  String get hiResDirect => 'Direktang Hi-Res';

  @override
  String get hidden => 'Nakatago';

  @override
  String get hideLyrics => 'Itago ang lirika';

  @override
  String get hideNavigationButtonsAfterBeingIdle =>
      'Itago ang mga pindutan ng nabigasyon kapag walang ginagawa';

  @override
  String get hidePassword => 'Itago ang password';

  @override
  String get hideShortStingersRingtonesAndVoice =>
      'Itago ang maiikling tunog, ringtone, at piraso ng boses';

  @override
  String get hideTheFloatingMiniPlayerPill =>
      'Itago ang lumulutang na mini player';

  @override
  String get hideTheIndexRailAfterInactivity =>
      'Itago ang indeks sa gilid kapag walang ginagawa';

  @override
  String get hideVisualizer => 'Itago ang visualizer';

  @override
  String get hideVisualizer2 => 'Itago ang visualizer';

  @override
  String get high => 'Mataas';

  @override
  String get high120hz => 'Mataas (120Hz)';

  @override
  String get highFrequenciesOnly => 'Matataas na frequency lamang';

  @override
  String get highPass => 'High Pass';

  @override
  String get highQuality => 'Flick\'s High Quality Engine';

  @override
  String get highQualityEngine => 'Flick\'s High Quality Engine';

  @override
  String get highQualityWidelySupported => 'Mahusay, malawak ang suporta';

  @override
  String get highResolutionAptx => 'High-resolution aptX';

  @override
  String get highShelf => 'High Shelf';

  @override
  String get highestBitrateUpTo990Kbps =>
      'Pinakamataas na bitrate (hanggang 990 kbps)';

  @override
  String get highestQuality => 'Pinakamataas na sinusuportahang rate';

  @override
  String get historyCleared => 'Nabura ang kasaysayan';

  @override
  String get holdASongToUnfavorite =>
      'Diinan ang kanta upang alisin sa mga paborito';

  @override
  String get homeScreenSections => 'Mga seksiyon ng pangunahing pahina';

  @override
  String get horizontalReach => 'Pahalang na abot';

  @override
  String hourUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'oras',
      one: 'oras',
    );
    return '$_temp0';
  }

  @override
  String get howFarTheArcOpensFrom =>
      'Layo ng pagbukas ng kurba mula sa kaliwang gilid';

  @override
  String get howFarTheArcOpensFromRight =>
      'Layo ng pagbukas ng kurba mula sa kanang gilid';

  @override
  String get howMuchSideCardsShrinkAway =>
      'Pagliit ng mga card habang lumalayo sa gitna';

  @override
  String get howWeHandleYourData =>
      'Paano namin pinangangasiwaan ang iyong datos';

  @override
  String get howWideEachCardSpansAcross => 'Lapad ng bawat card sa screen';

  @override
  String get httpBasicNeedsItRecoverableStored =>
      'Naka-encrypt sa device na ito at ginagamit sa pag-sign in gamit ang HTTP Basic';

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
  String get hzTuning => '432 Hz tuning';

  @override
  String get iconSize => 'Laki ng icon';

  @override
  String identified(int count, Object note) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kanta',
      one: '$count kanta',
    );
    return 'Natukoy ang $_temp0$note.';
  }

  @override
  String get identifyAlbum => 'Kilalanin ang album';

  @override
  String get identifyAlbum2 => 'Kilalanin ang album';

  @override
  String get identifyAlbumsWithUnknownArtistOr =>
      'Kilalanin ang mga album na walang kilalang kumanta o pamagat';

  @override
  String get idle => 'Walang ginagawa';

  @override
  String get ifYouConnectYourLastFm =>
      'Kung ikokonekta mo ang Last.fm, iniimbak ng app ang iyong username, API key, shared secret, session key, at anumang pending sign-in token sa secure storage. Hindi kailanman iniimbak ang password mo sa Last.fm. Ang datos ng pagtugtog ay ipinapadala lamang sa Last.fm; hindi namin ito natatanggap o pinoproseso.';

  @override
  String get ignoreTracksUnder500Kb =>
      'Huwag isama ang mga kantang wala pang 500 KB';

  @override
  String get ignoreTracksUnder60Seconds =>
      'Huwag isama ang mga kantang wala pang 60 segundo';

  @override
  String get immersive => 'Immersive';

  @override
  String get immersiveFullViewTimer => 'Timer ng buong immersive na tanaw';

  @override
  String importFailed(Object e) {
    return 'Hindi ma-import: $e';
  }

  @override
  String get importM3uM3u8 => 'Mag-import ng M3U/M3U8';

  @override
  String get importM3uM3u8Playlists => 'Mag-import ng mga talaang M3U/M3U8';

  @override
  String get importPresetFile => 'Mag-import ng file ng preset';

  @override
  String imported(Object arg1) {
    return 'Na-import ang \"$arg1\"';
  }

  @override
  String get importedArtIsSavedInsideThe =>
      'Naka-save sa app ang na-import na larawan at isinabay sa bawat kanta sa album na ito.';

  @override
  String get importedArtIsSavedInsideThe2 =>
      'Naka-save sa app ang na-import na larawan para lamang sa kantang ito.';

  @override
  String get importedPreset => 'Na-import na preset';

  @override
  String importedWithSongs(Object arg1, Object arg2, Object unmatchedText) {
    return 'Na-import ang \"$arg1\" na may $arg2 kanta.$unmatchedText';
  }

  @override
  String get impulseResponse => 'Impulse response';

  @override
  String get inAppUpdates => 'Mga update sa loob ng app';

  @override
  String inLabel(Object folder) {
    return 'sa $folder';
  }

  @override
  String inYourLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kanta',
      one: '$count kanta',
    );
    return '$_temp0 sa iyong aklatan';
  }

  @override
  String get inactive => 'Hindi aktibo';

  @override
  String get incredibleOverAMonthOfDaily =>
      'Kahanga-hanga — mahigit isang buwang araw-araw na pakikinig.';

  @override
  String get info2 => 'Impormasyon';

  @override
  String get initializing => 'Inihahanda…';

  @override
  String get inkCardWithTheReplaySignature =>
      'Card na tila tinta, may natatanging diin ng Replay';

  @override
  String get inputGain => 'Input gain';

  @override
  String get insertIntoTheCurrentQueueFallBackToResults =>
      'Isingit sa kasalukuyang pila, gamitin ang mga resulta kung hindi maaari';

  @override
  String get inst => 'Inst';

  @override
  String get instructions => 'Mga tagubilin';

  @override
  String get instrumental => 'Instrumental';

  @override
  String get integrations => 'Mga integrasyon';

  @override
  String get interactiveEq => 'Interaktibong EQ';

  @override
  String get interactiveTutorial => 'Interaktibong gabay';

  @override
  String get interfaceClaimed => 'Nakuha ang interface';

  @override
  String get interfaceLabel => 'Itsura';

  @override
  String get invalidToken => 'Hindi wastong token';

  @override
  String isOfflineRetainedSongsStillListed(Object folder) {
    return 'Walang koneksiyon ang $folder — nakalista pa rin ang mga napanatiling kanta';
  }

  @override
  String get isochronousUsb => 'Flick\'s Bit-Perfect Engine';

  @override
  String get itemSpacing => 'Pagitan ng mga item';

  @override
  String items(Object count) {
    return '$count item';
  }

  @override
  String get jan => 'Ene';

  @override
  String get jellyfin => 'Jellyfin';

  @override
  String get jellyfinEmby => 'Jellyfin · Emby';

  @override
  String get jul => 'Hul';

  @override
  String get jumpBackIn => 'Balikan ang pakikinig';

  @override
  String get jumpToTheFlickListingAnd =>
      'Pumunta sa pahina ng Flick at mag-update mula roon';

  @override
  String get jun => 'Hun';

  @override
  String get justAudioExoplayer => 'Standard (just_audio)';

  @override
  String get justAudioExoplayerDefault => 'Standard (just_audio) (default)';

  @override
  String get justNow => 'Ngayon lang';

  @override
  String get karaokeEffect => 'Karaoke effect';

  @override
  String get karaokePreview => 'Paunang tingin ng karaoke';

  @override
  String kb(Object arg1) {
    return '$arg1 KB';
  }

  @override
  String get keepAll => 'Itira lahat';

  @override
  String get keepEditing => 'Magpatuloy sa pag-edit';

  @override
  String get keepItGoingOpenTomorrowTo =>
      'Ituloy mo lang. Buksan bukas para madagdagan ng isang araw.';

  @override
  String get keepListeningWithFlick => 'Patuloy na makinig sa Flick';

  @override
  String get keepMiniPlayerAndNavVisible =>
      'Panatilihing nakikita ang mini player at nabigasyon';

  @override
  String get keepPlaybackPausedWhenADevice =>
      'Panatilihing naka-pause kapag muling kumonekta ang aparato';

  @override
  String get keepPlayingOnQuit => 'Ituloy ang pagtugtog kapag lumabas';

  @override
  String get keepRelativeLevelsInsideEachAlbum =>
      'Panatilihin ang relative na loudness sa loob ng album habang binabawasan ang pag-adjust ng volume';

  @override
  String get keepTheSessionMovingOrHead =>
      'Ituloy ang pakikinig o bumalik agad sa player.';

  @override
  String get keepYourReplay => 'Itabi ang iyong Replay.';

  @override
  String keeping(Object type, Object br) {
    return 'Ititira • $type • $br';
  }

  @override
  String keepingOfToRemove(Object keptCount, Object arg1, Object removeCount) {
    return 'Ititira ang $keptCount sa $arg1 • $removeCount aalisin';
  }

  @override
  String get keepingThisVersion => 'Ititira ang bersiyong ito';

  @override
  String get keepsBitPerfectAudioAliveIn =>
      'Pinananatiling tumutugtog ang bit-perfect sa background';

  @override
  String get keepsSoftwareVolumeAndDspActive =>
      'Pinananatiling aktibo ang software volume at DSP sa shared path ng DAP.';

  @override
  String get keptInSecureStorageToRe =>
      'Ligtas na nakaimbak upang makapag-sign in muli kapag nag-expire ang token';

  @override
  String keptWillBeRemoved(Object keptCount, Object removeCount) {
    return '$keptCount ititira • $removeCount aalisin';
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
  String get labelOrganization => 'Label / Organisasyon';

  @override
  String get landscape => 'Landscape';

  @override
  String get landscapeLayoutReset => 'Na-reset ang landscape layout';

  @override
  String get language => 'Wika';

  @override
  String get languageSectionDescription =>
      'Piliin ang wikang gagamitin sa aplikasyon.';

  @override
  String get languageSystemDefault => 'Wika ng aparato';

  @override
  String get languageChoose => 'Pumili ng wika';

  @override
  String get languageAvailable => 'Mga available na wika';

  @override
  String get languageSearchHint => 'Maghanap ng wika';

  @override
  String get languageNoMatches => 'Walang nahanap na wika';

  @override
  String get languageSaveFailed =>
      'Hindi ma-save ang piniling wika. Subukan ulit.';

  @override
  String languageSystemDefaultDescription(String language) {
    return 'Sinusundan ang wika ng device: $language';
  }

  @override
  String get lastFm => 'Last.fm';

  @override
  String get lastFmConfiguration => 'Pagsasaayos ng Last.fm';

  @override
  String get lastFmConnected => 'Nakakonekta ang Last.fm';

  @override
  String get lastFmConnected2 => 'Nakakonekta na ang Last.fm!';

  @override
  String get lastFmListenbrainzScrobbling =>
      'Pag-scrobble sa Last.fm at ListenBrainz';

  @override
  String get lastFmScrobbling => 'Pag-scrobble sa Last.fm';

  @override
  String get lastPick => 'Huling pili';

  @override
  String get lastUpdated => 'Huling na-update';

  @override
  String get lastWeek => 'Nakaraang linggo';

  @override
  String get lateNightSessions => 'Pakikinig sa hatinggabi';

  @override
  String get latestArrivalsFromYourLibrary =>
      'Mga pinakabagong dagdag sa iyong aklatan';

  @override
  String get latestUpdate => 'Pinakabagong update';

  @override
  String get layered => 'Patong-patong';

  @override
  String get layoutMode => 'Mode ng ayos';

  @override
  String get layoutModeSizingAndQuickActions =>
      'Mode ng ayos, laki, at mabilisang aksiyon';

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
  String get ldacBitsPerSample => 'LDAC bits bawat sample';

  @override
  String get leLsbLittleEndianSubslotLsb =>
      'LE-LSB — little-endian subslot, LSB muna';

  @override
  String get leMsbLittleEndianSubslotMsb =>
      'LE-MSB — little-endian subslot, MSB muna';

  @override
  String get leaveEmptyToKeepTheCurrent =>
      'Iwang walang laman upang panatilihin ang kasalukuyang mga kredensiyal';

  @override
  String get left => 'Kaliwa';

  @override
  String get leftBottom => 'Kaliwa (ibaba)';

  @override
  String get leftBottomButton => 'Kaliwang pindutan (ibaba)';

  @override
  String get leftTop => 'Kaliwa (itaas)';

  @override
  String get leftTopButton => 'Kaliwang pindutan (itaas)';

  @override
  String get length => 'Tagal:';

  @override
  String get lengthOfTheOverlap => 'Tagal ng pagsasapaw';

  @override
  String lengthS(Object arg1) {
    return 'Tagal ${arg1}s';
  }

  @override
  String get letAndroidChooseTheBestCodec =>
      'Hayaang piliin ng Android ang pinakamahusay na codec';

  @override
  String get letAndroidChooseTheOutputDevice =>
      'Hayaang piliin ng Android ang output device';

  @override
  String get letAndroidNegotiateTheCodecAutomatically =>
      'Hayaang awtomatikong pagkasunduan ng Android ang codec';

  @override
  String get letOboePickTheBestApi =>
      'Hayaang piliin ng Oboe ang pinakamahusay na API. AAudio muna, saka OpenSL ES bilang pamalit.';

  @override
  String get letTheSystemDecideBestBattery =>
      'Hayaang magpasya ang sistema — pinakamatipid sa baterya';

  @override
  String get letsFlickScanYourEntireLibrary =>
      'Pinapayagan ang Flick na direktang i-scan ang buong aklatan, kabilang ang DSD/DSF/WavPack na itinatago ng ilang aparato sa media index ng sistema';

  @override
  String get level => 'Antas';

  @override
  String get libraryEmptied => 'Naalis ang laman ng aklatan';

  @override
  String get libraryGlanceCard => 'Sulyap sa aklatan';

  @override
  String get libraryLabel => 'Aklatan';

  @override
  String get licenses => 'Mga lisensiya';

  @override
  String get light => 'Maliwanag';

  @override
  String likedSongs(Object arg1) {
    return '$arg1 nagustuhang kanta';
  }

  @override
  String get likedSongsLiveHere => 'Narito ang mga nagustuhan mong kanta';

  @override
  String get likesAndReplaysBlendedTogether =>
      'Halo ng mga gusto mo at paulit-ulit mong pinakikinggan';

  @override
  String get limit => 'Limitasyon';

  @override
  String get limitPositiveGainSoTheLevel =>
      'Limitahan ang positibong gain upang hindi lumampas sa full scale';

  @override
  String get limiter => 'Limiter';

  @override
  String get limiterOff => 'Naka-off ang limiter';

  @override
  String get limiterOn => 'Naka-on ang limiter';

  @override
  String get line => 'Linya';

  @override
  String lineOf(Object arg1, Object arg2) {
    return 'Linya $arg1 sa $arg2';
  }

  @override
  String lineOfWords(
    Object arg1,
    Object arg2,
    Object captured,
    Object segmentCount,
  ) {
    return 'Linya $arg1 sa $arg2  ·  $captured/$segmentCount salita';
  }

  @override
  String get lineThickness => 'Line Thickness';

  @override
  String get lineThicknessDescription =>
      'Adjust how thick the progress line appears.';

  @override
  String get linear => 'Linear';

  @override
  String get lines => 'Mga linya';

  @override
  String lines2(Object arg1) {
    return '$arg1 linya';
  }

  @override
  String get linkReady => 'Handa na ang link';

  @override
  String linkedToThisSong(Object arg1) {
    return 'Naiugnay ang \"$arg1\" sa kantang ito.';
  }

  @override
  String get list => 'Listahan';

  @override
  String get listAvailableLocalAudioOutputDevices =>
      'Ilista ang mga lokal na audio output device na magagamit';

  @override
  String get listenbrainz => 'ListenBrainz';

  @override
  String get listenbrainzConnected => 'Nakakonekta ang ListenBrainz';

  @override
  String get listenbrainzConnected2 => 'Nakakonekta na ang ListenBrainz!';

  @override
  String get listeningHours => 'Mga oras ng pakikinig';

  @override
  String listeningToByOnFlick(Object arg1, Object arg2) {
    return 'Pinakikinggan ang $arg1 ni $arg2 sa Flick';
  }

  @override
  String get littleEndianSubslotLsbFirstBits =>
      'Little-endian subslot, LSB-first na mga bit';

  @override
  String get littleEndianSubslotMsbFirstBits =>
      'Little-endian subslot, MSB-first na mga bit';

  @override
  String get livePreview => 'Live na paunang tingin';

  @override
  String get livingOrnament => 'Gumagalaw na palamuti';

  @override
  String get loadAJsonOrTxtPreset => 'Mag-load ng JSON o TXT preset';

  @override
  String get loadAnImpulseResponseForRoom =>
      'Mag-load ng impulse response para sa room reverb, crossfeed, cabinet, o correction.';

  @override
  String get loadIr => 'Mag-load ng IR';

  @override
  String loadedIr(Object displayName) {
    return 'Na-load na IR: $displayName';
  }

  @override
  String get loadingArtwork => 'Nilo-load ang larawan';

  @override
  String get loadingArtwork2 => 'Nilo-load ang larawan…';

  @override
  String get loadingFavoritesRecentSessionsGenerated =>
      'Nilo-load ang mga paborito, kamakailang sesyon, mga binuong halo, at mga talaan ng kanta.';

  @override
  String get loadingPatchNotes => 'Nilo-load ang mga tala ng pagbabago...';

  @override
  String get loadingReplay => 'Nilo-load ang Replay';

  @override
  String get loadingSession => 'Nilo-load ang sesyon...';

  @override
  String get localData => 'Lokal na datos';

  @override
  String get locked => 'Naka-lock';

  @override
  String get logFrequencyControl => 'Kontrol ng log-frequency';

  @override
  String get logs => 'Mga log';

  @override
  String get logsCopied => 'Nakopya ang mga log';

  @override
  String get longPress => 'Matagal na pindot';

  @override
  String get longSongTitles => 'Mahahabang pamagat ng kanta';

  @override
  String get look => 'Hitsura';

  @override
  String get lookingForTheLatestFlickRelease =>
      'Kasalukuyang hinahanap ang pinakabagong release ng Flick';

  @override
  String get lookingForTheLatestPlayStore =>
      'Kasalukuyang hinahanap ang pinakabagong update sa Play Store';

  @override
  String get lossless => ' Lossless';

  @override
  String get losslessQualityPreservedDuringConversion =>
      'Napananatili ang lossless data habang nagko-convert';

  @override
  String get low => 'Mababa';

  @override
  String get lowAndHighFrequenciesScoopedMids =>
      'Mababa at mataas na frequency, binawasang mid';

  @override
  String get lowFrequenciesOnly => 'Mabababang frequency lamang';

  @override
  String get lowLatencyGoodQuality => 'Mababang latency, mahusay na bitrate';

  @override
  String get lowLatencyMode => 'Mode na mababa ang latency';

  @override
  String get lowPass => 'Low Pass';

  @override
  String get lowShelf => 'Low Shelf';

  @override
  String get lrclib => 'LRCLib';

  @override
  String get lyricsPlus => 'LyricsPlus';

  @override
  String get searchingOtherLyricsSources => 'Naghahanap sa iba pang source…';

  @override
  String get lyric => 'Lirika';

  @override
  String get lyrics => 'Lirika';

  @override
  String get lyricsPreview => 'Paunang tingin ng lirika';

  @override
  String lyricsSavedFromSource(String source) {
    return 'Na-save ang lirika mula sa $source.';
  }

  @override
  String lyricsSourceUnavailable(String source) {
    return 'Hindi maabot ang $source. Subukan muli o pumili ng ibang source.';
  }

  @override
  String lyricsSourceRateLimited(String source) {
    return 'Naabot ang limitasyon ng $source. Subukan mamaya o pumili ng ibang source.';
  }

  @override
  String get betterLyrics => 'Better Lyrics';

  @override
  String get kugou => 'KuGou';

  @override
  String get qqMusic => 'QQ Music';

  @override
  String get betterLyricsKeyRequired =>
      'Wala sa cache ng Better Lyrics ang awit na ito at nangangailangan ito ng API key. Pumili ng ibang source.';

  @override
  String get lyricsExported => 'Na-save ang lirika.';

  @override
  String get lyricsEmbedded => 'Naka-embed ang lirika sa audio file.';

  @override
  String get lyricsEmbeddedButCouldNotVerify =>
      'Naka-embed ang lirika, ngunit hindi ito ma-verify.';

  @override
  String get couldNotEmbedLyrics => 'Hindi ma-embed ang lirika sa file na ito.';

  @override
  String get thisSongCannotStoreEmbeddedLyrics =>
      'Hindi kayang mag-imbak ng naka-embed na lirika ang awit na ito. Mag-save ng .lrc file sa halip.';

  @override
  String get embedLyrics => 'I-embed ang lirika';

  @override
  String get embedTimingsWarning =>
      'Hindi kayang panatilihin ng file format na ito ang mga timestamp ng lirika. I-embed ang plain na lirika nang walang timestamp?';

  @override
  String get embedWithoutTimings => 'I-embed nang walang timestamp';

  @override
  String get saveLyricsFile => 'I-save ang lyric file';

  @override
  String get tryAnotherSource => 'Subukan ang ibang source';

  @override
  String get romanizeLyrics => 'I-romanize ang lirika';

  @override
  String get showRomanizationUnderKoreanAnd =>
      'Ipakita ang pagbasa sa ilalim ng Korean, Japanese, at Chinese na lirika.';

  @override
  String get lyricsSavingBehavior => 'Paraan ng pag-save ng lirika';

  @override
  String get lyricsSyncHelp => 'Tulong sa pagsabay ng lirika';

  @override
  String get lyricsSyncStudio => 'Studio ng pagsabay ng lirika';

  @override
  String get lyricsText => 'Teksto ng lirika';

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
    return '$arg1 minuto ang nakalipas';
  }

  @override
  String get madeForYou => 'Para sa iyo';

  @override
  String get makeup => 'Makeup';

  @override
  String get manual => 'Manual';

  @override
  String get manualOrder => 'Manwal na ayos';

  @override
  String get manualQueue => 'Manwal na pila';

  @override
  String get manufacturer => 'Tagagawa';

  @override
  String get mar => 'Mar';

  @override
  String get masterBypassed => 'Nilalaktawan ang master';

  @override
  String get matchAudioFilename => 'Itugma ang pangalan ng audio file';

  @override
  String matchByArtistAlbumAndTrack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count file',
      one: '$count file',
    );
    return 'Itugma ang $_temp0 ayon sa kumanta, album at tagal ng kanta';
  }

  @override
  String get matchEqToYourHeadphoneModel =>
      'Itugma ang EQ sa modelo ng iyong headphone';

  @override
  String get matchNavigation => 'Itugma sa nabigasyon';

  @override
  String get matches => 'Mga tugma';

  @override
  String maxB(Object arg1) {
    return 'Hanggang $arg1 B';
  }

  @override
  String get maximumAudioQuality => 'Pinakamataas na LDAC bitrate (990 kbps)';

  @override
  String get maximumSmoothnessUsesMoreBattery =>
      'Pinakamakinis — mas malakas sa baterya';

  @override
  String get may => 'May';

  @override
  String get may42026 => 'Disyembre 4, 2026';

  @override
  String get mayStopInTheBackgroundOn =>
      'Maaaring huminto sa background sa ilang aparato';

  @override
  String mb(Object arg1) {
    return '$arg1 MB';
  }

  @override
  String get media => 'Media';

  @override
  String get medium => 'Katamtaman';

  @override
  String get menu => 'Talaan';

  @override
  String get metadata => 'Metadata';

  @override
  String get multiArtistSupport => 'Suporta sa Maraming Artist';

  @override
  String get artistGrouping => 'Pagpapangkat ng Artist';

  @override
  String get recognizeMultipleArtists => 'Kilalanin ang Maraming Artist';

  @override
  String get recognizeMultipleArtistsSubtitle =>
      'Pagsama-samahin ang mga kolaborasyon sa ilalim ng bawat artist. Hindi mababago ang iyong mga file at tag.';

  @override
  String get artistSeparators => 'Mga Separator ng Artist';

  @override
  String get artistSeparatorsSubtitle =>
      'Piliin kung aling separator ang gagamitin para hatiin ang isang credit sa maraming artist.';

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
  String get customSeparators => 'Mga Custom na Separator';

  @override
  String get customSeparatorsSubtitle =>
      'Mga karagdagang separator, isa bawat entry.';

  @override
  String get addCustomSeparator => 'Magdagdag ng Custom na Separator';

  @override
  String get customSeparatorHint => 'Ilagay ang separator';

  @override
  String get noCustomSeparators => 'Walang custom na separator';

  @override
  String get artistNameExceptions => 'Mga Exception sa Pangalan ng Artist';

  @override
  String get artistNameExceptionsSubtitle =>
      'Mga pangalang may separator na dapat manatiling buo.';

  @override
  String get addArtistNameException => 'Magdagdag ng Pangalan ng Artist';

  @override
  String get artistNameExceptionHint => 'hal. Tyler, The Creator';

  @override
  String get noArtistNameExceptions => 'Walang exception';

  @override
  String get multiArtistLibraryOnly =>
      'Binabago lamang ng mga setting na ito kung paano ipinapangkat ng Flick ang iyong library. Hindi binabago ang mga audio file.';

  @override
  String get resetMultiArtistSettings => 'I-reset sa Default';

  @override
  String get resetMultiArtistSettingsSubtitle =>
      'Ibalik ang semicolon grouping at alisin ang mga custom separator at exception.';

  @override
  String get resetMultiArtistSettingsMessage =>
      'Mga kagustuhan lamang sa pagpapangkat ng artist ang ni-reset. Hindi nababago ang iyong library at mga audio file.';

  @override
  String get metropolitan => 'Kalungsuran';

  @override
  String mhz(Object arg1) {
    return '$arg1 MHz';
  }

  @override
  String get mid => 'Mid';

  @override
  String get midFrequenciesOnly => 'Mga mid frequency lamang';

  @override
  String get midnightCityDreams => 'Panaginip ng lungsod sa hatinggabi';

  @override
  String get midnightDreams => 'Mga panaginip sa hatinggabi';

  @override
  String get milestone => 'Yugto ng tagumpay';

  @override
  String get milestones => 'Mga yugto ng tagumpay';

  @override
  String min(Object arg1) {
    return '$arg1 min';
  }

  @override
  String get miniPlayer => 'Mini player';

  @override
  String get miniPlayerAppearance => 'Hitsura ng mini player';

  @override
  String get miniPlayerDefaultsRestored =>
      'Naibalik ang default ng mini player';

  @override
  String get miniPlayerHeight => 'Taas ng mini player';

  @override
  String get miniPlayerLayout => 'Ayos ng mini player';

  @override
  String get minimal => 'Payak';

  @override
  String get minimize => 'Paliitin';

  @override
  String get minimserverServiioKodi => 'MinimServer · Serviio · Kodi';

  @override
  String get mirrored => 'Nakasalamin';

  @override
  String get mitLicenseCopyrightC2026Flick =>
      '\nMIT License\n\nCopyright (c) 2026 Flick Player Contributors\n\nPermission is hereby granted, free of charge, to any person obtaining a copy\nof this software and associated documentation files (the \"Software\"), to deal\nin the Software without restriction, including without limitation the rights\nto use, copy, modify, merge, publish, distribute, sublicense, and/or sell\ncopies of the Software, and to permit persons to whom the Software is\nfurnished to do so, subject to the following conditions:\n\nThe above copyright notice and this permission notice shall be included in all\ncopies or substantial portions of the Software.\n\nTHE SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR\nIMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,\nFITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE\nAUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER\nLIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,\nOUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE\nSOFTWARE.\n';

  @override
  String get mix => 'Halo';

  @override
  String mix2(Object arg1) {
    return 'Halo $arg1';
  }

  @override
  String get mixer => 'Mixer';

  @override
  String get mixerManagement => 'Pamamahala ng mixer';

  @override
  String moAgo(Object arg1) {
    return '$arg1 buwan ang nakalipas';
  }

  @override
  String get mod => 'Mod';

  @override
  String get moderate => 'Katamtaman';

  @override
  String get mono => 'Mono';

  @override
  String get monthly => 'Buwanan';

  @override
  String get more => 'Higit pa';

  @override
  String more2(Object arg1, Object arg2) {
    return '$arg1 + $arg2 pa';
  }

  @override
  String get moreActions => 'Iba pang aksiyon';

  @override
  String get moreArtists => 'Iba pang kumanta';

  @override
  String get moreArtists2 => 'Iba pang kumanta';

  @override
  String get moreExportOptions => 'Iba pang opsiyon sa pag-export';

  @override
  String moreFrom(Object arg1) {
    return 'Higit pa mula sa $arg1';
  }

  @override
  String get moreFromArtist => 'Iba pa mula sa kumanta';

  @override
  String get moreFromArtist2 => 'Iba pa mula sa kumanta';

  @override
  String moreTo(Object arg1, Object arg2) {
    return '$arg1 pa upang maabot ang $arg2';
  }

  @override
  String moreToUnlock(Object remaining, Object unit) {
    return '$remaining $unit pa upang makamit.';
  }

  @override
  String get mossEcosystem => 'Ekosistema ng Moss';

  @override
  String get mostDlnaServersNeedNoPassword =>
      'Hindi kailangan ng password ang karamihan sa mga DLNA server';

  @override
  String get mostPlayed => 'Pinakamadalas patugtugin';

  @override
  String mostReplayed(Object arg1) {
    return 'Pinakamadalas ulitin · $arg1';
  }

  @override
  String get motionArtInBitPerfect => 'Motion Art sa bit-perfect';

  @override
  String get motionArtIsReplacedWhileBit =>
      'Pinapalitan ang motion art habang aktibo ang bit-perfect output';

  @override
  String get motionArtPlaysDuringBitPerfect =>
      'Gumagana ang motion art habang bit-perfect ang tunog (maaaring makagambala sa pagtugtog sa ilang DAP)';

  @override
  String get motionArtRefreshed => 'Na-refresh ang motion art';

  @override
  String get moveEveryStampedLyricForwardOr =>
      'Sabay-sabay na iusog pasulong o paatras ang lahat ng lirikang may oras.';

  @override
  String get movement => 'Paggalaw';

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
  String get multiFilterBands => 'Mga band na may maraming filter';

  @override
  String musicFolders(Object arg1) {
    return '$arg1 folder ng musika';
  }

  @override
  String get mute => 'Patahimikin';

  @override
  String my(Object arg1) {
    return 'Aking $arg1';
  }

  @override
  String nDb(Object arg1, Object arg2) {
    return '$arg1%\n$arg2 dB';
  }

  @override
  String get nameAZ => 'Pangalan (A-Z)';

  @override
  String narrow(Object amount) {
    return '$amount% makitid';
  }

  @override
  String get nativeDsd => 'Native DSD';

  @override
  String get nativeDsdExperimental => 'Mas gustuhin ang native DSD';

  @override
  String get nativeDsdExperimentalMayBeBuggy =>
      'Mas gustuhin ang native DSD — ipinapadala ang raw DSD sa compatible na DAC; bumabalik sa DoP o PCM kung hindi available';

  @override
  String get nativeFlickPresetFormat => 'Native na format ng preset ng Flick';

  @override
  String get naturalEqualizerFeelResponsiveYetSmooth =>
      'Natural na pakiramdam ng equalizer — mabilis tumugon ngunit makinis';

  @override
  String get natureAmbient => 'Himig ng kalikasan';

  @override
  String get navidromeAirsonicGonic => 'Navidrome · Airsonic · Gonic';

  @override
  String get navigationAppearance => 'Hitsura ng nabigasyon';

  @override
  String get navigationBar => 'Bar ng nabigasyon';

  @override
  String get navigationDefaultsRestored => 'Naibalik ang default ng nabigasyon';

  @override
  String get needsMetadata => 'Kailangan ng metadata';

  @override
  String negotiated(Object arg1) {
    return 'Napagkasunduan: $arg1';
  }

  @override
  String get neonLimeWithSignalOrangeReplay =>
      'Neon na dayap na may signal-orange na diin ng Replay';

  @override
  String get neonNights => 'Mga gabing neon';

  @override
  String get neonPulse => 'Tibok ng neon';

  @override
  String get neonSkyline => 'Abot-tanaw na neon';

  @override
  String get network => 'Network';

  @override
  String get networkSources => 'Mga source sa network';

  @override
  String neutral(Object amount) {
    return '$amount% neutral';
  }

  @override
  String get neverSynced => 'Hindi pa nai-sync';

  @override
  String get newLabel => 'Bago';

  @override
  String get next => 'Susunod';

  @override
  String get nextSong => 'Susunod na kanta';

  @override
  String get nextSong2 => 'Susunod na kanta';

  @override
  String nextToGo(Object arg1, Object remaining, Object unit) {
    return 'Susunod: $arg1 — $remaining $unit na lang';
  }

  @override
  String get nextcloudOwncloudSabredav => 'Nextcloud · ownCloud · SabreDAV';

  @override
  String get night => 'Gabi';

  @override
  String get no => 'Hindi';

  @override
  String get noAchievementsYetKeepListening =>
      'Wala pang nakamit — patuloy na makinig';

  @override
  String get noAlbumDataYet => 'Wala pang datos ng album';

  @override
  String get noAlbumsFound => 'Walang nahanap na album';

  @override
  String get noAppleMusicReleaseFoundTry =>
      'Walang nahanap na release sa Apple Music. Subukang baguhin ang pangalan ng kumanta o album at maghanap muli.';

  @override
  String get noArtistsFound => 'Walang nahanap na kumanta';

  @override
  String noArtistsMatch(Object _searchQuery) {
    return 'Walang kumantang tugma sa \"$_searchQuery\"';
  }

  @override
  String get noAudioWasFoundIfThis =>
      'Walang nahanap na tunog. Kung may musika ang folder na ito, maaaring nakatago ito dahil sa .nomedia file, o hindi pa na-index ng Android. Subukang i-on ang masusing pag-scan, o alisin ang .nomedia file at mag-scan muli.';

  @override
  String get noCastingDevicesFoundMakeSure =>
      'Walang nahanap na aparato para sa pag-cast. Tiyaking nasa iisang network ang telepono at receiver.';

  @override
  String get noCategoriesSelected => 'Walang napiling kategorya';

  @override
  String get noChangelogNotesForThisVersion =>
      'Wala pang tala ng pagbabago para sa bersiyong ito.';

  @override
  String get noCustomAlbumArtIsSet =>
      'Wala pang itinakdang pasadyang larawan ng album.';

  @override
  String get noCustomPresetsYet => 'Wala pang pasadyang preset.';

  @override
  String get noDuplicatesFound => 'Walang nahanap na magkakapareho';

  @override
  String get noFavoritesYet => 'Wala pang mga paborito';

  @override
  String get noFeaturedTrackYet => 'Wala pang tampok na kanta';

  @override
  String get noFiltersFoundInPresetFile =>
      'Walang nahanap na filter sa file ng preset.';

  @override
  String get noFoldersAdded => 'Wala pang naidagdag na folder';

  @override
  String get noHistoryYet => 'Wala pang kasaysayan';

  @override
  String get noInternetConnectionPleaseCheckYour =>
      'Walang koneksiyon sa internet. Suriin ang iyong network at subukan muli.';

  @override
  String get noLibraryFilesForThisAlbum =>
      'Walang nahanap na file sa aklatan para sa album na ito.';

  @override
  String get noLogsYet => 'Wala pang mga log.';

  @override
  String get noLyricsFoundOnlineForThis =>
      'Walang nahanap na lirika online para sa kantang ito.';

  @override
  String get noLyricsYet => 'Wala pang lirika';

  @override
  String get noMatchFound => 'Walang nahanap na tugma';

  @override
  String get noMatches => 'Walang tugma.';

  @override
  String noMatchesFor(Object _query) {
    return 'Walang tugma sa \"$_query\"';
  }

  @override
  String get noMatchesFound => 'Walang nahanap na tugma';

  @override
  String get noMatchesTryFewerWordsOr =>
      'Walang tugma. Bawasan ang mga salita o maghanap online.';

  @override
  String get noMusicYet => 'boss, hinahangin tayo rito ha?';

  @override
  String get noNewAdditionsYet => 'Wala pang bagong dagdag';

  @override
  String get noNewUpdateFound => 'Walang nahanap na bagong update.';

  @override
  String get noOnlineArtworkFound => 'Walang nahanap na larawan online';

  @override
  String get noOutputDevicesAvailable => 'Walang magagamit na output device.';

  @override
  String get noPatchNotesAvailableYet => 'Wala pang mga tala ng pagbabago.';

  @override
  String get noPlaybackYet => 'Wala pang pagtugtog';

  @override
  String get noPlaylistsYet => 'Wala pang talaan ng kanta';

  @override
  String get noPlaylistsYet2 => 'Wala pang talaan ng kanta';

  @override
  String get noPlaylistsYetNcreateOneIn =>
      'Wala pang talaan ng kanta.\nGumawa sa tab ng Mga talaan ng kanta.';

  @override
  String get noRankingDataYet => 'Wala pang datos ng pagraranggo';

  @override
  String noResultsFor(Object query) {
    return 'Walang resulta para sa \"$query\"';
  }

  @override
  String noResultsFoundFor(Object query) {
    return 'Walang nahanap na resulta para sa \"$query\".';
  }

  @override
  String get noRipData => 'Walang datos ng rip';

  @override
  String get noScanResultsYet => 'Wala pang resulta ng pag-scan';

  @override
  String get noServerPlaylistsFound =>
      'Walang nahanap na talaan ng kanta sa server';

  @override
  String get noServersConnected => 'Walang nakakonektang server';

  @override
  String get noSongsFound => 'Walang nahanap na kanta';

  @override
  String get noSongsInThisPlaylist => 'Walang kanta sa talaang ito';

  @override
  String get noUpcomingQueueItemsYet => 'Wala pang susunod na item sa pila.';

  @override
  String get noUpdateAvailable => 'Walang bagong update';

  @override
  String get noUrbData => 'Walang datos ng URB';

  @override
  String get noUsbAudioDevicesFound => 'Walang nahanap na USB audio device';

  @override
  String get noWordTimingYetAutoFill =>
      'Wala pang oras ng bawat salita. Pantay na inilalatag ng awtomatikong pagpuno ang mga salita bilang panimula — o itala ang mga ito sa Word Sync mode.';

  @override
  String get nocturnal => 'Panggabi';

  @override
  String get none => 'Wala';

  @override
  String get normalizeEachTrackToMatchLoudness =>
      'Panatilihing mas pare-pareho ang perceived loudness ng mga kanta para bawasan ang pag-adjust ng volume';

  @override
  String get notAnAlacFile => 'Hindi ito ALAC file';

  @override
  String get notAvailableInBitPerfectMode =>
      'Hindi magagamit sa bit-perfect mode';

  @override
  String get notGrantedEnableSoScansCover =>
      'Hindi pa pinapayagan — i-on upang maisama sa pag-scan ang DSD/DSF/WavPack na maaaring malaktawan ng system index';

  @override
  String get notHeld => 'Hindi hawak';

  @override
  String get notRecommendedForNormalUsageDsd =>
      'Hindi inirerekomenda sa karaniwang paggamit. Hindi matatag ang DSD playback at maaaring magdulot ng mga putol sa tunog.';

  @override
  String get notRegistered => 'Hindi nakarehistro';

  @override
  String get notSet => 'Hindi nakatakda';

  @override
  String get notStampedYet => 'Wala pang oras';

  @override
  String get notVerified => 'Hindi pa napatunayan';

  @override
  String get notch => 'Notch';

  @override
  String get notchDepth => 'Lalim ng notch';

  @override
  String get noticeableTintingFromAlbumArt =>
      'Kapansin-pansing tint mula sa larawan ng album.';

  @override
  String get nov => 'Nob';

  @override
  String get now => 'Ngayon';

  @override
  String get nowPlaying => 'Kasalukuyang tumutugtog';

  @override
  String get nowPlaying2 => 'Kasalukuyang tumutugtog';

  @override
  String get numberOnArt => 'Numero sa larawan';

  @override
  String get oceanWaves => 'Mga alon ng dagat';

  @override
  String get oct => 'Okt';

  @override
  String get off => 'Naka-off';

  @override
  String get offCropsToFillTheSquare =>
      'Kapag naka-off, kino-crop upang punan ang parisukat; kapag naka-on, ini-stretch ang larawan hanggang sa mga gilid';

  @override
  String get offline => 'Walang koneksiyon';

  @override
  String get onAndroidTheStandardJustAudio =>
      'Sa Android, inilalapat na ng Standard (just_audio) ang mga native na katumbas ng EQ, dynamics, balanse, at spatial FX sa mga suportadong aparato. Flick\'s High Quality Engine pa rin ang nagbibigay ng pinakatumpak na bersiyon ng mga kontrol na ito, kaya tantiyang katumbas lamang ang ilang resulta sa Android.';

  @override
  String get onRepeat => 'Paulit-ulit';

  @override
  String get onboardingBrowseBody =>
      'Mag-swipe sa mga tab para tuklasin\nang mga kanta, kumanta, album,\nat talaan ng kanta. Ayusin at\nhanapin ang iyong buong koleksiyon.';

  @override
  String get onboardingBrowseTitle => 'Tuklasin\nang musika mo';

  @override
  String get onboardingLibraryBody =>
      'Find music automatically from your\ndevice library, or choose folders\nyou want Flick to scan.\nYou can change this later in Settings.';

  @override
  String get onboardingLibraryTitle => 'Buuin ang\niyong aklatan';

  @override
  String get onboardingPlaybackBody =>
      'Pindutin ang kanta para sa buong\nplayer na may waveform seek bar,\nequalizer, lirika, at mga larawang\nmula sa album.';

  @override
  String get onboardingPlaybackTitle => 'Mas mayamang\npakikinig';

  @override
  String get onboardingReadyBody =>
      'Take a short tour of the controls,\nor explore at your own pace.\nNothing plays automatically.';

  @override
  String get onboardingReadyTitle => 'Ready When\nYou Are';

  @override
  String get onboardingWelcomeBody =>
      'Maganda at mabilis na music player\npara sa lokal mong aklatan.\nWalang ads. Walang tracking. Musika lang.';

  @override
  String get onboardingWelcomeTitle => 'Kumusta! Greetings from Flick!';

  @override
  String get onlineArtistAlbumInformation =>
      'Impormasyon sa artist at album online';

  @override
  String get onlyLibraryEntriesAreRemovedYour =>
      'Mga tala lamang sa aklatan ang aalisin — mananatili sa imbakan ang iyong mga audio file.';

  @override
  String get onlyReReadFilesThatAre =>
      'Basahin lamang muli ang mga bago o nabagong file.';

  @override
  String get open => 'Buksan';

  @override
  String get openAndroidSettings => 'Buksan ang mga setting ng Android';

  @override
  String get openBluetoothCodecSettings =>
      'Buksan ang mga setting ng Bluetooth codec';

  @override
  String get openFullNotes => 'Buksan ang buong tala';

  @override
  String get openInAppleMusic => 'Buksan sa Apple Music';

  @override
  String get openInPlayStore => 'Buksan sa Play Store';

  @override
  String get openLibrary => 'Buksan ang aklatan';

  @override
  String get openListenbrainzOrgSettings =>
      'Buksan ang listenbrainz.org/settings';

  @override
  String get openManual => 'Buksan ang gabay';

  @override
  String get openPlayer => 'Buksan ang player';

  @override
  String get openReleaseNotes => 'Buksan ang mga tala ng release';

  @override
  String get openSourceLicenses => 'Mga lisensiya ng open source';

  @override
  String get openThePlayStoreToInstall =>
      'Buksan ang Play Store upang i-install ang pinakabagong build ng Flick';

  @override
  String get openedFromLocker => 'Binuksan mula sa Latch';

  @override
  String get openslEs => 'OpenSL ES';

  @override
  String get openslEsLegacy => 'OpenSL ES (luma)';

  @override
  String get orRemoveAllUsingRecommendedPicks =>
      'O alisin lahat gamit ang mga inirekomendang piliin';

  @override
  String get orbital => 'Orbital';

  @override
  String get orbitHeaderBoundaryBody =>
      'Maaaring dumaan ang mga orbital card at ang path sa likod ng Your Library heading at search bar. Nananatili sila sa loob ng Songs screen at naka-clip sa mga gilid nito.';

  @override
  String get orbitHeaderBoundaryTitle =>
      'Dumadaan ang orbit sa likod ng library header';

  @override
  String get orbitLandscapeHint =>
      'Ginagamit kapag mas malapad kaysa matangkad ang window ng app.';

  @override
  String get orbitLayoutProfile => 'Profile ng layout';

  @override
  String get orbitLeftSide => 'Kaliwang gilid';

  @override
  String get orbitPortraitHint =>
      'Ginagamit kapag mas matangkad kaysa lapad ang window ng app.';

  @override
  String get orbitPreviewHide => 'Itago ang preview';

  @override
  String get orbitPreviewHint =>
      'Mag-swipe upang mag-browse. Walang tumutugtog, naidadagdag sa queue, o nababago sa mga paborito.';

  @override
  String get orbitPreviewShow => 'Ipakita ang preview';

  @override
  String get orbitRightSide => 'Kanang gilid';

  @override
  String get orbitSharedVisuals => 'Mga shared na visual';

  @override
  String get orbitSide => 'Gilid ng orbit';

  @override
  String get orbitSideHint => 'Kung saang gilid bumubukas ang arko ng orbit';

  @override
  String get otherPlaylists => 'Iba pang talaan ng kanta';

  @override
  String get ourRustPoweredEngineCleanerSound =>
      'Rust-powered engine na may suporta sa DSP at crossfade. Angkop para sa araw-araw na pakikinig na may effects.';

  @override
  String get outlineTheMiniPlayer => 'Lagyan ng guhit sa gilid ang mini player';

  @override
  String get output => 'Output';

  @override
  String get outputDevice => 'Output device';

  @override
  String get outputMode => 'Mode ng output';

  @override
  String get outputRate => 'Output rate';

  @override
  String get overlapTheEndOfATrack =>
      'Isabay ang dulo ng kanta sa simula ng susunod';

  @override
  String get overlayPermissionIsRequiredToShow =>
      'Kailangan ang pahintulot sa overlay upang ipakita ang lumulutang na player';

  @override
  String get overviewMetricsChooseUpTo3 =>
      'Mga sukat ng buod · pumili ng hanggang 3';

  @override
  String get paired => 'Naka-pair';

  @override
  String get parametric => 'Parametric';

  @override
  String parametricBandsWithIndependentFrequency(Object arg1) {
    return '$arg1 parametric band na may magkahiwalay na frequency, gain, at Q. Pindutin upang gamitin.';
  }

  @override
  String get parametricEq => 'Parametric EQ';

  @override
  String get passthrough => 'Passthrough';

  @override
  String get password => 'Password';

  @override
  String get pasteOrTypeTheSongLyrics =>
      'Idikit o isulat dito ang lirika — isang linya sa bawat hanay';

  @override
  String get pasteYourListenbrainzToken =>
      'Idikit ang iyong ListenBrainz token';

  @override
  String get patchNotes => 'Mga tala ng pagbabago';

  @override
  String get pause => 'I-pause';

  @override
  String get pauseOnBluetoothConnect => 'I-pause kapag kumonekta ang Bluetooth';

  @override
  String get pauseOnDisconnect => 'I-pause kapag nadiskonekta';

  @override
  String get pauseOnUsbDacAttach => 'I-pause kapag ikinabit ang USB DAC';

  @override
  String get pauseOnUsbDacDetach => 'I-pause kapag inalis ang USB DAC';

  @override
  String get pcmFrames => 'Mga PCM frame';

  @override
  String get peakHour => 'Pinakaaktibong oras';

  @override
  String get peaking => 'Peaking';

  @override
  String get permission => 'Pahintulot';

  @override
  String get personalPlaylist => 'Sariling talaan ng kanta';

  @override
  String get phoneAndHeadsetVolumeAreIndependent =>
      'Magkahiwalay ang volume ng telepono at headset';

  @override
  String get phoneAndHeadsetVolumeAreLinked =>
      'Magkaugnay ang volume ng telepono at headset';

  @override
  String get photoFraming => 'Pagkaka-frame ng larawan';

  @override
  String get pickALineWithLyrics => 'Pumili ng linyang may lirika';

  @override
  String get pickALyricLineIn =>
      '1. Pumili ng linya ng lirika sa Mga linya, saka lumipat sa Mga kasangkapan.\n2. Patugtugin at pindutin ang malaking \"Pindutin sa salita\" sa bawat salitang maririnig — lalagyan din ng oras ng unang pindot ang linya.\n3. Pindutin ang salita upang iusog, baguhin ang oras, o alisin ang oras nito.\n4. Ise-save na may oras ng bawat salita ang mga linyang kumpleto para sa karaoke.';

  @override
  String get pickAgain => 'Pumili muli';

  @override
  String get pickImage => 'Pumili ng larawan';

  @override
  String get pickUpExactlyWhereYourLast =>
      'Magpatuloy kung saan ka huling huminto sa pakikinig.';

  @override
  String get pinchApartNarrowerHigherQNpinch =>
      'Ilayo ang dalawang daliri = mas makitid (mas mataas na Q)\nIlapit ang dalawang daliri = mas malapad (mas mababang Q)';

  @override
  String get pitch => 'Pitch';

  @override
  String pitchSemitones(int semitones) {
    String _temp0 = intl.Intl.pluralLogic(
      semitones,
      locale: localeName,
      other: '$semitones semitone',
      one: '$semitones semitone',
    );
    return '$_temp0';
  }

  @override
  String get pixelatedLightestOnMemory => 'Pixelated — pinakamatipid sa memory';

  @override
  String get plain => 'Payak';

  @override
  String get plainText => 'Payak na teksto';

  @override
  String get play => 'Patugtugin';

  @override
  String get playAFewSongsAndThis =>
      'Magpatugtog ng ilang kanta at mapupuno ang pahinang ito ng mga halo, kumanta, at shortcut.';

  @override
  String get playAFewTracksTodayTo =>
      'Magpatugtog ng ilang kanta ngayong araw para mabuo ang iyong arawang buod.';

  @override
  String get playARandomLibrarySongWhen =>
      'Magpatugtog ng sapalarang kanta mula sa aklatan kapag naubos ang pila';

  @override
  String get playAgain => 'Patugtugin muli';

  @override
  String get playAtTheRecordedLevel =>
      'Panatilihin ang naitalang loudness nang walang adjustment';

  @override
  String get playBadges => 'Mga badge ng pagtugtog';

  @override
  String get playCategoriesInRandomOrderTracks =>
      'Ihalo ang ayos ng mga kategorya, sunod-sunod ang mga kanta';

  @override
  String get playInOrder => 'Patugtugin nang sunod-sunod';

  @override
  String get playNext => 'Isunod sa pagtugtog';

  @override
  String get playStoreUpdatesUseGooglePlay =>
      'Gumagamit ang mga update sa Play Store ng Google Play In-App Update API (saklaw ng mga patakaran sa pagkapribado ng Google). Kinukuha ang mga tala ng pagbabago sa GitHub Releases API nang walang ipinapadalang personal na datos.';

  @override
  String get playback => 'Pagtugtog';

  @override
  String get playbackCacheLimit => 'Limitasyon ng cache ng pagtugtog';

  @override
  String playbackCacheLimit2(Object arg1) {
    return 'Limitasyon ng cache ng pagtugtog: $arg1';
  }

  @override
  String get playbackCacheUnlimited =>
      'Walang limitasyon ang cache ng pagtugtog';

  @override
  String get playbackContinuesWhenABluetoothDevice =>
      'Tuloy ang pagtugtog kapag kumonekta ang Bluetooth device';

  @override
  String get playbackContinuesWhenAUsbDac =>
      'Tuloy ang pagtugtog kapag ikinabit ang USB DAC';

  @override
  String get playbackContinuesWhenAUsbDac2 =>
      'Tuloy ang pagtugtog kapag inalis ang USB DAC';

  @override
  String get playbackContinuesWhenAudioOutput =>
      'Tuloy ang pagtugtog kapag nadiskonekta ang audio output';

  @override
  String get playbackContinuesWhenTheAppIs =>
      'Tuloy ang pagtugtog kapag inalis ang app sa mga kamakailang app';

  @override
  String get playbackDesynced => 'Hindi magkasabay ang pagtugtog';

  @override
  String get playbackDisplay => 'Pagtugtog at pagpapakita';

  @override
  String get playbackEngine => 'Engine ng pagtugtog';

  @override
  String get playbackIsUsingAndroidManagedOutput =>
      'Gumagamit ang pagtugtog ng output na pinamamahalaan ng Android at maaaring ma-resample.';

  @override
  String get playbackIsUsingTheStandardAndroid =>
      'Gumagamit ang pagtugtog ng karaniwang output path ng Android.';

  @override
  String get playbackModeWillUpdateAfterThe =>
      'Maa-update ang mode pagkatapos ng susunod na pag-refresh ng ruta o pagtugtog.';

  @override
  String get playbackPath => 'Path ng pagtugtog';

  @override
  String get playbackPausesWhenABluetoothAudio =>
      'Naka-pause ang pagtugtog kapag kumonekta ang Bluetooth audio device';

  @override
  String get playbackPausesWhenAUsbDac =>
      'Naka-pause ang pagtugtog kapag ikinabit ang USB DAC';

  @override
  String get playbackPausesWhenAUsbDac2 =>
      'Naka-pause ang pagtugtog kapag pisikal na inalis ang USB DAC';

  @override
  String get playbackPausesWhenBluetoothOrHeadphones =>
      'Naka-pause ang pagtugtog kapag nadiskonekta ang Bluetooth o headphone';

  @override
  String get playbackPausesWhileNotificationSoundsPlay =>
      'Naka-pause ang pagtugtog habang tumutunog ang mga abiso';

  @override
  String get playbackResumesWhenADeviceReconnects =>
      'Nagpapatuloy ang pagtugtog kapag muling kumonekta ang aparato sa loob ng 30 segundo';

  @override
  String get playbackSpeed => 'Bilis ng pagtugtog';

  @override
  String get playbackStopsWhenTheAppIs =>
      'Humihinto ang pagtugtog kapag inalis ang app sa mga kamakailang app';

  @override
  String played(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kanta',
      one: '$count kanta',
    );
    return '$_temp0 ang pinatugtog';
  }

  @override
  String get artworkSide => 'Puwesto ng larawan';

  @override
  String get lyricsPlacement => 'Papalitan ng liriko';

  @override
  String get lyricsOnAlbumArt => 'Ang larawan';

  @override
  String get lyricsOnSongInfo => 'Ang impormasyon';

  @override
  String get playerPaneLeft => 'Kaliwa';

  @override
  String get playerPaneRight => 'Kanan';

  @override
  String get playerLayout => 'Ayos ng player';

  @override
  String get playerMenuAddToPlaylist => 'Dagdag ba natin sa playlist mo?';

  @override
  String get playerMenuAddToQueue => 'Dagdag ba natin sa queue mo?';

  @override
  String get playerMenuEditMetadata => 'May babaguhin ka ba sa metadata?';

  @override
  String get playerMenuRefreshAlbumArt => 'Refresh natin yung album art.';

  @override
  String get playerMenuSetAlbumArt =>
      'Lagyan natin ng album art para di blangko.';

  @override
  String get playerMenuShare => 'Share mo?';

  @override
  String get playerMenuSleepTimer => 'Sleep timer?';

  @override
  String playlist(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count talaan ng kanta',
      one: '$count talaan ng kanta',
    );
    return '$_temp0';
  }

  @override
  String get playlist2 => 'Talaan ng kanta';

  @override
  String get playlistCoverRemoved => 'Naalis ang pabalat ng talaan';

  @override
  String get playlistCoverUpdated => 'Na-update ang pabalat ng talaan';

  @override
  String playlistCreated(Object arg1) {
    return 'Nagawa ang talaan ng kanta na \"$arg1\"';
  }

  @override
  String get playlistExportAndroidOnly =>
      'Sa Android lamang kasalukuyang suportado ang pag-export ng talaan ng kanta.';

  @override
  String get playlistImportAndroidOnly =>
      'Sa Android lamang kasalukuyang suportado ang pag-import ng talaan ng kanta.';

  @override
  String get playlistName => 'Pangalan ng talaan ng kanta';

  @override
  String get playlistNotFound => 'Hindi nahanap ang talaan ng kanta';

  @override
  String playlistRenamed(Object arg1) {
    return 'Pinalitan ang pangalan ng talaan sa \"$arg1\"';
  }

  @override
  String get playlists => 'Mga talaan ng kanta';

  @override
  String plays(Object arg1) {
    return '$arg1 pagtugtog';
  }

  @override
  String plays2(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagtugtog',
      one: '1 pagtugtog',
    );
    return '$_temp0';
  }

  @override
  String get playsInRotation => 'pagtugtog sa pag-ikot';

  @override
  String get pleaseEnterAPlaylistName =>
      'Maglagay ng pangalan ng talaan ng kanta';

  @override
  String get pleaseEnterYourListenbrainzUserToken =>
      'Ilagay ang iyong ListenBrainz user token.';

  @override
  String get portrait => 'Portrait';

  @override
  String get portraitLayoutReset => 'Na-reset ang portrait layout';

  @override
  String posterPreviewPlays(Object arg1, Object arg2) {
    return 'Paunang tingin ng poster ng $arg1. $arg2 pagtugtog.';
  }

  @override
  String get preAmp => 'Pre-amp';

  @override
  String get preamp => 'Preamp';

  @override
  String get preferences => 'Mga kagustuhan';

  @override
  String get preloadAudioData => 'Paunang i-load ang datos ng tunog';

  @override
  String get preloadLibraryAudio => 'Paunang i-load ang tunog ng aklatan';

  @override
  String get preloadingAudio => 'Paunang pag-load ng tunog';

  @override
  String preloadingAudio2(Object arg1, Object arg2) {
    return 'Paunang nilo-load ang tunog $arg1/$arg2';
  }

  @override
  String get preloadingAudio3 => 'Paunang nilo-load ang tunog';

  @override
  String get preparing => 'Inihahanda…';

  @override
  String get presence => 'Presence';

  @override
  String preset(Object activePresetName) {
    return 'Preset: $activePresetName';
  }

  @override
  String get presetFileIsEmpty => 'Walang laman ang file ng preset.';

  @override
  String get presetImportedWithAdjustments =>
      'Na-import ang preset na may mga pag-aangkop';

  @override
  String get presetName => 'Pangalan ng preset';

  @override
  String get presets => 'Mga preset';

  @override
  String get pressBackAgainToExit => 'Pindutin muli ang bumalik upang lumabas';

  @override
  String get preventClipping => 'Pigilan ang clipping';

  @override
  String get preview => 'Paunang tingin';

  @override
  String get previewUse => 'Tingnan at gamitin';

  @override
  String get previousSong => 'Nakaraang kanta';

  @override
  String get previousSong2 => 'Nakaraang kanta';

  @override
  String get prewarming => 'Paunang paghahanda';

  @override
  String get prioritiseConnectionStability =>
      'Unahin ang katatagan ng koneksiyon';

  @override
  String get privacyPolicy => 'Patakaran sa pagkapribado';

  @override
  String get processingLive => 'Kasalukuyang pinoproseso';

  @override
  String get product => 'Produkto';

  @override
  String get productId => 'ID ng produkto';

  @override
  String get progress => 'Progreso';

  @override
  String get progressBar => 'Bar ng progreso';

  @override
  String get protocol => 'Protocol';

  @override
  String get pulledFromYourLateSessionPlays =>
      'Mula sa iyong pakikinig sa dis-oras';

  @override
  String get purple => 'Lila';

  @override
  String get queue => 'Pila';

  @override
  String queue2(Object count) {
    return 'Pila $count';
  }

  @override
  String get queueIsEmpty => 'Walang laman ang pila';

  @override
  String queued(Object arg1) {
    return 'Naisama sa pila ang \"$arg1\"';
  }

  @override
  String queuedSongs(Object arg1) {
    return 'Naisama sa pila ang $arg1 kanta';
  }

  @override
  String queuedSongs3(Object arg1) {
    return 'Naisama sa pila ang $arg1 kanta';
  }

  @override
  String get quickAccess => 'Mabilisang puntahan';

  @override
  String get quickActions => 'Mabilisang aksiyon';

  @override
  String get quickOrFullReIndexOf =>
      'Mabilis o buong muling pag-index ng lahat ng folder';

  @override
  String get quickScan => 'Mabilis na pag-scan';

  @override
  String get random => 'Sapalaran';

  @override
  String get rate => 'Rate';

  @override
  String get rating => 'Marka';

  @override
  String get ratio => 'Ratio';

  @override
  String get rawDsdStreamToDacRequires =>
      'Raw DSD stream sa DAC. Kailangan ang suportang ENCODING_DSD ng hardware; kung wala, awtomatikong gagamit ng DoP o PCM.';

  @override
  String get rawPcm => '→ Raw PCM';

  @override
  String get reReadMetadataForEveryFile =>
      'Basahin muli ang metadata ng bawat file. Mas mabagal; gamitin kung luma na ang mga tag.';

  @override
  String get readMode => 'Mode ng pagbasa';

  @override
  String get readingTheCoverColors => 'Binabasa ang mga kulay ng pabalat…';

  @override
  String readyToRemoveSongKeepingIn(int count, Object kept) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kanta',
      one: '$count kanta',
    );
    return 'Handang alisin ang $_temp0 — $kept ang kabuuang ititira.';
  }

  @override
  String recapSavedAs(Object format) {
    return 'Na-save ang buod bilang $format';
  }

  @override
  String recentPicksOnHand(Object arg1) {
    return '$arg1 kamakailang pinili na handa';
  }

  @override
  String get recentlyAdded => 'Kamakailang idinagdag';

  @override
  String get recentlyAddedTracksWaitingForMore =>
      'Mga bagong kantang naghihintay ng mas mahabang pakikinig.';

  @override
  String get recentlyPlayed => 'Kamakailang pinatugtog';

  @override
  String get recommended => 'Inirerekomenda';

  @override
  String get recommendedOnly => 'Inirerekomenda lamang';

  @override
  String get reconnectAttempts => 'Mga pagtatangkang kumonekta muli';

  @override
  String get reconnectNow => 'Kumonekta muli ngayon';

  @override
  String get reconnectToTheInternetToScan =>
      'Kumonekta muli sa internet upang maghanap ng update';

  @override
  String get reconnectToWiFiOrMobile =>
      'Kumonekta muli sa Wi-Fi o mobile data upang makapag-scan muli ang Flick';

  @override
  String get reconnectionFailed => 'Hindi muling nakakonekta';

  @override
  String get reconnectionSuccessful => 'Matagumpay na muling nakakonekta';

  @override
  String get recorded => 'Naitala';

  @override
  String get refreshAppleMusic => 'I-refresh ang Apple Music';

  @override
  String get refreshDevices => 'I-refresh ang mga aparato';

  @override
  String get refreshDevices2 => 'I-refresh ang mga aparato';

  @override
  String get refreshOutputs => 'I-refresh ang mga output';

  @override
  String get refreshRate => 'Refresh rate';

  @override
  String get refreshingAppleMusicData =>
      'Nire-refresh ang datos ng Apple Music';

  @override
  String get registeredNotClaimed => 'Nakarehistro, hindi nakuha';

  @override
  String get reinitializingPlayback => 'Muling inihahanda ang pagtugtog…';

  @override
  String get release => 'Release';

  @override
  String get remove => 'Alisin';

  @override
  String get removeAll => 'Alisin lahat';

  @override
  String get removeAllSongs => 'Alisin ang lahat ng kanta?';

  @override
  String get removeAllSongs2 => 'Alisin ang lahat ng kanta';

  @override
  String get removeAllWithBestPicks =>
      'Alisin lahat gamit ang pinakamahusay na pili?';

  @override
  String removeAndAllOfItsSongs(Object arg1) {
    return 'Alisin ang \"$arg1\" at lahat ng kanta nito sa iyong aklatan? Hindi mabubura ang mga file sa imbakan.';
  }

  @override
  String get removeCustomArt => 'Alisin ang pasadyang larawan';

  @override
  String get removeCover => 'Alisin ang pabalat';

  @override
  String get removeDuplicates => 'Alisin ang magkakapareho';

  @override
  String removeDuplicates2(Object toRemove) {
    return 'Alisin ang $toRemove magkakapareho?';
  }

  @override
  String removeDuplicates3(Object toRemove) {
    return 'Alisin ang $toRemove magkakapareho';
  }

  @override
  String get removeFolder => 'Alisin ang folder?';

  @override
  String get removeFromFavorites => 'Alisin sa mga paborito';

  @override
  String get removeFromFavorites2 => 'Alisin sa mga paborito';

  @override
  String get removeFromLibrary => 'Alisin sa aklatan';

  @override
  String get removeFromPlaylist => 'Alisin sa talaan ng kanta';

  @override
  String get removeSelected => 'Alisin ang napili';

  @override
  String get removeServer => 'Alisin ang server?';

  @override
  String get removeServer2 => 'Alisin ang server';

  @override
  String get removeTheDatabaseEntriesOrDelete =>
      'Alisin ang mga tala sa database o burahin ang mga file sa iyong aparato. Hindi ito maibabalik.';

  @override
  String get removeTheDatabaseEntryOrDelete =>
      'Alisin ang tala sa database o burahin ang file sa iyong aparato. Hindi ito maibabalik.';

  @override
  String get removeTheseSongsFromYourLibrary =>
      'Alisin ang mga kantang ito sa iyong aklatan. Hindi maaapektuhan ang mga file sa iyong aparato.';

  @override
  String get removeThisSongFromYourLibrary =>
      'Alisin ang kantang ito sa iyong aklatan. Hindi maaapektuhan ang file sa iyong aparato.';

  @override
  String removedCustomAlbumArtFor(Object arg1) {
    return 'Naalis ang pasadyang larawan ng album para sa \"$arg1\".';
  }

  @override
  String removedCustomAlbumArtFor2(Object arg1) {
    return 'Naalis ang pasadyang larawan ng album para sa \"$arg1\".';
  }

  @override
  String removedDuplicatesKept(Object arg1, Object arg2) {
    return 'Naalis ang $arg1 magkakapareho — itinira ang $arg2.';
  }

  @override
  String removedFromFavorites(Object arg1) {
    return 'Naalis ang \"$arg1\" sa mga paborito';
  }

  @override
  String removedFromFavorites2(Object arg1) {
    return 'Naalis ang $arg1 sa mga paborito';
  }

  @override
  String get removedFromFavorites3 => 'Okay, naalis na po.';

  @override
  String removedFromLibrary(Object arg1) {
    return 'Naalis ang \"$arg1\" sa aklatan';
  }

  @override
  String removedSongsFromFavorites(Object arg1) {
    return 'Naalis ang $arg1 kanta sa mga paborito';
  }

  @override
  String removedSongsFromLibrary(Object arg1) {
    return 'Naalis ang $arg1 kanta sa aklatan';
  }

  @override
  String get removing => 'Inaalis…';

  @override
  String get removingDuplicates => 'Inaalis ang magkakapareho…';

  @override
  String get rename => 'Palitan ang pangalan';

  @override
  String get renamePreset => 'Palitan ang pangalan ng preset';

  @override
  String repeat(Object arg1) {
    return 'Ulit: $arg1';
  }

  @override
  String get repeatMode => 'Mode ng pag-ulit';

  @override
  String get repeatRewind => 'Balik-ulit';

  @override
  String get replaceAlbumNameWithAVerified =>
      'Palitan ang pangalan ng album ng bit-perfect capsule habang aktibo ang bit-perfect output';

  @override
  String get replay => 'Replay';

  @override
  String get replayCouldnTLoad => 'Hindi ma-load ang Replay.';

  @override
  String get replayStudio => 'Replay Studio';

  @override
  String get replayTheTutorialAndFeatureGuide =>
      'Ulitin ang tutorial at gabay sa mga tampok';

  @override
  String get replaygain => 'ReplayGain';

  @override
  String get replaygainScan => 'Pag-scan ng ReplayGain';

  @override
  String get reportedOutputRate => 'Iniulat na output rate';

  @override
  String get requestedOutputRate => 'Hinihinging output rate';

  @override
  String get requiredToDetectDevicesCodecsAnd =>
      'Kailangan upang matukoy ang mga aparato, codec, at antas ng baterya';

  @override
  String get resampler => 'Resampler';

  @override
  String get rescanLibrary => 'I-scan muli ang aklatan';

  @override
  String get reset => 'I-reset';

  @override
  String get resetArtwork => 'I-reset ang larawan';

  @override
  String get resetArtworkDescription =>
      'Tukuyin muli ang larawan mula sa mga file ng album? Papalitan ang mga awtomatikong natukoy na pabalat ng mga larawan mula sa mga file; pananatilihin ang pasadyang larawan.';

  @override
  String resetArtworkFor(Object arg1) {
    return 'Na-reset ang larawan para sa \"$arg1\".';
  }

  @override
  String resetArtworkFor2(Object arg1) {
    return 'Na-reset ang larawan para sa \"$arg1\".';
  }

  @override
  String get resetCardDesign => 'I-reset ang disenyo ng card';

  @override
  String get resetDeclinedUsbDacs => 'I-reset ang mga tinanggihang USB DAC';

  @override
  String get resetDynamics => 'I-reset ang dynamics';

  @override
  String get resetFx => 'I-reset ang FX';

  @override
  String get resetMiniPlayerToDefaults => 'Ibalik sa default ang mini player';

  @override
  String get resetNavigationToDefaults => 'Ibalik sa default ang nabigasyon';

  @override
  String get resetPreferences => 'I-reset ang mga kagustuhan';

  @override
  String get resetStreakData =>
      'I-reset ang datos ng sunod-sunod na pakikinig?';

  @override
  String get resetStreakData2 =>
      'I-reset ang datos ng sunod-sunod na pakikinig';

  @override
  String get resetTo0Db => 'Ibalik sa 0 dB';

  @override
  String get resetToDefaults => 'Ibalik sa default';

  @override
  String get adaptivePlayerLayoutSizeHint =>
      '100% is the recommended size for your screen.';

  @override
  String get resetAllPlayerLayoutsDescription =>
      'Restore the recommended sizes and positions for your screen in both player modes and orientations. This removes your custom layout adjustments.';

  @override
  String get playerLayoutsReset => 'Player layouts reset to defaults';

  @override
  String get resolution => 'Resolusyon';

  @override
  String get resonance => 'Resonance';

  @override
  String get restart => 'Simulan muli';

  @override
  String get restartRequired => 'Kailangang simulan muli';

  @override
  String get restartTheAppToApplyPlayback =>
      'Simulan muli ang app upang mailapat ang mga pagbabago sa pagtugtog.';

  @override
  String get restartYourDeviceToApplyOutput =>
      'Simulan muli ang aparato upang mailapat ang mga pagbabago sa format ng output.';

  @override
  String get restartingFlick => 'Muling sinisimulan ang Flick';

  @override
  String get restoreDefaultProgressBarSize =>
      'Restore the selected progress bar style to its default size.';

  @override
  String get restoreThisProfilesOrbitLayout =>
      'Ibalik ang orihinal na orbit layout ng profile na ito';

  @override
  String results(Object arg1) {
    return 'Mga resulta ($arg1)';
  }

  @override
  String get resumeAFamiliarFavoriteOrShuffle =>
      'Balikan ang pamilyar na paborito o ihalo ang isa sa mga halong binuo mula sa iyong pakikinig.';

  @override
  String get resumeOnReconnect => 'Ituloy kapag muling nakakonekta';

  @override
  String get retakePhoto => 'Kunan muli ng larawan';

  @override
  String get retroFuture => 'Retro na kinabukasan';

  @override
  String get retry => 'Subukan muli';

  @override
  String get reviewBeforeYouClean => 'Suriin bago maglinis';

  @override
  String get right => 'Kanan';

  @override
  String get rightBottom => 'Kanan (ibaba)';

  @override
  String get rightBottomButton => 'Kanang pindutan (ibaba)';

  @override
  String get rightTop => 'Kanan (itaas)';

  @override
  String get rightTopButton => 'Kanang pindutan (itaas)';

  @override
  String get ripSource => 'Pinagmulan ng rip';

  @override
  String get root => 'Root';

  @override
  String get rotationSeek => 'paghanap sa pamamagitan ng pag-ikot';

  @override
  String get roundedAlbumArtCardWithA =>
      'Bilugang card ng larawan ng album na may malabong larawan ng album sa likuran.';

  @override
  String get route => 'Ruta';

  @override
  String get routesBluetoothThroughTheHiRes =>
      'Idinadaan ang Bluetooth sa Flick\'s High Quality Engine (high-res)';

  @override
  String get routesBluetoothThroughTheRustEngine =>
      'Idinadaan ang Bluetooth sa Flick\'s High Quality Engine';

  @override
  String get runAnotherPlayStoreUpdateScan =>
      'Maghanap muli ngayon ng update sa Play Store';

  @override
  String get runAnotherUpdateScanRightNow => 'Maghanap muli ngayon ng update';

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
    return '$arg1 segundo ang nakalipas';
  }

  @override
  String get sCurve => 'S-Curve';

  @override
  String get sambaWindowsShareTransportPending => 'Samba · Windows share';

  @override
  String get sampleArtist => 'Halimbawang kumanta';

  @override
  String get samplePreview => 'Halimbawang paunang tingin';

  @override
  String get sampleRate => 'Sample rate';

  @override
  String get sampleRate2 => 'Sample rate';

  @override
  String get sampleRates => 'Mga sample rate';

  @override
  String get sampleSongPreviewOnly =>
      'Halimbawang kanta · paunang tingin lamang';

  @override
  String get samples => 'Mga sample';

  @override
  String get save => 'I-save';

  @override
  String get saveAsText => 'I-save bilang teksto';

  @override
  String get saveChanges => 'I-save ang mga pagbabago';

  @override
  String get saveConnect => 'I-save at kumonekta';

  @override
  String get saveCreatesAnLrcFileIf =>
      'Gumagawa ang pag-save ng `.lrc` file. Kung may mga linya pang walang oras, awtomatikong pupunan ng Flick ang mga ito upang magamit pa rin ang file. Ang mga linyang kumpleto ang oras ng bawat salita ay ilalabas na may karaoke timing.';

  @override
  String get saveCurrentAsPreset => 'I-save ang kasalukuyan bilang preset';

  @override
  String get saveCustomizeReplay => 'I-save / baguhin ang Replay';

  @override
  String get saveInFlick => 'I-save sa Flick';

  @override
  String get saveLogs => 'I-save ang mga log';

  @override
  String get saveLrcFile => 'I-save ang LRC file';

  @override
  String get saveLrcFile2 => 'I-save ang LRC file';

  @override
  String get saveLyrics => 'I-save ang lirika';

  @override
  String get savePng => 'I-save ang PNG';

  @override
  String get savePreset => 'I-save ang preset';

  @override
  String get saveTheCurrentEqAsJson =>
      'I-save ang kasalukuyang EQ bilang JSON o TXT';

  @override
  String get saved => 'Na-save';

  @override
  String get savedAgain => 'Na-save · muli';

  @override
  String get savedAndVerified => 'Na-save at napatunayan';

  @override
  String savedCollections(Object playlistCount) {
    return '$playlistCount naka-save na koleksiyon';
  }

  @override
  String get savedLyricsAndLinkedThemTo =>
      'Na-save ang lirika at naiugnay sa kantang ito.';

  @override
  String get savedLyricsBesideTheSongAs =>
      'Na-save ang lirika katabi ng kanta bilang `.lrc` file.';

  @override
  String get savedLyricsToTheChosenLocation =>
      'Na-save ang lirika sa napiling lokasyon.';

  @override
  String get savedPlaylistsAndQuickJumpsInto =>
      'Mga naka-save na talaan ng kanta at mabilisang puntahan sa ayos ng iyong aklatan.';

  @override
  String get savedToGallery => 'Na-save sa gallery';

  @override
  String savedToNNNshareIt(Object path) {
    return 'Na-save sa:\n$path\n\nIbahagi na?';
  }

  @override
  String savedToYourGallery(Object arg1) {
    return 'Na-save ang $arg1 sa iyong gallery';
  }

  @override
  String get savedVerificationPending =>
      'Na-save (hinihintay ang pagpapatunay)';

  @override
  String get saving => 'Sine-save...';

  @override
  String get saving2 => 'Sine-save';

  @override
  String get savingRecapAndroidOnly =>
      'Sa Android lamang kasalukuyang suportado ang pag-save ng mga larawan ng buod.';

  @override
  String get scaleOfTheCenteredFocusedSong =>
      'Sukat ng nakagitna at nakatutok na card ng kanta';

  @override
  String get scalesWithWidgetSizeAutomatically =>
      'Awtomatikong umaayon sa laki ng widget';

  @override
  String get scanAgain => 'Mag-scan muli';

  @override
  String get scanIssuePermission =>
      'Nawalan ang Flick ng access sa folder na ito. Muling bigyan ng access o piliin ulit ang folder, pagkatapos ay subukan ulit.';

  @override
  String get scanIssueStorage =>
      'Hindi available o puno ang storage. Ikonekta ulit ang storage, tingnan ang libreng espasyo, pagkatapos ay subukan ulit.';

  @override
  String get scanIssueIncomplete =>
      'Hindi natapos nang buo ang pag-scan, kaya pinanatili ang mga existing na kanta. Subukan ulit kapag nababasa ang storage.';

  @override
  String scanTracksAvailable(int count) {
    return '$count available na track';
  }

  @override
  String scanTracksAvailableEnriching(int count) {
    return '$count available na track · tinatapos ang opsyonal na detalye';
  }

  @override
  String get scanReadyDetailsContinue =>
      'Ready nang i-browse at i-play ang mga track. Nagpapatuloy sa background ang artwork at metadata.';

  @override
  String get scanResumePrompt =>
      'Naantala ang naunang scan. I-resume upang magpatuloy nang ligtas; available pa rin ang mga nahanap nang kanta.';

  @override
  String get scanProgressiveUpdates => 'Progressive na resulta ng scan';

  @override
  String get scanProgressiveUpdatesSubtitle =>
      'Ipakita ang mga track kapag available na at hayaang matapos sa background ang artwork at metadata. I-off upang hintayin ang artwork bago matapos ang scan.';

  @override
  String get scanResume => 'I-resume ang scan';

  @override
  String get scanComplete => 'Tapos na ang pag-scan';

  @override
  String get scanFailedPleaseTryAgain => 'Hindi na-scan. Subukan muli.';

  @override
  String get safScanSessionClosed => 'Sarado na ang session ng SAF scan';

  @override
  String get mediaStoreScanSessionClosed =>
      'Sarado na ang session ng MediaStore scan';

  @override
  String get safScanStartNoSession =>
      'Hindi masimulan ang SAF scan: walang ibinalik na session';

  @override
  String get mediaStoreScanStartNoSession =>
      'Hindi masimulan ang MediaStore scan: walang ibinalik na session';

  @override
  String get scanForDevices => 'Maghanap ng mga aparato';

  @override
  String get scanProgress => 'Progreso ng pag-scan';

  @override
  String get scanReplaygain => 'I-scan ang ReplayGain';

  @override
  String get scanningForDuplicates => 'Naghahanap ng magkakapareho…';

  @override
  String get scanningSettings => 'Mga pagsasaayos ng pag-scan';

  @override
  String scanningSongsFound(Object count) {
    return 'Nagsa-scan... $count kanta ang nahanap';
  }

  @override
  String get scanningYourLibrary => 'Ini-scan ang iyong aklatan…';

  @override
  String get scroll => 'Mag-scroll';

  @override
  String get scrollForMore => 'Mag-scroll para sa iba pa';

  @override
  String get scrollingPausesWhenReducedMotionIs =>
      'Humihinto ang pag-scroll kapag naka-on ang pinababang galaw';

  @override
  String get seamlessTransitionBetweenTracks =>
      'Tuloy-tuloy na paglipat sa pagitan ng mga kanta';

  @override
  String get search => 'Hanapin';

  @override
  String get searchAgain => 'Maghanap muli';

  @override
  String get searchArtistTitle => 'Hanapin ang kumanta + pamagat...';

  @override
  String get searchArtists => 'Hanapin ang mga kumanta...';

  @override
  String get searchFailed => 'Hindi nakapaghanap';

  @override
  String searchFailed2(Object e) {
    return 'Hindi nakapaghanap: $e';
  }

  @override
  String get searchHeadphones => 'Hanapin ang headphone…';

  @override
  String searchModelCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modelo',
      one: '$count modelo',
    );
    return 'Hanapin sa $_temp0…';
  }

  @override
  String get searchOnline => 'Maghanap online';

  @override
  String get searchOnline2 => 'Maghanap online';

  @override
  String get searchOnlineCreateYourOwnSynced =>
      'Maghanap online, gumawa ng sariling lirika na may oras, o mag-import ng file.';

  @override
  String get searchOnlineLyrics => 'Maghanap ng lirika online';

  @override
  String get searchPlayback => 'Hanapin sa pagtugtog';

  @override
  String get searchResults => 'Mga resulta ng paghahanap';

  @override
  String get searchSongsArtists => 'Hanapin ang mga kanta, kumanta...';

  @override
  String get searchSongsArtistsAlbums =>
      'Hanapin ang mga kanta, kumanta, album...';

  @override
  String get searchTheManual => 'Hanapin sa gabay...';

  @override
  String get searchSettings => 'Hanapin sa mga setting…';

  @override
  String get searchYourLibrary => 'Hanapin sa iyong aklatan';

  @override
  String get searching => 'Naghahanap…';

  @override
  String get searchingOnline => 'Naghahanap online';

  @override
  String get searchingTheLocalNetwork => 'Naghahanap sa lokal na network…';

  @override
  String get secondsOfInactivityBeforeCollapsing =>
      'Segundong walang ginagawa bago lumiit';

  @override
  String get seeAll => 'Tingnan lahat';

  @override
  String seeAll2(Object count) {
    return 'Tingnan ang lahat ng $count';
  }

  @override
  String get seeWhatIsNewInThis => 'Tingnan ang bago sa update na ito';

  @override
  String get select => 'Piliin';

  @override
  String get selectAFolderToScan => 'Pumili ng folder na i-scan';

  @override
  String get selectALineAndEdit =>
      '1. Pumili ng linya at direktang baguhin ang oras nito, o gamitin ang \"Gamitin ang kasalukuyang oras\".\n2. Sa timeline ng mga salita, hilahin ang hangganan upang pahabain o paikliin ang naunang bahagi — tig-10ms ang hakbang.\n3. Pindutin ang mga titik sa inspector upang hatiin ang salita sa mga pantig na may hiwalay na oras, saka hilahin ang mga hangganan.\n4. Hilahin ang huling hangganan (o gamitin ang Tagal ±) upang baguhin ang oras ng susunod na linya. Gamitin ang awtomatikong pagpuno para sa pantay na pagitan.\n5. Gamitin ang mga kontrol ng pag-usog upang sabay-sabay na ilipat ang lahat ng lirikang may oras.\n6. I-save upang mabuo ang pinal na `.lrc` file.';

  @override
  String get selectARelease => 'Pumili ng release';

  @override
  String get selectAll => 'Piliin lahat';

  @override
  String get selectAll2 => 'Piliin lahat';

  @override
  String get selectDevice => 'Pumili ng aparato';

  @override
  String selected(Object count) {
    return '$count napili';
  }

  @override
  String get selectedFileIsNotASupported =>
      'Hindi suportadong larawan ang napiling file.';

  @override
  String selectedOfSong(Object selected, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kanta',
      one: '$count kanta',
    );
    return '$selected napili sa $_temp0';
  }

  @override
  String get selectedPlaylistFileIsEmpty =>
      'Walang laman ang napiling file ng talaan ng kanta';

  @override
  String get selectedSize => 'Napiling laki';

  @override
  String get sep => 'Set';

  @override
  String get separateFromNavBar => 'Ihiwalay sa bar ng nabigasyon';

  @override
  String get separateTheMiniPlayerToCustomize =>
      'Ihiwalay ang mini player upang baguhin ang lapad at pagitan nito. Naka-save ang mga pasadyang halaga habang magkadugtong.';

  @override
  String get serialNumber => 'Serial number';

  @override
  String serverPlaylistSyncFailed(Object e) {
    return 'Hindi naisabay ang talaan ng kanta ng server: $e';
  }

  @override
  String get serverUrl => 'URL ng server';

  @override
  String get allowInsecureHttp => 'Payagan ang hindi ligtas na HTTP';

  @override
  String get allowInsecureHttpDescription =>
      'Ipapadala ang mga kredensyal nang walang encryption. I-enable lang ito para sa pinagkakatiwalaang server sa lokal na network.';

  @override
  String get serverPasswordReentryRequired =>
      'Ilagay ulit ang password para sa bagong URL o account ng server.';

  @override
  String get serverUrlContainsCredentials =>
      'Alisin ang username o password sa URL ng server. Ilagay ang mga ito sa nakalaang field.';

  @override
  String serverUrlInvalid(String label) {
    return 'Hindi wastong URL ng server para sa $label.';
  }

  @override
  String serverUrlUnsupportedScheme(String label) {
    return 'Hindi suportado ang uri ng URL para sa $label.';
  }

  @override
  String get serverRequiresHttps =>
      'Gumagamit ang server na ito ng HTTP na walang encryption. Gumamit ng https:// na URL o i-enable ang \"Payagan ang hindi ligtas na HTTP\" para sa pinagkakatiwalaang server sa lokal na network.';

  @override
  String get credentialStorageVerifyFailed =>
      'Hindi makumpirma na ligtas na na-save ang mga kredensyal. Subukan ulit.';

  @override
  String get credentialStorageSaveFailed =>
      'Hindi ligtas na na-save ang mga kredensyal. Subukan ulit.';

  @override
  String get credentialStorageDecryptFailed =>
      'Hindi ma-decrypt ang mga naka-save na kredensyal sa device na ito. Ilagay ulit ang mga ito sa Mga pagsasaayos > Mga network source.';

  @override
  String get credentialStorageUnreadable =>
      'Hindi mabasa ang mga naka-save na kredensyal. Ilagay ulit ang mga ito sa Mga pagsasaayos > Mga network source.';

  @override
  String credentialServerMismatch(String label) {
    return 'Para sa ibang server o account ang mga naka-save na kredensyal. Ilagay ulit ang password para sa $label.';
  }

  @override
  String credentialMissing(String label) {
    return 'Walang naka-save na kredensyal para sa $label. Ilagay ulit ang mga ito sa Mga pagsasaayos > Mga network source.';
  }

  @override
  String get credentialSaveConflict =>
      'May nagbago sa server habang ine-edit mo ito. Buksan ito ulit at subukan muli.';

  @override
  String get session => 'Sesyon';

  @override
  String get setAlbumArt => 'Itakda ang larawan ng album';

  @override
  String get setCover => 'Itakda ang pabalat';

  @override
  String get setToNow => 'Itakda sa ngayon';

  @override
  String get settings => 'Mga pagsasaayos';

  @override
  String get shadow => 'Anino';

  @override
  String get shadowJazz => 'Jazz sa lilim';

  @override
  String get share => 'Ibahagi';

  @override
  String shareFailed(Object e) {
    return 'Hindi naibahagi: $e';
  }

  @override
  String get sharedSecret => 'Shared secret';

  @override
  String get sharpRecommended => 'Matalas (inirerekomenda)';

  @override
  String get showASystemOverlayMiniPlayer =>
      'Ipakita ang mini player bilang system overlay sa ibabaw ng ibang app';

  @override
  String get showAThinPlaybackProgressLine =>
      'Ipakita ang manipis na linya ng progreso ng pagtugtog';

  @override
  String get showAlbum => 'Ipakita ang album';

  @override
  String get showAlbum2 => 'Ipakita ang album';

  @override
  String get showAlbumArtwork => 'Ipakita ang larawan ng album.';

  @override
  String get showAlbumArtworkOnTheMini =>
      'Ipakita ang larawan ng album sa mini player';

  @override
  String get showAppleMusicBiographiesRecommendationsAnd =>
      'Ipakita ang talambuhay, katulad na artist, nangungunang kanta, tala ng album, at larawan ng artist mula sa Apple Music.';

  @override
  String get showArtist => 'Ipakita ang kumanta';

  @override
  String get showArtist2 => 'Ipakita ang kumanta';

  @override
  String get showArtistBelowSongTitle =>
      'Ipakita ang kumanta sa ilalim ng pamagat ng kanta';

  @override
  String get showFileInfo => 'Ipakita ang impormasyon ng file';

  @override
  String get showFileInfo2 => 'Ipakita ang impormasyon ng file';

  @override
  String get showFrame => 'Ipakita ang frame';

  @override
  String get showFrame2 => 'Ipakita ang frame';

  @override
  String get showGlow => 'Ipakita ang ningning';

  @override
  String get showLabels => 'Ipakita ang mga label';

  @override
  String get showLess => 'Bawasan ang ipinapakita';

  @override
  String get showLyrics => 'Ipakita ang lirika';

  @override
  String get showMore => 'Ipakita ang iba pa';

  @override
  String get showMoreArtByFadingOnly =>
      'Magpakita ng mas maraming larawan sa pag-fade lamang ng ibabang bahagi ng pamagat at pagbaba ng nilalaman';

  @override
  String get showOrHideHomeScreenSections =>
      'Ipakita o itago ang mga seksiyon sa pangunahing pahina';

  @override
  String get showOrbitPath => 'Ipakita ang landas ng orbit';

  @override
  String get showOtherArtistsOnAlbumPages =>
      'Ipakita ang ibang kumanta sa mga pahina ng album';

  @override
  String get showPassword => 'Ipakita ang password';

  @override
  String get showPlaylistPreviewsOnTheHome =>
      'Ipakita ang mga paunang tingin ng talaan ng kanta sa pangunahing pahina';

  @override
  String get showRecentlyPlayedArtistsOnThe =>
      'Ipakita ang mga kamakailang pinakinggang kumanta sa pangunahing pahina';

  @override
  String get showRelatedAlbumsOnAlbumPages =>
      'Ipakita ang mga kaugnay na album sa mga pahina ng album';

  @override
  String get showSmartMixesGeneratedFromYour =>
      'Ipakita ang mga matalinong halong mula sa iyong paraan ng pakikinig';

  @override
  String get showTheArtistBelowTheSong =>
      'Ipakita ang kumanta sa ilalim ng pamagat ng kanta';

  @override
  String get showTheAtAGlanceSummary =>
      'Ipakita ang buod na \"sa isang sulyap\" sa Mga kumanta/Mga album';

  @override
  String get showTheAudioEnginePickerCard =>
      'Ipakita ang card ng pagpili ng audio engine sa pangunahing pahina';

  @override
  String get showTheAudioVisualizerOffSaves =>
      'Ipakita ang audio visualizer (mas matipid sa baterya kapag naka-off)';

  @override
  String get showTheBrowseChipsForLibrary =>
      'Ipakita ang mga shortcut ng mga seksiyon ng aklatan sa pangunahing pahina';

  @override
  String get showTheFloatingMiniPlayerPill =>
      'Ipakita ang lumulutang na mini player sa mga pahina';

  @override
  String get showTheGridOfShortcutCards =>
      'Ipakita ang grid ng mga shortcut card sa pangunahing pahina';

  @override
  String get showTheMiniPlayerAsIts =>
      'Ipakita ang mini player bilang sariling bar sa ibabaw ng mga pindutan';

  @override
  String get showTheNumberOverBlurredArt =>
      'Ipakita ang numero sa ibabaw ng malabong larawan.';

  @override
  String showTheTabInTheBottom(Object arg1) {
    return 'Ipakita ang tab na $arg1 sa bar sa ibaba';
  }

  @override
  String get showTheTrackNumber => 'Ipakita ang numero ng kanta.';

  @override
  String get showTheUsbVolumeBarOn =>
      'Ipakita ang USB volume bar sa pangunahing pahina';

  @override
  String get showTheUsbVolumeBarOn2 =>
      'Ipakita ang USB volume bar sa pahina ng UAC2';

  @override
  String get showTitle => 'Ipakita ang pamagat';

  @override
  String get showTitle2 => 'Ipakita ang pamagat';

  @override
  String get showVerboseAudioDiagnosticsAndEngine =>
      'Ipakita ang detalyadong pagsusuri ng tunog at mga trace log ng engine/sesyon.';

  @override
  String get showVisualizer => 'Ipakita ang visualizer';

  @override
  String get showYourRecentListeningHistoryOn =>
      'Ipakita ang iyong kamakailang kasaysayan ng pakikinig sa pangunahing pahina';

  @override
  String showingAllAlbums(Object totalCount) {
    return 'Ipinapakita ang lahat ng $totalCount album';
  }

  @override
  String showingOfAlbums(Object visibleCount, Object totalCount) {
    return 'Ipinapakita ang $visibleCount sa $totalCount album';
  }

  @override
  String get showingYourLastLoadedReplay =>
      'Ipinapakita ang huling na-load mong Replay.';

  @override
  String get shownWhenThereIsRoomBeside =>
      'Ipinapakita kung may puwang sa tabi ng mga kontrol';

  @override
  String get shuffle => 'Ihalo';

  @override
  String shuffle2(Object arg1) {
    return 'Paghalo: $arg1';
  }

  @override
  String get shuffleFavorites => 'Ihalo ang mga paborito';

  @override
  String get shuffleMode => 'Mode ng paghalo';

  @override
  String get shuffleSongsAndJumpBetweenCategories =>
      'Ihalo ang mga kanta at lumipat sa mga kategorya';

  @override
  String get shuffleSongsInCurrentList =>
      'Ihalo ang mga kanta sa kasalukuyang listahan';

  @override
  String get signal => 'Signal';

  @override
  String get signalAccurateUnverified => 'Hindi napatunayan sa AccurateRip';

  @override
  String get signalAccurateVerified => 'Napatunayan sa AccurateRip sa log';

  @override
  String get signalAltSetting => 'Alt setting';

  @override
  String get signalBufferCapacity => 'Kapasidad ng buffer';

  @override
  String get signalBufferFill => 'Laman ng buffer';

  @override
  String get signalBufferOccupancy => 'Laman ng buffer noong buksan';

  @override
  String get signalBufferTarget => 'Target ng buffer';

  @override
  String get signalCopyCrc => 'Copy CRC';

  @override
  String get signalCrcCannotCompare => 'Hindi maihambing';

  @override
  String get signalCrcComparison => 'Paghahambing ng CRC';

  @override
  String get signalCrcMatch => 'Tugma';

  @override
  String get signalCrcMismatch => 'Hindi tugma';

  @override
  String get signalDriftFromTarget => 'Paglihis sa target';

  @override
  String get signalDsdBitRate => 'DSD bit rate';

  @override
  String get signalFileFormat => 'Format ng file';

  @override
  String get signalFramesPerPacket => 'Mga frame / packet';

  @override
  String get signalMaxPacket => 'Pinakamalaking packet';

  @override
  String get signalNoRipDescription =>
      'Walang nahanap na impormasyon ng pag-rip o pagpapatunay para sa kantang ito.';

  @override
  String get signalNotReported => 'Hindi iniulat';

  @override
  String get signalNotVerified => 'Hindi napatunayan';

  @override
  String get signalOrangeSurfaceFromTheReplay =>
      'Signal-orange na ibabaw mula sa pabalat ng Replay';

  @override
  String get signalRecordingUnavailable => 'Walang kasaysayan ng pag-rip';

  @override
  String get signalRipDescription =>
      'Impormasyon mula sa rip log, hindi yugto ng kasalukuyang path ng pagtugtog.';

  @override
  String get signalRipProvenance => 'Pinagmulan ng rip';

  @override
  String get signalRipper => 'Ripper';

  @override
  String get signalServiceInterval => 'Service interval';

  @override
  String get signalSnapshot => 'Snapshot';

  @override
  String get signalSnapshotAtOpen => 'Snapshot noong buksan';

  @override
  String get signalSourceDescription =>
      'Mga katangian ng pinagmulang file, hindi ang output na ipinapadala sa aparato.';

  @override
  String get signalSourceDetails => 'Mga detalye ng pinagmulang format';

  @override
  String get signalSubslot => 'Subslot';

  @override
  String get signalSyncType => 'Uri ng sync';

  @override
  String get signalTarget => 'target';

  @override
  String get signalTestCrc => 'Test CRC';

  @override
  String get signalTransportFormat => 'Transport';

  @override
  String get signalUnderruns => 'Mga underrun';

  @override
  String get signalUsageType => 'Uri ng paggamit';

  @override
  String get signalUsbDescription =>
      'Mga halaga ng transport noong buksan ang pahinang ito. Hindi ito live na packet trace.';

  @override
  String get signalUsbMissingDescription =>
      'Sa direktang USB path lamang iniulat ang mga detalye ng URB. Walang hinuhulaang aktibidad ng transfer.';

  @override
  String get signalUsbTransport => 'USB transport';

  @override
  String get signalUsbUnavailable => 'Walang detalye ng USB transport';

  @override
  String get signalVerificationMissing => 'Hindi iniulat ang pagpapatunay';

  @override
  String get signalVerifiedInLog => 'Napatunayan sa log';

  @override
  String get silkySmoothBZierCurvesFluid =>
      'Napakakinis na mga kurbang Bézier — dumadaloy at natural';

  @override
  String get similarArtists => 'Mga katulad na kumanta';

  @override
  String get simple => 'Simple';

  @override
  String get simpleMode => 'Simpleng mode';

  @override
  String get simplifiedChinese => 'Pinasimpleng Tsino';

  @override
  String get single => 'Isa';

  @override
  String get size => 'Laki';

  @override
  String get sizing => 'Pagsukat';

  @override
  String get skip => 'Laktawan';

  @override
  String get skipUnsupportedFilesAndHiddenNomedia =>
      'Laktawan ang mga hindi suportadong file at nakatagong direktoryong .nomedia';

  @override
  String skippedUnmatchedEntr(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hindi tugmang tala',
      one: '$count hindi tugmang tala',
    );
    return ' Nilaktawan ang $_temp0.';
  }

  @override
  String get sleepTimer => 'Timer ng pagtulog';

  @override
  String get sleepTimer2 => 'Timer ng pagtulog';

  @override
  String get sleeves => 'Mga pabalat';

  @override
  String get slope => 'Slope';

  @override
  String get smbInvalidServerUrl =>
      'Gamitin ang smb://server/share o smb://server/share/folder. Ilagay ang mga kredensyal sa mga field ng username at password, hindi sa URL.';

  @override
  String get smbSigningRequired =>
      'Kailangan ng server ang SMB signing. Gumamit ng account na pinapayagan ng patakaran sa seguridad ng server; maaaring hindi payagan ang guest access.';

  @override
  String get smbCacheWriteFailed =>
      'Hindi mai-save ang SMB download. Suriin ang natitirang storage sa telepono, saka subukan muli.';

  @override
  String get smbDownloadIncomplete =>
      'Hindi natapos ang SMB download. Suriin ang koneksyon at subukan muli; hindi patutugtugin ang hindi kumpletong file.';

  @override
  String get smbPathNotFound =>
      'Hindi nahanap ang SMB folder o file. Suriin ang folder sa URL ng server o i-sync muli ang aklatan.';

  @override
  String get smbDecodeFailed =>
      'Na-download ang SMB file, pero hindi masimulan ang pagpapatugtog. Subukang patugtugin ang parehong file nang lokal sa Flick at suriin ang napiling audio output.';

  @override
  String get smbOperationFailed =>
      'Nabigo ang SMB operation. Patakbuhin ang Test Connection at suriin ang SMB stage/code sa log bago subukan muli.';

  @override
  String get smbAccessDenied =>
      'Hindi pinapayagan ang pag-access. Suriing nababasa ng account ang share na ito.';

  @override
  String get smbAuthFailed =>
      'Tinanggihan ng server ang username o password. Suriin ang account — maaaring ituring ng Samba na guest ang mga hindi kilalang user.';

  @override
  String get smbConnectionRefused =>
      'Tinanggihan ang koneksiyon. Suriing naka-on ang file sharing at naaabot ang port 445.';

  @override
  String get smbCouldNotReach =>
      'Hindi maabot ang server. Suriin ang IP address at tiyaking nasa iisang network ang telepono.';

  @override
  String get smbHostNotResolved =>
      'Hindi matukoy ang pangalan ng server. Gamitin ang IP address — hindi matukoy ng Android ang mga pangalang NetBIOS/.local.';

  @override
  String get smbMissingServerAddress =>
      'Walang address ng server — gamitin ang smb://host/share (hal. smb://nas/music).';

  @override
  String get smbMissingShareName =>
      'Walang pangalan ng share — gamitin ang smb://host/share (hal. smb://nas/music).';

  @override
  String get smbServerUnresponsive =>
      'Hindi na tumutugon ang server. Suriin ang server at subukan muli.';

  @override
  String get smbShareNotFound =>
      'Tumugon ang server ngunit hindi nahanap ang share. Suriin ang pangalan ng share sa URL.';

  @override
  String get smbSharesCanBeAddedNow =>
      'Kumokonekta ang mga SMB2/3 share sa pamamagitan ng nakapaloob na client. Ilagay ang share URL (smb://host/share) at mag-sign in kung hihingin ng server.';

  @override
  String get smbTimedOut =>
      'Naubos ang oras. Gamitin ang IP ng server (hindi pangalang NetBIOS/.local), suriin ang port 445, at tiyaking nasa iisang network ang telepono.';

  @override
  String get smooth => 'Makinis';

  @override
  String get smoothsPeaksAndRaisesBodyBefore =>
      'Pinapakinis ang mga peak at pinapalakas ang katawan ng tunog bago saluhin ng limiter ang mga transient.';

  @override
  String get snappy => 'Mabilis tumugon';

  @override
  String get softDetailBalanced => 'Banayad na detalye, balanse';

  @override
  String get softHighlightBehindTheSelectedSong =>
      'Banayad na diin sa likod ng napiling kanta';

  @override
  String get softwareAppControlled => 'Software (kontrolado ng app)';

  @override
  String get solid => 'Buo';

  @override
  String get soloDeveloper => 'Nag-iisang developer';

  @override
  String get someOnlineFeaturesMayNotWork =>
      '  ·  Maaaring hindi gumana ang ilang tampok online';

  @override
  String get someWordsAreStillUntimedFinish =>
      'May mga salita pang walang oras. Tapusin ang pagkuha sa Word Sync mode.';

  @override
  String get somethingWentWrong => 'May nagkaproblema';

  @override
  String song2(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kanta',
      one: '$count kanta',
    );
    return '$_temp0';
  }

  @override
  String song3(int count, Object server) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kanta',
      one: '$count kanta',
    );
    return '$_temp0 · $server';
  }

  @override
  String get songActions => 'Mga aksiyon sa kanta';

  @override
  String get songArtist => 'Kumanta';

  @override
  String get songCount => 'Bilang ng kanta';

  @override
  String get songGestures => 'Mga galaw sa kanta';

  @override
  String get songHasNoFilePath => 'Walang file path ang kanta.';

  @override
  String get songMetadata => 'Metadata ng kanta';

  @override
  String get songTitle => 'Pamagat ng kanta';

  @override
  String songUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'kanta',
      one: 'kanta',
    );
    return '$_temp0';
  }

  @override
  String get songViewList => 'Tanaw ng kanta: Listahan';

  @override
  String get songViewOrbital => 'Tanaw ng kanta: Orbital';

  @override
  String songs(Object arg1, Object arg2) {
    return '$arg1 • $arg2 kanta';
  }

  @override
  String songs12(Object arg1) {
    return '$arg1 kanta';
  }

  @override
  String songs13(Object count) {
    return '$count kanta';
  }

  @override
  String get songs14 => 'Mga kanta';

  @override
  String songs15(Object arg1) {
    return '$arg1 kanta';
  }

  @override
  String songs2(Object songCount) {
    return '$songCount kanta';
  }

  @override
  String songs3(Object arg1) {
    return '$arg1 kanta';
  }

  @override
  String songs4(Object _totalSongs) {
    return '$_totalSongs kanta';
  }

  @override
  String songs5(Object arg1) {
    return '$arg1 kanta';
  }

  @override
  String songs9(Object arg1) {
    return '$arg1 kanta';
  }

  @override
  String songsAlbums(Object arg1, Object uniqueAlbums) {
    return '$arg1 kanta • $uniqueAlbums album';
  }

  @override
  String songsAlbums2(Object arg1, Object albumCount) {
    return '$arg1 kanta · $albumCount album';
  }

  @override
  String get songsBeforeTheTappedTrackQueue =>
      'Ilalagay sa dulo ng pila ang mga kantang nauuna sa pinindot na kanta';

  @override
  String get songsCategories => 'Mga kanta at kategorya';

  @override
  String songsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kanta',
      one: '$count kanta',
    );
    return '$_temp0';
  }

  @override
  String songsFound(Object arg1) {
    return '$arg1 kanta ang nahanap';
  }

  @override
  String songsIn(int songs, int folders) {
    String _temp0 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs kanta',
      one: '$songs kanta',
    );
    String _temp1 = intl.Intl.pluralLogic(
      folders,
      locale: localeName,
      other: '$folders folder',
      one: '$folders folder',
    );
    return '$_temp0 sa $_temp1';
  }

  @override
  String songsInRotation(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kanta sa iyong pag-ikot',
      one: '$count kanta sa iyong pag-ikot',
    );
    return '$_temp0';
  }

  @override
  String songsU2022Albums(Object arg1, Object uniqueAlbums) {
    return '$arg1 kanta • $uniqueAlbums album';
  }

  @override
  String get songsYouPlayWillAppearHere =>
      'Dito lilitaw ang mga kantang patutugtugin mo';

  @override
  String get songsYouScanIntoYourLibrary =>
      'Dito lilitaw ang mga kantang na-scan sa iyong aklatan';

  @override
  String get sortBy => 'AYUSIN AYON SA';

  @override
  String get startupTab => 'Tab sa pagbubukas';

  @override
  String get startupTabAutomaticDescription =>
      'Gamitin ang default na tab kapag binuksan ang Flick';

  @override
  String get sortFilter => 'Ayusin at salain';

  @override
  String get sortSongs => 'Ayusin ang mga kanta';

  @override
  String get source => 'Pinagmulan';

  @override
  String get sourceRate => 'Source rate';

  @override
  String get spaceBetweenTheTwoBars => 'Pagitan ng dalawang bar';

  @override
  String get spaceOdyssey => 'Paglalakbay sa kalawakan';

  @override
  String get spanishDraftDescription =>
      'Latin American Spanish. Draft copy para sa review ng native speaker.';

  @override
  String get spatialTime => 'Espasyo at oras';

  @override
  String get speedUp => 'Pabilisin';

  @override
  String get springPhysicsEnergeticAndReactive =>
      'Galaw na parang spring — masigla at tumutugon';

  @override
  String get squareRoot => 'Square Root';

  @override
  String get stampNext => 'Itala at sumunod';

  @override
  String get stampNow => 'Itala ang oras ngayon';

  @override
  String get stampThisLineFirstToEdit =>
      'Itala muna ang oras ng linyang ito upang mabago ang timeline ng mga salita nito.';

  @override
  String get standard => 'Karaniwan';

  @override
  String get standard60hz => 'Karaniwan (60Hz)';

  @override
  String get standardBluetoothRoutingViaAndroid =>
      'Karaniwang ruta ng Bluetooth sa pamamagitan ng Android';

  @override
  String get standardEngine => 'Standard (just_audio)';

  @override
  String get starlightSerenade => 'Harana sa ilalim ng mga bituin';

  @override
  String get start => 'Simulan';

  @override
  String get startAtNow => 'Magsimula sa ngayon';

  @override
  String get startBuildingYourHome =>
      'Simulang buuin ang iyong pangunahing pahina';

  @override
  String get startPlayingToPopulateThisSpace =>
      'Magpatugtog upang mapunan ang bahaging ito';

  @override
  String get startStreaming => 'Simulan ang pag-stream';

  @override
  String get startedPresetDownload => 'Nagsimula ang pag-download ng preset.';

  @override
  String get state => 'Kalagayan';

  @override
  String get status => 'Katayuan';

  @override
  String get stepByStepWalkthroughOfThe => 'Hakbang-hakbang na gabay sa app';

  @override
  String get stereo => 'Stereo';

  @override
  String get stop => 'Ihinto';

  @override
  String get stopAtTheEndOfThe => 'Huminto sa dulo ng kasalukuyang listahan';

  @override
  String get stopCasting => 'Ihinto ang pag-cast';

  @override
  String get stopStreaming => 'Ihinto ang pag-stream';

  @override
  String get stopUsbOnQuit => 'Ihinto ang USB kapag lumabas';

  @override
  String get stopWhenTheQueueEnds => 'Huminto kapag naubos ang pila';

  @override
  String stoppingIn(Object arg1) {
    return 'Hihinto sa loob ng $arg1';
  }

  @override
  String get storage => 'Imbakan';

  @override
  String get storageAccessIsRequiredToScan =>
      'Kailangan ang access sa imbakan upang i-scan at basahin ang mga file ng musika, kunin ang metadata, mag-import/mag-export ng mga preset ng EQ, at i-save ang mga larawan ng buod. Lahat ng pagproseso ay ginagawa sa aparato.';

  @override
  String get storagePermissionRequiredForRecap =>
      'Kailangan ang pahintulot sa imbakan upang i-save ang mga larawan ng buod sa bersiyong ito ng Android.';

  @override
  String get storagePermissions => 'Mga pahintulot sa imbakan';

  @override
  String get storeOn => 'Iimbak sa';

  @override
  String get storedAsASaltedHashNever =>
      'Naka-encrypt ang salted hash sa device na ito';

  @override
  String get storedEncodedPlaybackUnavailableInThis =>
      'Naka-encrypt sa device na ito at ginagamit sa pag-sign in gamit ang NTLM';

  @override
  String get stormChasers => 'Mga humahabol sa bagyo';

  @override
  String get strategy => 'Paraan';

  @override
  String get stream => 'Stream';

  @override
  String get streamConfigurationNotAvailable =>
      'Walang makuhang pagsasaayos ng stream';

  @override
  String get streamStable => 'Matatag ang stream';

  @override
  String get streaming => 'Nag-i-stream';

  @override
  String get streamingFromQueue => 'Nag-i-stream mula sa pila';

  @override
  String get stretchNonSquareArt => 'I-stretch ang hindi parisukat na larawan';

  @override
  String get strong => 'Malakas';

  @override
  String get studioGradeOutputForExternalDacs =>
      'Direktang output para sa panlabas na DAC at headphone amp. Nilalaktawan ang audio processing ng Android kapag sinusuportahan ito ng nakakonektang device.';

  @override
  String get sub => 'Sub';

  @override
  String subfolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count subfolder',
      one: '$count subfolder',
    );
    return '$_temp0';
  }

  @override
  String get subsonic => 'Subsonic';

  @override
  String get subsonicServersSyncAndStreaming =>
      'Mga Subsonic server, pagsabay, at pag-stream';

  @override
  String get subtle => 'Banayad';

  @override
  String get support => 'Suporta';

  @override
  String get supportDevelopmentOnBuyMeACoffee =>
      'Suportahan ang pagbuo sa Buy Me a Coffee';

  @override
  String get supportDevelopmentOnKoFi => 'Suportahan ang pagbuo sa Ko-fi';

  @override
  String get supportFlick => 'Suportahan ang Flick';

  @override
  String get supportFlickOnKoFi => 'Suportahan ang Flick sa Ko-fi';

  @override
  String get surfaceShading => 'Paglililim ng ibabaw';

  @override
  String get sweepAHighlightThroughWordsAs =>
      'Idaan ang diin sa mga salita habang kinakanta ang mga ito';

  @override
  String get swipe => 'Mag-swipe';

  @override
  String get swipeActions => 'Mga aksiyon ng pag-swipe';

  @override
  String get swipeHorizontallyToFineTuneEach =>
      'Mag-swipe pahalang upang pinuhin ang bawat gitnang band.';

  @override
  String get swipeLeftRightToSkipTracks =>
      'Mag-swipe pakaliwa/pakanan upang lumipat ng kanta';

  @override
  String get swipeLeftToUnfavoriteASong =>
      'Mag-swipe pakaliwa upang alisin ang kanta sa mga paborito';

  @override
  String get swipeSongsLeftToQueueOr =>
      'I-swipe pakaliwa ang kanta para ipila o pakanan para gawing paborito';

  @override
  String get swipeToShowOrHideThe =>
      'Mag-swipe upang ipakita o itago ang visualizer';

  @override
  String get switchSongs => 'Lumipat ng kanta';

  @override
  String get switchToTheExclusiveUsbPath =>
      'Awtomatikong lumipat sa eksklusibong USB path kapag may ikinabit na DAC. Tinatandaan ang mga tinanggihang DAC.';

  @override
  String get switchedBackToTheAutomaticLyrics =>
      'Bumalik sa awtomatikong pinagmulan ng lirika.';

  @override
  String get syllablesTapALetterToSplit =>
      'Mga pantig — pindutin ang titik upang hatiin o pagsamahin:';

  @override
  String get symmetricalBarsMirroredFromTheCenter =>
      'Magkabilang bar na magkatulad mula sa gitna';

  @override
  String get sync => 'Isabay';

  @override
  String syncFailed(Object e) {
    return 'Hindi naisabay: $e';
  }

  @override
  String get syncNow => 'Isabay ngayon';

  @override
  String get syncServerPlaylists => 'Isabay ang mga talaan ng kanta ng server';

  @override
  String get synced => 'Naisabay';

  @override
  String synced2(Object arg1) {
    return 'Naisabay ang $arg1';
  }

  @override
  String get syncedLrc => 'LRC na may oras';

  @override
  String syncedPlaylistFromServers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count talaan ng kanta',
      one: '$count talaan ng kanta',
    );
    return 'Naisabay ang $_temp0 mula sa mga server';
  }

  @override
  String get syncing => 'Isinasabay…';

  @override
  String get synthwaveCity => 'Lungsod ng Synthwave';

  @override
  String get system => 'Sistema';

  @override
  String get systemAndroidMixer => 'Sistema (Android mixer)';

  @override
  String get tagsWereWrittenButCouldNot =>
      'Naisulat ang mga tag ngunit hindi nakumpirma sa muling pagbasa ng file. Itutugma ng muling pag-scan ang anumang pagkakaiba.';

  @override
  String tap(Object label) {
    return 'Pindutin: \"$label\"';
  }

  @override
  String get tapABandToExpandDrag =>
      'Pindutin ang band upang palawakin. Hilahin ang knob upang baguhin. Pindutin ang halaga upang direktang mag-type.';

  @override
  String get tapAllOrEnableAChip =>
      'Pindutin ang Lahat o pumili ng kategorya upang makita ang mga resulta';

  @override
  String get tapChipsToFilterCategories =>
      'Pindutin ang mga chip upang salain ang mga kategorya';

  @override
  String get tapEditTextTopRight =>
      '1. Pindutin ang \"Baguhin ang teksto\" (kanang itaas) at idikit ang lirika — isang linya sa bawat hanay.\n2. Patugtugin ang kanta.\n3. Piliin ang kasalukuyang linya sa listahan ng Mga linya.\n4. Pindutin ang \"Itala at sumunod\" kapag narinig mo ang linyang iyon.\n5. I-save kapag tapos na.';

  @override
  String get tapTheHeartIconOnAny =>
      'Pindutin ang puso sa alinmang kanta\nupang idagdag sa iyong mga paborito';

  @override
  String get tapToInspect12602280Png =>
      'Pindutin upang suriin · 1260 × 2280 PNG';

  @override
  String get tapToPreview => 'Pindutin para sa paunang tingin';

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
    return 'Pagsubok: $arg1';
  }

  @override
  String get testConnection => 'Subukan ang koneksiyon';

  @override
  String get textGestures => 'Teksto at mga galaw';

  @override
  String get textPlacement => 'Puwesto ng teksto';

  @override
  String get textPlacement2 => 'Puwesto ng teksto';

  @override
  String get textSize => 'Laki ng teksto';

  @override
  String get textSize2 => 'Laki ng teksto';

  @override
  String get theAppDoesNotKnowinglyCollect =>
      'Hindi sadyang nangongolekta ang app ng anumang impormasyon mula sa sinuman, anuman ang edad.';

  @override
  String get theAppQueriesPublicApisMusicbrainz =>
      'Naghahanap ang app sa mga pampublikong API (MusicBrainz/Cover Art Archive, iTunes/Apple Music, Deezer, at LRCLib, lyrics.ovh, at Better Lyrics) ng album art, metadata, at lyrics. Metadata ng lokal na musika ang gamit sa paghahanap, at lokal na naka-cache ang mga na-download na nilalaman.';

  @override
  String get theAudioEngineDeterminesHowYour =>
      'Ang audio engine ang humuhubog kung paano tumutugtog ang iyong musika. Bawat opsyon ay may iba\'t ibang balance sa features, compatibility, at reliability.';

  @override
  String get theIsochronousUsbEngineWillBe =>
      'Ihihinto ang Flick\'s Bit-Perfect Engine kapag lumabas sa app.';

  @override
  String get theIsochronousUsbEngineWillStay =>
      'Mananatiling gumagana ang Flick\'s Bit-Perfect Engine kapag lumabas sa app.';

  @override
  String get theNamesShowingUpAgainAnd =>
      'Mga pangalang paulit-ulit na lumilitaw sa iyong kamakailang pila.';

  @override
  String get thePosterIsNotReadyYet =>
      'Hindi pa handa ang poster. Subukang i-save muli.';

  @override
  String get theTracksDominatingYourWeeklyAnd =>
      'Mga kantang nangingibabaw sa iyong lingguhan at buwanang buod.';

  @override
  String get thisAppIsBuiltByA =>
      'Binuo ang app na ito ng nag-iisang developer na walang badyet. Kung mahal mo ang tapat na tunog, pag-isipang suportahan ang pagbuo nito sa Ko-fi.';

  @override
  String get thisClearsYourCurrentDayStreak =>
      'Aalisin nito ang kasalukuyang sunod-sunod na araw at lahat ng nakamit na yugto nito. Hindi ito maibabalik.';

  @override
  String get thisDevice => 'Ang aparatong ito';

  @override
  String get thisFolderAppearsToBeEmpty =>
      'Mukhang walang laman ang folder na ito';

  @override
  String get thisMonth => 'Ngayong buwan';

  @override
  String get thisMonthSRecap => 'Buod ng buwang ito';

  @override
  String thisRemovesAllEntriesFromMemory(Object arg1) {
    return 'Aalisin nito ang lahat ng $arg1 tala sa memory.';
  }

  @override
  String get thisSlowsPlaybackTo432440 =>
      'Pinababagal nito ang pagtugtog sa 432/440 (humigit-kumulang 1.8% na mas mababang pitch at tempo) at pinapatay ang bit-perfect passthrough. Bahagyang bababa ang tono ng musika. I-on lamang kung sadyang nais mo ang A=432 tuning.';

  @override
  String get thisSongHasNoFilePath =>
      'Walang file path ang kantang ito at hindi ito mababago.';

  @override
  String get thisSongIsMissingAlbumMetadata =>
      'Walang metadata ng album ang kantang ito, kaya limitado ang pagtutugma online.';

  @override
  String get thisSongOnly => 'Kantang ito lamang';

  @override
  String get thisWeek => 'Ngayong linggo';

  @override
  String get thisWeekSRecap => 'Buod ng linggong ito';

  @override
  String get thisYearSRecap => 'Buod ng taong ito';

  @override
  String get threshold => 'Threshold';

  @override
  String get thunderRoad => 'Daan ng kulog';

  @override
  String get time => 'Oras';

  @override
  String get timeShift => 'Pag-usog ng oras';

  @override
  String get timestamp => 'Tatak ng oras';

  @override
  String get tintedFromTodaySTopCover =>
      'May tint mula sa nangungunang pabalat ngayong araw';

  @override
  String get tips => 'Mga payo';

  @override
  String get title => 'Pamagat';

  @override
  String get toRemove => 'Aalisin';

  @override
  String get today => 'Ngayon';

  @override
  String get todaySRecap => 'Buod ngayong araw';

  @override
  String get toneControls => 'Mga kontrol ng tono';

  @override
  String get tools => 'Mga kasangkapan';

  @override
  String get top => 'Itaas';

  @override
  String get topAlbum => 'Nangungunang album';

  @override
  String get topArtist => 'Nangungunang kumanta';

  @override
  String get topArtists => 'Mga nangungunang kumanta';

  @override
  String get topSongs => 'Mga nangungunang kanta';

  @override
  String get topSongs2 => 'Mga nangungunang kanta';

  @override
  String get total => 'Kabuuan';

  @override
  String get track => 'Kanta';

  @override
  String track2(Object arg1) {
    return 'Kanta $arg1';
  }

  @override
  String get track3 => 'Kanta #';

  @override
  String get trackBitDepth => 'Bit depth ng kanta';

  @override
  String get trackChannels => 'Mga channel ng kanta';

  @override
  String get trackConsecutiveListeningDaysAndShow =>
      'Itala ang sunod-sunod na araw ng pakikinig at ipakita ang abiso';

  @override
  String get trackCount => 'Bilang ng kanta';

  @override
  String get trackDsdRate => 'DSD rate ng kanta';

  @override
  String get trackNumber => 'Numero ng kanta';

  @override
  String get trackSampleRate => 'Sample rate ng kanta';

  @override
  String get trackThumbnails => 'Maliliit na larawan ng kanta';

  @override
  String get trackTime => 'Oras ng kanta';

  @override
  String get trackTimeSumsTheFullDuration =>
      'Binibilang ng oras ng kanta ang buong tagal ng mga naitalang pagtugtog.';

  @override
  String tracks(Object _totalTracks) {
    return '$_totalTracks kanta';
  }

  @override
  String tracks2(Object arg1) {
    return '$arg1 kanta';
  }

  @override
  String tracks3(Object arg1) {
    return '$arg1 kanta';
  }

  @override
  String tracks4(Object arg1) {
    return '$arg1 kanta';
  }

  @override
  String tracks5(Object arg1, Object arg2) {
    return '$arg1 · $arg2 kanta';
  }

  @override
  String tracks6(Object arg1) {
    return '$arg1 kanta';
  }

  @override
  String tracks7(Object trackCount, Object arg1) {
    return '$trackCount kanta • $arg1';
  }

  @override
  String tracks8(Object arg1) {
    return '$arg1 kanta';
  }

  @override
  String tracksLikedSongsPlaylists(
    Object songCount,
    Object favoriteCount,
    Object playlistCount,
  ) {
    return '$songCount na kanta\n$favoriteCount mga paborito mo\n$playlistCount playlist';
  }

  @override
  String tracksReadyToRevisit(Object favoritesCount) {
    return '$favoritesCount kantang handang balikan';
  }

  @override
  String get tracksThatFitTheQuieterSide =>
      'Mga kantang tugma sa mas tahimik mong pakikinig.';

  @override
  String get transparent => 'Aninag';

  @override
  String get treble => 'Treble';

  @override
  String get trueRandomMayRepeatBeforeList =>
      'Tunay na sapalaran (maaaring maulit bago matapos ang listahan)';

  @override
  String get truncate => 'Putulin';

  @override
  String get tryAdjustingYourSearchQuery =>
      'Subukang baguhin ang iyong hinahanap';

  @override
  String get tryAgain => 'Subukan muli';

  @override
  String get tryAnotherKeywordOrEnableMore =>
      'Subukan ang ibang salita o magdagdag ng mga kategorya';

  @override
  String get tryOriginalSearch => 'Subukan ang orihinal na paghahanap';

  @override
  String get tryPickingALocalImageIf =>
      'Subukang pumili ng lokal na larawan kung hindi karaniwan ang metadata ng release.';

  @override
  String get turnOff432HzTuningTo =>
      'I-off ang 432 Hz tuning upang magamit ang crossfade';

  @override
  String get turnOff432HzTuningTo2 =>
      'I-off ang 432 Hz tuning upang magamit ang crossfeed';

  @override
  String get u162ByteSubslotsLlRr => 'U16 — 2-byte subslot, LL|RR';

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
      'U32 — 4-byte subslot, LLLL|RRRR (luma)';

  @override
  String get u8ByteInterleavedLrlr => 'U8 — byte-interleaved LRLR';

  @override
  String get u8ByteInterleavedRecommendedDefault =>
      'U8 — byte-interleaved, inirerekomendang default';

  @override
  String get uac2AndEqualizer => 'UAC2 at equalizer';

  @override
  String get uac2IsNotAvailableOnThis =>
      'Hindi magagamit ang UAC2 sa platform na ito';

  @override
  String get uac2NotAvailableOnThisPlatform => 'Walang UAC2 sa platform na ito';

  @override
  String get uac2Preferences => 'Mga kagustuhan sa UAC2';

  @override
  String get uac2PreferencesResetSuccessfully =>
      'Matagumpay na na-reset ang mga kagustuhan sa UAC2';

  @override
  String get uiCustomization => 'Pagpapasadya ng UI';

  @override
  String get ultra => 'Ultra';

  @override
  String get unableToCheckForUpdatesRight =>
      'Hindi makapaghanap ng update ngayon.';

  @override
  String get unableToLoadPatchNotesRight =>
      'Hindi ma-load ang mga tala ng pagbabago ngayon.';

  @override
  String get unableToOpenAllFilesAccess =>
      'Hindi mabuksan ang mga setting ng All Files Access';

  @override
  String get unableToOpenBatteryOptimizationSettings =>
      'Hindi mabuksan ang mga setting ng pagtitipid sa baterya';

  @override
  String unavailable(Object featureName) {
    return 'Hindi magagamit ang $featureName';
  }

  @override
  String get unavailable2 => 'Hindi magagamit';

  @override
  String underruns(Object arg1) {
    return '$arg1 underrun';
  }

  @override
  String get undo => 'Ibalik';

  @override
  String get unfavorite => 'Alisin sa mga paborito';

  @override
  String get unfavoriteSelected => 'Alisin ang napili sa mga paborito';

  @override
  String get uniqueArtists => 'Mga natatanging kumanta';

  @override
  String get universalCompatibility => 'Pangkalahatang compatibility';

  @override
  String get unknown => 'Hindi kilala';

  @override
  String get unknownAlbum => 'Hindi kilalang album';

  @override
  String get unknownArtist => 'Hindi kilalang kumanta';

  @override
  String get unknownBitrate => 'Hindi kilalang bitrate';

  @override
  String get unknownFolder => 'Hindi kilalang folder';

  @override
  String get unknownLastFmError => 'Hindi kilalang error sa Last.fm';

  @override
  String get unknownTitle => 'Hindi kilalang pamagat';

  @override
  String get unknownTrack => 'Hindi kilalang kanta';

  @override
  String unlocked(Object unlocked, Object arg1) {
    return '$unlocked / $arg1 nakamit';
  }

  @override
  String unlocked3(Object _milestonesUnlocked, Object arg1) {
    return '$_milestonesUnlocked / $arg1 nakamit';
  }

  @override
  String get unmute => 'Ibalik ang tunog';

  @override
  String get unreported => 'Hindi iniulat';

  @override
  String get unsavedChanges => 'Mga pagbabagong hindi pa na-save';

  @override
  String get upNext => 'Susunod';

  @override
  String upcomingSong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count susunod na kanta',
      one: '$count susunod na kanta',
    );
    return '$_temp0';
  }

  @override
  String get update => 'I-update';

  @override
  String get updateAvailable => 'Yun oh! May bagong update na naman!';

  @override
  String get updateAvailableOnThePlayStore =>
      'May bagong update sa Play Store.';

  @override
  String get updateNoticeHidden => 'Naitago ang abiso ng update.';

  @override
  String get aNewerFlickBuildOnGithub =>
      'May mas bagong Flick build sa GitHub.';

  @override
  String get betaUpdateAvailable => 'May Available na Beta Update';

  @override
  String get betaUpdateSubtitle =>
      'May pre-release build na available para sa testing.';

  @override
  String get downloadBetaUpdate => 'I-download ang Beta';

  @override
  String get getBetaUpdate => 'Kunin ang beta build mula sa GitHub.';

  @override
  String get updateAvailableOnGithub => 'May update sa GitHub.';

  @override
  String get updateChannel => 'Update Channel';

  @override
  String get updateChannelStable => 'Mga stable release';

  @override
  String get updateChannelStableSubtitle =>
      'Mga ganap nang release na Flick build lang ang iaalok.';

  @override
  String get updateChannelBeta => 'Mga pre-release';

  @override
  String get updateChannelBetaSubtitle =>
      'Mga beta build para sa testing lang ang iaalok.';

  @override
  String get updateChannelBoth => 'Stable at pre-releases';

  @override
  String get updateChannelBothSubtitle =>
      'Ipakita ang update notice para sa dalawang channel.';

  @override
  String updated(Object arg1) {
    return 'Na-update ang $arg1';
  }

  @override
  String updatedAlbumArtFor(Object arg1) {
    return 'Na-update ang larawan ng album para sa \"$arg1\".';
  }

  @override
  String updatedAlbumArtFor2(Object arg1) {
    return 'Na-update ang larawan ng album para sa \"$arg1\".';
  }

  @override
  String get updates => 'Mga update';

  @override
  String get updatesAboutAndSupport => 'Mga update, tungkol, at suporta';

  @override
  String get upload => 'I-upload';

  @override
  String uploadFailed(Object arg1) {
    return 'Hindi na-upload ($arg1).';
  }

  @override
  String uploadFailed2(Object e) {
    return 'Hindi na-upload: $e';
  }

  @override
  String get uploadLogsAsALink => 'I-upload ang mga log bilang link?';

  @override
  String get upnpDlna => 'UPnP / DLNA';

  @override
  String get urbPacket => 'URB packet';

  @override
  String get urbTransfer => 'URB transfer';

  @override
  String get urbanEchoes => 'Mga alingawngaw ng lungsod';

  @override
  String get usbAudioClass20Devices =>
      'Lokal na ina-access ang mga USB Audio Class 2.0 device (panlabas na DAC/AMP) para sa bit-perfect na pagtugtog. Walang impormasyon ng USB device na ipinapadala sa labas.';

  @override
  String get usbAudioDevice => 'USB audio device';

  @override
  String get usbAudioDevices => 'Mga USB audio device';

  @override
  String get usbAudioError => 'Error sa USB audio';

  @override
  String get usbAudioUac2 => 'USB Audio (UAC2)';

  @override
  String get usbBufferDelay => 'Pagkaantala ng buffer ng USB';

  @override
  String usbBufferDelayEstimate(int ms) {
    return '≈ $ms ms';
  }

  @override
  String get usbBufferDelayNote =>
      'Tinatayang audio na nakapila sa buffer ng USB ng Flick. Hindi kasama ang pagproseso ng Android, paglipat ng USB, at latency ng DAC.';

  @override
  String get usbDacAutoBitPerfectOffers =>
      'Na-reset ang mga awtomatikong alok na bit-perfect sa USB DAC.';

  @override
  String get usbDacsHeadphonesAndReferenceGear =>
      'Mga USB DAC, headphone, at sangguniang kagamitan upang subukan at paghusayin ang kalidad ng pagtugtog.';

  @override
  String get usbDeviceAccess => 'Access sa USB device';

  @override
  String get usbNotConnected => 'Hindi nakakonekta ang USB';

  @override
  String get usbRouteVolume => 'Volume ng USB route';

  @override
  String get usbStorageNotConnected => 'Hindi nakakonekta ang USB storage';

  @override
  String get usbVolume => 'Volume ng USB';

  @override
  String get usbVolumeInSettings => 'Volume ng USB sa Mga pagsasaayos';

  @override
  String get usbVolumeOnHome => 'Volume ng USB sa pangunahing pahina';

  @override
  String get useAFixed48khz16bitOutput =>
      'Gumamit ng nakapirming 48kHz/16bit output para sa mas malawak na compatibility';

  @override
  String get useAaudioDirectlyLowestLatencyOn =>
      'Direktang gamitin ang AAudio. Pinakamababang latency sa Android 8.1 at mas bago.';

  @override
  String get useAlbumArtAsBackground =>
      'Gamitin ang larawan ng album bilang likuran';

  @override
  String get useAutoSource => 'Gamitin ang awtomatikong pinagmulan';

  @override
  String get useCurrentTime => 'Gamitin ang kasalukuyang oras';

  @override
  String get useExistingFile => 'Gamitin ang umiiral na file';

  @override
  String get useExistingFileInTheLyrics =>
      '- Iniuugnay ng \"Gamitin ang umiiral na file\" sa panel ng lirika ang `.lrc`, `.txt`, o `.xml` file.\n- Kung may mga linya pang walang oras, awtomatikong pupunan ng Flick ang mga ito.\n- Isinusulat ang na-save katabi ng kanta kung maaari; kung hindi, nag-iimbak ang Flick ng naka-link na kopya.';

  @override
  String get useFilesystemLevelScanningInsteadOf =>
      'Gumamit ng pag-scan sa filesystem sa halip na MediaStore para sa buong katumpakan ng mga tag';

  @override
  String get useMmSsCcEG => 'Gamitin ang mm:ss.cc, hal. 01:23.45';

  @override
  String get useTheCurrentAudioFileS =>
      'Gamitin ang pangalan ng kasalukuyang audio file kapag sine-save ang lirika sa loob ng app';

  @override
  String get useTheDefaultMonochromeTheme =>
      'Gamitin ang default na monochrome na tema.';

  @override
  String get useTheHighestFixedOutputRate =>
      'Gamitin ang pinakamataas na magagamit na nakapirming output rate at bit depth';

  @override
  String get useTheLegacyOpenslEsBackend =>
      'Gamitin ang lumang OpenSL ES backend. Pamalit para sa pag-troubleshoot ng mas luma o problemadong aparato.';

  @override
  String get useTheListSongsBrowser =>
      'Gamitin ang listahang tanaw ng mga kanta';

  @override
  String get useTheOrbitalSongsBrowser =>
      'Gamitin ang orbital na tanaw ng mga kanta';

  @override
  String get useTheVerifiedDirectUsbPath =>
      'Laktawan ang mga sinusuportahang software processing at hingin ang direktang USB path, para mapanatili ang orihinal na digital signal para sa panlabas na DAC.';

  @override
  String get userToken => 'User token';

  @override
  String get username => 'Username';

  @override
  String using(Object arg1) {
    return 'Ginagamit ang $arg1';
  }

  @override
  String using2(Object arg1) {
    return 'Ginagamit ang $arg1';
  }

  @override
  String get variableBitrateLowLatency =>
      'Pabago-bagong bitrate, mababang latency';

  @override
  String get variousArtists2 => 'Iba\'t ibang kumanta';

  @override
  String get velvetNoir => 'Itim na pelus';

  @override
  String get vendorId => 'Vendor ID';

  @override
  String get verboseDartRustAndCrashLogs =>
      'Detalyadong mga log ng Dart, Rust, at pag-crash';

  @override
  String get verified => 'Resulta ng check';

  @override
  String version(Object kAppVersion) {
    return 'Bersiyon $kAppVersion';
  }

  @override
  String version2(Object arg1) {
    return 'Bersiyon $arg1';
  }

  @override
  String get verticalBarsClassicSpectrumAnalyzer =>
      'Mga patayong bar — klasikong spectrum analyzer';

  @override
  String get verticalBarsThatAnimateAcrossThe =>
      'Mga patayong bar na gumagalaw sa buong screen.';

  @override
  String get verticalPosition => 'Patayong puwesto';

  @override
  String get vibrant => 'Matingkad';

  @override
  String get viewAsGrid => 'Tingnan bilang grid';

  @override
  String get viewAsList => 'Tingnan bilang listahan';

  @override
  String get viewMetadata => 'Tingnan ang metadata';

  @override
  String get viewOnboarding => 'Tingnan ang panimulang gabay';

  @override
  String get viewQueue => 'Tingnan ang pila';

  @override
  String get visualizer => 'Visualizer';

  @override
  String get visualizerAlbumColorsDescription =>
      'Sundin ang mga kulay ng pabalat; monochrome kapag walang magagamit';

  @override
  String get visualizerAnimationsOffApp =>
      'Nakapatay ang mga galaw sa Flick. Buksan ito sa Mga Setting → Interface → Mga galaw para gumalaw ang visualizer.';

  @override
  String get visualizerAnimationsOffSystem =>
      'Naka-on ang “Remove animations” sa accessibility settings ng Android. Mananatiling still ang visualizer hanggang muling buksan ang mga galaw.';

  @override
  String get visualizerAnimationsOffTitle => 'Nakapahinga ang visualizer';

  @override
  String get visualizerUnavailableBitPerfectTitle =>
      'Hindi available ang visualizer sa bit-perfect mode';

  @override
  String get visualizerUnavailableBitPerfectBody =>
      'Nilalaktawan ng bit-perfect mode ang processing sa direktang USB path, kaya walang processed stream na masusuri. Lumipat sa Flick\'s High Quality Engine para magamit ang live visualizer.';

  @override
  String get visualizerSwitchToHighQuality =>
      'Lumipat sa Flick\'s High Quality Engine';

  @override
  String get visualizerKeepBitPerfect => 'Panatilihin ang bit-perfect';

  @override
  String get visualizerSourceLiveFft => 'Pinagmulan: Live FFT (Rust)';

  @override
  String get visualizerSourceRustBody =>
      'Kinakalkula mula sa PCM stream ng Flick\'s High Quality Engine. Hindi kailangan ng microphone permission.';

  @override
  String get visualizerSourceLiveAndroid => 'Pinagmulan: Live (Android)';

  @override
  String get visualizerSourceUnavailable => 'Pinagmulan: Hindi available';

  @override
  String get visualizerSourceDsdUnavailable =>
      'Pinagmulan: Hindi available sa DSD';

  @override
  String get visualizerStandardMicTitle =>
      'Kailangan ng pahintulot sa mikropono';

  @override
  String get visualizerStandardMicBody =>
      'Binabasa ng visualizer ng Android ang output mix ng Standard (just_audio). Hindi nagre-record o nag-iimbak ang Flick ng audio. Gumagamit ang Flick\'s High Quality Engine ng sarili nitong FFT at hindi kailangan ang permission na ito.';

  @override
  String get visualizerUnavailableDsdTitle =>
      'Hindi available ang visualizer para sa DSD';

  @override
  String get visualizerUnavailableDsdBody =>
      'Direktang ipinapadala ang native at DoP DSD sa iyong DAC, kaya walang PCM stream na masusuri. Babalik ang visualizer sa mga PCM track.';

  @override
  String get visualizerPermissionDenied =>
      'Tinanggihan ang pahintulot sa mikropono. Hindi mababasa ng visualizer ng Android ang Standard (just_audio) output kung wala ito.';

  @override
  String get visualizerPausedBitPerfect =>
      'Naka-pause ang visualizer sa bit-perfect mode.';

  @override
  String get visualizerPausedDsd =>
      'Nakapahinga ang visualizer habang nagpe-play ng DSD.';

  @override
  String get visualizerBlocks => 'Kumukupas na mga bloke';

  @override
  String get visualizerBlocksDescription =>
      'Hinati-hating bar na may banayad na kumukupas na bakas';

  @override
  String get visualizerColors => 'Mga kulay';

  @override
  String get visualizerMonochrome => 'Monochrome';

  @override
  String get visualizerMonochromeDescription =>
      'Puti at abo, hiwalay sa pabalat ng album';

  @override
  String get visualizerRainbow => 'Bahaghari';

  @override
  String get visualizerRainbowDescription =>
      'Hanay ng mga kulay sa buong visualizer';

  @override
  String get visuals => 'Mga biswal';

  @override
  String get volume => 'Volume';

  @override
  String get volumeControl => 'Kontrol ng volume';

  @override
  String get volumeDipsWhileNotificationSoundsPlay =>
      'Humihina ang volume habang tumutunog ang mga abiso';

  @override
  String get volumeIsFixedWhileBitPerfect =>
      'Nakapirmi ang volume habang bit-perfect passthrough dahil walang USB hardware volume sa Flick. Gamitin ang mga kontrol ng aparato, o magpatugtog ng PCM na naka-off ang bit-perfect para sa software volume.';

  @override
  String get volumeIsFixedWhileBitPerfect2 =>
      'Nakapirmi ang volume habang bit-perfect passthrough dahil walang USB hardware volume sa Flick. Gamitin ang mga kontrol ng aparato, o magpatugtog ng PCM na naka-off ang bit-perfect para sa software volume.';

  @override
  String get directUsbFormatNotice =>
      'May nakarehistrong direktang USB DAC. Nilalaktawan ng direktang USB ang mixer at system volume ng Android. Ang ipinapakitang format ay ang hinihinging format ng nilalaman, hindi ang nasukat na output rate ng DAC.';

  @override
  String get usbVolumeSafetyPaused =>
      'The DAC volume could not be confirmed. Press Play to retry at a low level. If it still fails, reconnect the DAC.';

  @override
  String get usbHardwareVolumeUnavailable =>
      'Walang USB hardware volume sa Flick. Habang bit-perfect passthrough, gamitin ang pisikal na mga kontrol ng aparato. Para sa software volume, magpatugtog ng PCM na naka-off ang bit-perfect.';

  @override
  String usbHardwareVolumeError(String reason) {
    return 'USB hardware volume: $reason';
  }

  @override
  String wAgo(Object arg1) {
    return '$arg1 linggo ang nakalipas';
  }

  @override
  String get waitingForBrowserAuthorization =>
      'Hinihintay ang pahintulot sa browser...';

  @override
  String get waitingForPlayback => 'Naghihintay ng pagtugtog';

  @override
  String was(Object arg1) {
    return 'dati: $arg1';
  }

  @override
  String get wave => 'Alon';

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
      other: '$count kopya',
      one: '$count kopya',
    );
    return 'Ititira namin ang pinakamagandang bersiyon sa bawat pangkat (inuuna ang larawan ng album, saka ang pinakamataas na bitrate) at aalisin ang $_temp0. Hindi mabubura ang mga file sa imbakan.';
  }

  @override
  String weLlKeepYourCheckedVersion(int kept, int removed) {
    String _temp0 = intl.Intl.pluralLogic(
      kept,
      locale: localeName,
      other: '$kept bersiyong nilagyan mo ng tsek',
      one: '$kept bersiyong nilagyan mo ng tsek',
    );
    String _temp1 = intl.Intl.pluralLogic(
      removed,
      locale: localeName,
      other: '$removed iba pang kopya',
      one: '$removed iba pang kopya',
    );
    return 'Ititira namin ang $_temp0 at aalisin ang $_temp1 sa iyong aklatan. Hindi mabubura ang mga audio file sa imbakan.';
  }

  @override
  String get webdav => 'WebDAV';

  @override
  String get weekly => 'Lingguhan';

  @override
  String get welcomeBackLetSStartA =>
      'Maligayang pagbabalik — simulan natin ang sunod-sunod na pakikinig.';

  @override
  String get welcomeToFlick => 'Maligayang pagdating sa Flick!';

  @override
  String get whatItShows => 'Ano ang ipinapakita';

  @override
  String get whatSNew => 'Ano\'ng bago';

  @override
  String get whenBitPerfectOutputIs =>
      'Kapag active ang bit-perfect output, tingnan ang capsule para makita ang sample rate at bit depth na ipinapadala sa DAC mo.';

  @override
  String get whenYouPlayOverBluetoothAndroid =>
      'Kapag tumutugtog sa Bluetooth, nakikipagkasundo ang Android sa iyong headphone o speaker para sa codec.';

  @override
  String get whereShouldTheLrcFileBe => 'Saan ise-save ang .lrc file?';

  @override
  String get whereTheFocalSongSitsVertically =>
      'Patayong puwesto ng nakatutok na kanta';

  @override
  String get whereYourMoneyGoes => 'Saan napupunta ang iyong ambag';

  @override
  String get whisperWorld => 'Mundo ng bulong';

  @override
  String get whisperedSecrets => 'Mga lihim na ibinulong';

  @override
  String get white => 'Puti';

  @override
  String get wholeAlbum => 'Buong album';

  @override
  String get whyDonate => 'Bakit mag-ambag';

  @override
  String wide(Object amount) {
    return '$amount% malapad';
  }

  @override
  String get widgets => 'Mga widget';

  @override
  String get width => 'Lapad';

  @override
  String get wildWeather => 'Maligalig na panahon';

  @override
  String get willBeRemoved => 'Aalisin';

  @override
  String get willKeep => 'Ititira';

  @override
  String get wiredOutput => 'Output na may kable';

  @override
  String word(Object arg1, Object arg2) {
    return 'Salita $arg1 · \"$arg2\"';
  }

  @override
  String word2(Object arg1, Object token) {
    return 'Salita $arg1 · \"$token\"';
  }

  @override
  String get wordSync => 'Word Sync';

  @override
  String get wordSyncModeKaraoke => 'Word Sync mode (karaoke)';

  @override
  String wordTimelineLine(Object arg1) {
    return 'Timeline ng mga salita · Linya $arg1';
  }

  @override
  String get wrapAroundAndQueueBehavior => 'Pag-ikot pabalik at kilos ng pila';

  @override
  String get wrapAroundQueue => 'Paikot na pila';

  @override
  String get writeADescription => 'Sumulat ng paglalarawan';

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
    return '$arg1 taon ang nakalipas';
  }

  @override
  String get year => 'Taon';

  @override
  String get releaseYear => 'Taon ng paglabas';

  @override
  String get yearly => 'Taunan';

  @override
  String get yesterday => 'Kahapon';

  @override
  String get youAlreadyHaveTheLatestFlick =>
      'Nasa iyo na ang pinakabagong release ng Flick';

  @override
  String get youAlreadyHaveTheLatestPlay =>
      'Nasa iyo na ang pinakabagong release sa Play Store';

  @override
  String get youCanAlsoChangeTheCodec =>
      'Maaari mo ring baguhin ang codec sa Android Developer Options sa ilalim ng \"Bluetooth Audio Codec\".';

  @override
  String get youCustomizedWhichVersionsToKeep =>
      'Pinili mo kung aling mga bersiyon ang ititira. Ayos — ikaw ang may kontrol.';

  @override
  String get youHaveUnsavedChangesAreYou =>
      'Mayroon kang mga pagbabagong hindi pa na-save. Sigurado ka bang nais mong balewalain ang mga ito?';

  @override
  String get youHaveUnsavedLyricEditsLeave =>
      'Mayroon kang mga pagbabago sa lirika na hindi pa na-save. Lalabas sa Sync Studio nang hindi sine-save?';

  @override
  String get youReOffline => 'Wala kang koneksiyon';

  @override
  String get youReOfflineSomeOnlineFeatures =>
      'Wala kang koneksiyon. Maaaring hindi gumana ang ilang tampok online.';

  @override
  String get youVeHitTheThresholdKeep =>
      'Naabot mo ang kailangan — ituloy mo lang!';

  @override
  String get yourCollectionAtAGlance => 'Sulyap sa iyong koleksiyon';

  @override
  String get yourCustomCollections => 'Mga koleksiyong binuo mo';

  @override
  String get yourHeaviestRotationRightNow =>
      'Mga pinakamadalas mong ulitin ngayon';

  @override
  String get yourLatestLibraryScans =>
      'Mga pinakahuli mong pag-scan ng aklatan';

  @override
  String get yourLibrary => 'Iyong aklatan';

  @override
  String get yourLibraryAtAGlance => 'Sulyap sa iyong aklatan';

  @override
  String get yourLibraryIsTidyWeLl =>
      'Maayos ang iyong aklatan. Aabisuhan ka namin kung may bagong magkakapareho pagkatapos ng susunod na pag-scan.';

  @override
  String get yourListeningHistoryIsStillYours =>
      'Nasa iyo pa rin ang kasaysayan ng pakikinig mo. Subukang i-load itong muli.';

  @override
  String get yourListensWillRemainOnListenbrainz =>
      'Mananatili sa ListenBrainz ang iyong mga pakikinig, ngunit hindi na magpapadala ang Flick.';

  @override
  String get yourLogsAreUploadedToDpaste =>
      'Ina-upload ang iyong mga log sa dpaste.com bilang hindi nakalistang link na nag-e-expire sa loob ng 30 araw. Mababasa ito ng sinumang pagbabahagian mo ng link — maaaring may mga file path at detalye ng aparato ang mga log.';

  @override
  String get yourMonthlyRecapNeedsABit =>
      'Kailangan pa ng kaunting pakikinig ngayong buwan upang mabuo ang iyong buwanang buod.';

  @override
  String get yourMostReplayedTrack => 'Ang pinakamadalas mong uliting kanta';

  @override
  String get yourMusicIsBeingScrobbled => 'Isini-scrobble ang iyong musika';

  @override
  String get yourMusicIsBeingSubmitted => 'Ipinapadala ang iyong musika';

  @override
  String get yourMusicOnRepeat => 'Musika mo. Paulit-ulit.';

  @override
  String get yourNewAudioEngineIsReady =>
      'Handa na ang bago mong audio engine. Simulan muli ang Flick upang mailapat ito.';

  @override
  String get yourNextFavoriteIsWaiting =>
      'Naghihintay ang susunod mong paborito.';

  @override
  String get yourNextFavoriteNisWaiting =>
      'Naghihintay ang susunod\nmong paborito.';

  @override
  String get yourPlaylists => 'Iyong mga talaan ng kanta';

  @override
  String get yourScrobblingHistoryWillRemainOn =>
      'Mananatili sa Last.fm ang iyong kasaysayan ng scrobbling, ngunit hindi na magpapadala ang Flick.';

  @override
  String get yourSessionHistory => 'Kasaysayan ng iyong mga sesyon';

  @override
  String get yourWeeklyRecapAppearsOnceYou =>
      'Lilitaw ang iyong lingguhang buod kapag nagsimula kang makinig ngayong linggo.';

  @override
  String get eqPresetUnsupportedSettings =>
      'May mga value, uri ng filter, o bilang ng band sa preset na ito na hindi suportado.';

  @override
  String eqPresetInvalidFilter(String line) {
    return 'Hindi valid ang linya ng filter: $line';
  }

  @override
  String eqPresetUnsupportedFilter(String type) {
    return 'Hindi suportadong uri ng filter: $type';
  }

  @override
  String eqPresetDuplicateFilter(String number) {
    return 'Naulit ang numero ng filter: $number';
  }

  @override
  String eqPresetMissingGain(String number) {
    return 'Walang gain value ang filter $number.';
  }

  @override
  String eqPresetValueAdjusted(String field, String value, String adjusted) {
    return '$field: inayos ang $value sa $adjusted';
  }

  @override
  String get yourYearlyRecapFillsInAs =>
      'Unti-unting nabubuo ang iyong taunang buod habang patuloy kang nakikinig sa buong taon.';

  @override
  String get audioAnalysis => 'Audio Analysis';

  @override
  String get audioAnalysisSubtitle =>
      'Read-only na mga measurement mula sa source file.';

  @override
  String get analyzeTrack => 'I-analyze ang track';

  @override
  String get analyzeTrackDescription =>
      'Sukatin ang levels, loudness, at spectrum mula sa source file. Hindi binabago ang playback at tags.';

  @override
  String get audioAnalysisAnalyzing => 'Nag-a-analyze…';

  @override
  String get audioAnalysisCancel => 'Kanselahin';

  @override
  String get audioAnalysisCancelled => 'Kinansela ang analysis.';

  @override
  String get audioAnalysisBusy =>
      'May isa pang track na ini-analyze. Subukan ulit mamaya.';

  @override
  String get audioAnalysisRetry => 'I-analyze ulit';

  @override
  String get audioAnalysisFailed =>
      'Nabigo ang analysis. Baka hindi mabasa ang file.';

  @override
  String get audioAnalysisUnsupportedFormat =>
      'Hindi pa supported ng source analysis ang format na ito.';

  @override
  String get audioAnalysisUnsupportedMultichannel =>
      'Mono at stereo files lang ang sinusuportahan ng source analysis.';

  @override
  String get audioAnalysisUnavailable =>
      'Hindi available ang analysis para sa track na ito.';

  @override
  String get audioAnalysisNoAudioStream =>
      'Walang makitang decodable audio stream.';

  @override
  String get audioAnalysisUnreadable => 'Hindi mabuksan ang file.';

  @override
  String get audioAnalysisNoSamples => 'Walang audio samples ang file.';

  @override
  String get audioAnalysisLocalOnly =>
      'Para sa local files lang ang source analysis.';

  @override
  String get audioAnalysisCueUnsupported =>
      'Hindi pa supported ang CUE tracks. I-analyze ang source file sa halip.';

  @override
  String get audioAnalysisDocumentProviderUnsupported =>
      'Hindi maaaring i-analyze ang mga file na binuksan sa document provider.';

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
  String get audioAnalysisDuration => 'Na-decode na duration';

  @override
  String get audioAnalysisFileSize => 'Laki ng file';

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
    return 'Para sa $target LUFS target; informational lang, hindi inilalapat.';
  }

  @override
  String get audioAnalysisClipping => 'Sample clipping check';

  @override
  String get audioAnalysisClippingNone => 'Wala';

  @override
  String audioAnalysisClippingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count samples na nasa o lampas sa full scale',
      one: '1 sample na nasa o lampas sa full scale',
    );
    return '$_temp0';
  }

  @override
  String get audioAnalysisLeadingSilence => 'Leading silence';

  @override
  String get audioAnalysisTrailingSilence => 'Trailing silence';

  @override
  String get audioAnalysisAllSilent =>
      'Nasa ilalim ng silence threshold (−60 dBFS) ang buong track.';

  @override
  String get audioAnalysisReplayGainTag => 'Gain ng tag';

  @override
  String get audioAnalysisReplayGainPeak => 'Peak ng tag';

  @override
  String get audioAnalysisNoTag => 'Walang ReplayGain tag';

  @override
  String get audioAnalysisNotApplied =>
      'Hindi ginagamit ang tag sa mga measurement na ito.';

  @override
  String get audioAnalysisSpectrogramUnavailable =>
      'Kulang ang audio para sa spectrogram.';

  @override
  String get audioAnalysisSpectrogramCaption =>
      '0 dBFS hanggang −120 dBFS · buong track';

  @override
  String get audioAnalysisSourceNote =>
      'Sinukat mula sa hiwalay na decode ng source file. May decoder padding ang ilang format, na puwedeng makaapekto sa duration at silence measurements. Hindi nagbabago ang playback, DSP, at tags.';

  @override
  String get integrationsPrivacyNoteTitle =>
      'Ano ang natatanggap ng mga serbisyong ito';

  @override
  String get integrationsPrivacyNoteSubtitle =>
      'Tanging ang iyong pinagana. I-tap para sa detalye.';

  @override
  String get integrationsPrivacySheetTitle =>
      'Ano ang lumalabas sa device na ito';

  @override
  String get integrationsPrivacyIntro =>
      'Walang account o cloud ang Flick. Sa mga serbisyong ikinonekta mo lang pumupunta ang data.';

  @override
  String get integrationsLastFmHeading => 'Last.fm';

  @override
  String get integrationsLastFmBody =>
      'Kapag nag-scrobble ka, ipinapadala ng Flick sa Last.fm ang pamagat ng kanta, artist, album, at oras ng pag-play. Naka-encrypt sa phone na ito ang sign-in key mo.';

  @override
  String get integrationsListenBrainzHeading => 'ListenBrainz';

  @override
  String get integrationsListenBrainzBody =>
      'Kapag nakinig ka, ipinapadala ng Flick ang parehong detalye ng pakikinig sa ListenBrainz. Naka-encrypt sa phone na ito ang token mo.';

  @override
  String get integrationsAppleMusicHeading => 'Apple Music catalog';

  @override
  String get integrationsAppleMusicBody =>
      'Ipinapadala sa Apple ang mga pangalan ng album, artist, at kanta kapag naghahanap ang Flick ng artwork o metadata. Walang Apple account o password na ginagamit.';

  @override
  String get integrationsDisconnectHeading => 'Pagkatapos mag-disconnect';

  @override
  String get integrationsDisconnectBody =>
      'Hihinto ang Flick sa pagpapadala ng bagong data. Mananatili sa serbisyo ang mga dating scrobble hanggang tanggalin mo ang mga ito doon.';

  @override
  String get networkPrivacyNoteTitle => 'Paano gumagana ang koneksyon';

  @override
  String get networkPrivacyNoteSubtitle =>
      'Direktang koneksyon, naka-encrypt na sign-in. I-tap para sa detalye.';

  @override
  String get networkPrivacySheetTitle => 'Ang server mo, ang data mo';

  @override
  String get networkPrivacyIntro =>
      'Direktang kumokonekta ang Flick sa server na idinagdag mo. Walang dumadaan sa server ng Flick.';

  @override
  String get networkCredentialsHeading => 'Sign-in';

  @override
  String get networkCredentialsBody =>
      'Naka-encrypt sa phone na ito ang mga username, password, at access token — hindi plain text.';

  @override
  String get networkLibraryHeading => 'Library';

  @override
  String get networkLibraryBody =>
      'Kinokopya ng sync ang detalye ng kanta at artwork sa phone na ito. Nasa server mo ang audio at doon ito nag-stream.';

  @override
  String get networkHttpHeading => 'Plain HTTP';

  @override
  String get networkHttpBody =>
      'Sa HTTP, mababasa ng iba sa network ang sign-in at listening data mo. Gumamit ng HTTPS kapag sinusuportahan ito ng server. Payagan lang ang HTTP sa network na pinagkakatiwalaan mo.';

  @override
  String get networkRemovalHeading => 'Pag-alis ng server';

  @override
  String get networkRemovalBody =>
      'Tinatanggal nito sa phone ang naka-save na sign-in at mga na-sync na kanta. Walang binabago sa server.';

  @override
  String get networkBackupHeading => 'Backup at transfer';

  @override
  String get networkBackupBody =>
      'Nilalaktawan ng Android backup at phone-to-phone transfer ang mga naka-save na sign-in at ang database ng Flick. Idagdag muli ang server sa bagong phone. Nasa server pa rin ang musika mo.';

  @override
  String get castPrivacyNoteTitle => 'Ano ang nakikita ng receiver';

  @override
  String get castPrivacyNoteSubtitle =>
      'Pansamantalang link ng kanta, hindi ang password mo. I-tap para sa detalye.';

  @override
  String get castPrivacySheetTitle => 'Paano hinahawakan ng casting ang access';

  @override
  String get castPrivacyIntro =>
      'Ipinapadala ng casting ang playback mula sa phone na ito papunta sa piniling device.';

  @override
  String get castLinkHeading => 'Mga server na may sign-in';

  @override
  String get castLinkBody =>
      'Nakakatanggap ang receiver ng pansamantalang link mula sa phone na ito para sa kasalukuyang kanta. Hindi nito nakukuha ang password o token ng server.';

  @override
  String get castOpenHeading => 'Bukas na source';

  @override
  String get castOpenBody =>
      'Direktang naglo-load ang mga UPnP track mula sa source na iyon. Hindi ginagamit ang sign-in mo sa server.';

  @override
  String get castDownloadHeading => 'Bago mag-play';

  @override
  String get castDownloadBody =>
      'Maaaring ma-download nang buo ang mga track mula sa server na may sign-in bago magsimula ang casting, dahil hindi magagamit ng receiver ang sign-in sa server.';

  @override
  String get castStopHeading => 'Pag-stop';

  @override
  String get castStopBody =>
      'Isinasara ang lumang link kapag nagpalit ng track, nag-stop ng cast, o nag-disconnect.';

  @override
  String get discordRichPresence => 'Discord Rich Presence';

  @override
  String get discordRichPresenceSubtitle =>
      'Ipakita sa Discord profile mo ang pinapakinggan mo. I-tap para sa karagdagang impormasyon at mga hakbang sa setup.';

  @override
  String get discordPresenceSheetIntro =>
      'Ipakita sa Discord profile mo ang kasalukuyang kanta, artist, album, album art, at elapsed time.';

  @override
  String get discordPresenceSetupHeading => 'Setup';

  @override
  String get discordPresenceSetupBody =>
      '1. I-install at mag-sign in sa Discord Android app sa device na ito.\n2. Magpatugtog ng kanta sa Flick.\n3. I-on ang Discord Rich Presence.\n4. Buksan ang Discord profile mo para tingnan. Nabubura ito kapag nag-pause o nag-stop.\n\nKung wala pa rin itong lumalabas, maaaring hindi kasama sa build na ito ang Discord Social SDK. Kailangan ng custom build ng discord_partner_sdk.aar (Social SDK 1.10.18247 o mas bago; pinakabago 1.11.24259, Nob. 2026) at Discord Application ID.';

  @override
  String get discordPresenceHowItWorksHeading => 'Paano ito gumagana';

  @override
  String get discordPresenceHowItWorksBody =>
      'I-install at mag-sign in sa Discord Android app sa device na ito. Magpatugtog ng kanta, pagkatapos i-on ito. Makikita sa Discord profile mo ang kanta, artist, album, album art, at elapsed time. Nabubura ito kapag nag-pause o nag-stop.';

  @override
  String get discordPresencePrivacyHeading => 'Privacy';

  @override
  String get discordPresenceDocsHeading =>
      'Opisyal na dokumentasyon ng Discord';

  @override
  String get discordPresenceDocsMobileLabel => 'Discord Social SDK sa Mobile';

  @override
  String get discordPresenceDocsPresenceLabel =>
      'Rich Presence nang walang authentication';

  @override
  String get discordPresenceDocsReleasesLabel => 'Social SDK release notes';

  @override
  String get integrationsDiscordHeading => 'Discord';

  @override
  String get integrationsDiscordBody =>
      'Habang tumutugtog, ipinapadala ng Flick sa Discord ang kasalukuyang kanta, artist, album, at album art, kasama ang live na timer. Kung ang album art ay nasa device mo lang, hinahanap ng Flick ang album sa public na Apple iTunes Search API. Walang ipinapadala hanggang i-on mo ito.';

  @override
  String get showOutlineBorders => 'Ipakita ang mga outline border';

  @override
  String get showOutlineBordersDescription =>
      'Gumuhit ng border sa mga card, bar, at control';

  @override
  String get outlineBordersDisabledGlobally =>
      'I-on muna ang Ipakita ang mga outline border sa Interface settings.';

  @override
  String get networkIntegrations => 'Mga Integrasyon sa Network';

  @override
  String get networkIntegrationsBody =>
      'Ang mga opsyonal na integrasyon ay direktang nagpapadala ng datos sa mga serbisyong iyong i-enable: Last.fm, ListenBrainz, ang iyong mga server na Subsonic/Jellyfin/Emby/WebDAV/UPnP/DLNA/SMB, lyrics mula sa LRCLib, Discord Rich Presence, at mga casting receiver. Natatanggap ng mga serbisyong ito ang datos na kailangan para sa feature, kasama ang karaniwang teknikal na datos tulad ng iyong IP address at oras ng request. Hindi nagpapatakbo ang Flick ng server na tumatanggap ng iyong library o kasaysayan ng pakikinig.';

  @override
  String get otherDevicePermissions => 'Iba Pang Pahintulot sa Aparato';

  @override
  String get otherDevicePermissionsBody =>
      'Pinapanatili ng mga notification at foreground service na tumutugtog ang playback at nagpapakita ng mga kontrol. Ang Bluetooth access ay nag-uulat ng mga konektadong aparato at codec. Ang overlay permission ay nagpapagana ng floating mini-player. Ang microphone permission ay ginagamit lamang para sa visualizer at opsyonal na App Router playback capture, hindi para mag-record mula sa microphone. Ang media projection ay ginagamit lamang para sa opsyonal na App Router capture. Maaari mong tanggihan ang mga opsyonal na pahintulot, ngunit may mga feature na hindi magagamit.';

  @override
  String get privacyContact => 'Makipag-ugnayan';

  @override
  String get privacyContactBody =>
      'May mga tanong o alalahanin? Magbukas ng issue para sa mga problema at konkretong pagpapabuti, o discussion para sa mas malawak na paksa, sa github.com/moss-apps/Flick. Maaari ka ring mag-email sa moss_apps@proton.me. Para sa mga security vulnerability, gamitin ang pribadong proseso ng pag-uulat sa SECURITY.md.';

  @override
  String get hearingSafetyTitle => 'Binaba ang volume para sa iyong kaligtasan';

  @override
  String hearingSafetyBodyPercent(int percent) {
    return 'Para maprotektahan ang iyong pandinig, itinakda ng Flick ang volume sa $percent% para sa device na ito. Maaari mo itong taasan anumang oras.';
  }

  @override
  String hearingSafetyBodyPercentDb(int percent, String db) {
    return 'Para maprotektahan ang iyong pandinig, itinakda ng Flick ang volume sa $percent% ($db dB) para sa device na ito. Maaari mo itong taasan anumang oras.';
  }

  @override
  String get hearingSafetyGotIt => 'Nakuha ko';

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
  String get audioAnalysisOpenInspector => 'Buksan ang full-screen spectrogram';

  @override
  String get spectrogramInspectorTitle => 'Spectrogram inspector';

  @override
  String get spectrogramInspectorSubtitle =>
      'Na-decode na source file · i-drag para tingnan';

  @override
  String get spectrogramInspectorTime => 'Oras';

  @override
  String get spectrogramInspectorFrequency => 'Frequency';

  @override
  String get spectrogramInspectorLevel => 'Level';

  @override
  String get spectrogramInspectorCursorHint =>
      'I-drag sa graph para mabasa ang oras, frequency, at level.';

  @override
  String get spectrogramInspectorWhatShowsTitle => 'Ano ang ipinapakita nito';

  @override
  String get spectrogramInspectorWhatShowsBody =>
      'Energy ng frequency na sinukat mula sa hiwalay na decode ng source file. Mas maliwanag na bahagi = mas malakas sa frequency at moment na iyon.';

  @override
  String get spectrogramInspectorLimitsTitle =>
      'Ano ang hindi nito mapapatunayan';

  @override
  String get spectrogramInspectorLimitsBody =>
      'Ang roll-off o cutoff ay maaaring clue, hindi proof. Ang lossy encoding, resampling, low-pass mastering, at orihinal na recording ay maaaring maglimit sa high frequencies. Hindi alam ang history ng source, kaya hindi nito pinapatunayan ang lossless quality o kung na-upsample ang file.';

  @override
  String get spectrogramInspectorMethodTitle => 'Paano ito sinusukat';

  @override
  String get spectrogramInspectorMethodBody =>
      'Hann-windowed na 2048-sample FFT na may 50% overlap, pinagsama sa 192 logarithmic bands mula 20 Hz hanggang Nyquist at hanggang 1024 time columns. Ang bawat cell ay nagtatago ng pinakamalakas na level sa range nito, naka-map mula 0 hanggang −120 dBFS. Hiwalay na sinusukat ang left at right channels.';

  @override
  String get artworkDoubleTapToggleCd => 'Ipakita o itago ang CD player';

  @override
  String get artworkDoubleTapToggleCdDescription =>
      'I-double tap kahit saan sa album art.';

  @override
  String get artworkDoubleTapNavigate => 'Nakaraang / susunod na track';

  @override
  String get artworkDoubleTapNavigateDescription =>
      'I-double tap ang kaliwa o kanang ikatlong bahagi para magpalit ng kanta, o ang gitna para ipakita o itago ang CD player.';

  @override
  String get artworkDoubleTapSeek5 => 'I-seek ng 5 segundo';

  @override
  String get artworkDoubleTapSeek5Description =>
      'I-double tap ang kaliwa o kanang ikatlong bahagi, o ang gilid sa tabi ng album art, para umurong o sumulong ng 5 segundo. I-double tap ang gitna para ipakita o itago ang CD player.';

  @override
  String get artworkDoubleTapSeek10 => 'I-seek ng 10 segundo';

  @override
  String get artworkDoubleTapSeek10Description =>
      'I-double tap ang kaliwa o kanang ikatlong bahagi, o ang gilid sa tabi ng album art, para umurong o sumulong ng 10 segundo. I-double tap ang gitna para ipakita o itago ang CD player.';

  @override
  String get progressiveSweep => 'Progressive sweep';

  @override
  String get progressiveSweepDescription =>
      'Isang malambot na highlight ang dumadaan sa bawat salita habang kinakanta ito.';

  @override
  String get smoothWordByWord => 'Smooth word-by-word';

  @override
  String get smoothWordByWordDescription =>
      'Bawat salita ay malambot na lumiliwanag habang kinakanta ito.';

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
      'Japanese. Draft copy para sa review ng native speaker.';

  @override
  String get networkSyncQueued => 'Nakapila';

  @override
  String get networkSyncRunning => 'Sini-sync';

  @override
  String get networkSyncSuccess => 'Na-sync';

  @override
  String get networkSyncPartial => 'Bahagyang na-sync';

  @override
  String get networkSyncCancelled => 'Kinansela';

  @override
  String get networkSyncFailed => 'Nabigo ang sync';

  @override
  String get networkSyncDetails => 'Mga detalye ng sync';

  @override
  String get networkSyncSyncAll => 'I-sync lahat ng server';

  @override
  String get networkSyncFailureAuth =>
      'Hindi makapag-sign in. Suriin ang iyong mga kredensyal.';

  @override
  String get networkSyncFailurePermissionDenied =>
      'Tinanggihan ng server ang access.';

  @override
  String get networkSyncFailureUnreachable => 'Hindi maabot ang server.';

  @override
  String get networkSyncFailureTimeout =>
      'Masyadong matagal tumugon ang server.';

  @override
  String get networkSyncFailureRateLimited =>
      'Abala ang server. Subukang muli mamaya.';

  @override
  String get networkSyncFailureServerError => 'Nag-ulat ng error ang server.';

  @override
  String get networkSyncFailureInvalidResponse =>
      'Nagbalik ang server ng hindi inaasahang tugon.';

  @override
  String get networkSyncFailureIncomplete =>
      'Hindi kumpleto ang pag-scan. Napanatili ang mga dating kanta.';

  @override
  String get networkSyncFailureStorage => 'Hindi ma-save ang na-sync na data.';

  @override
  String get networkSyncFailureConfigurationChanged =>
      'Nagbago ang setting ng server habang nagsi-sync. Patakbuhin muli.';

  @override
  String get networkSyncFailureInterrupted =>
      'Naantala ang sync. Maaari mong ipagpatuloy.';

  @override
  String get networkSyncFailureEmptyLibrary =>
      'Walang ibinalik na kanta ang server. Mag-sync muli para kumpirmahin.';

  @override
  String get networkSyncFailureUnknown => 'Nabigo ang sync.';

  @override
  String get networkSyncStageConnecting => 'Kumokonekta';

  @override
  String get networkSyncStageAuthenticating => 'Nag-sign in';

  @override
  String get networkSyncStageDiscovering => 'Nagtutuklas';

  @override
  String get networkSyncStageFetchingTracks => 'Kinukuha ang mga track';

  @override
  String get networkSyncStageFetchingPlaylists => 'Kinukuha ang mga playlist';

  @override
  String get networkSyncStageReconciling => 'Ina-update ang library';

  @override
  String get networkSyncStageFinalizing => 'Tinatapos';

  @override
  String networkSyncProgressCount(int done, int total) {
    return '$done / $total';
  }

  @override
  String networkSyncSongsCount(int count) {
    return '$count kanta';
  }

  @override
  String networkSyncItemsProcessed(int count) {
    return '$count naproseso';
  }

  @override
  String get networkSyncModeAutomatic => 'Awtomatikong sync';

  @override
  String get networkSyncModeFull => 'Buong sync';

  @override
  String get networkSyncModeIncremental => 'Incremental na sync';

  @override
  String get networkSyncModePlaylistsOnly => 'Mga playlist lamang';

  @override
  String get networkSyncLastAttempt => 'Huling pagtatangka';

  @override
  String get networkSyncServerLabel => 'Server';

  @override
  String get networkSyncMode => 'Paraan';

  @override
  String get networkSyncStage => 'Yugto';

  @override
  String get networkServerOnline => 'Online';

  @override
  String get networkServerUnreachable => 'Hindi maabot';

  @override
  String get networkServerNeedsAttention => 'Kailangan ng pansin';

  @override
  String get networkConnectionDiagnostics => 'Diagnostiko ng koneksyon';

  @override
  String get networkDiagnosticsEndpoint => 'Address ng server';

  @override
  String get networkDiagnosticsConnecting => 'Naabot ang server';

  @override
  String get networkDiagnosticsAuthenticating => 'Pag-sign in';

  @override
  String get networkDiagnosticsLibraryAccess => 'Access sa library';

  @override
  String get networkDiagnosticsLastChecked => 'Huling pagsusuri';

  @override
  String get networkDiagnosticsNote =>
      'Direktang tumatakbo ang mga pagsusuri mula sa teleponong ito. Nananatili sa secure storage ang sign-in at hindi ipinapakita rito.';

  @override
  String get networkCachedAudio => 'Naka-cache na audio';

  @override
  String get networkPermanentDownloads => 'Permanenteng download';

  @override
  String get networkNoOfflineDownloads =>
      'Hindi na-download para sa offline na paggamit';

  @override
  String get networkSyncSettings => 'Mga setting ng sync';

  @override
  String get networkCheckConnections => 'Suriin ang mga koneksyon';

  @override
  String get networkChooseServerType => 'Pumili ng uri ng server';

  @override
  String get networkChooseServerTypeSubtitle =>
      'Piliin kung paano a-access ang iyong music server. Susunod ang pagsubok ng koneksyon at pag-set up ng sync.';

  @override
  String get networkScanLocalNetwork => 'Mag-scan sa lokal na network';

  @override
  String get networkNoServersFound => 'Walang nahanap na server';

  @override
  String get networkNoServersFoundSubtitle =>
      'Subukan muli, o i-set up nang manu-mano ang server.';

  @override
  String get networkScanHint =>
      'Siguraduhing pareho ang telepono at server sa Wi-Fi network.';

  @override
  String get networkManualSetup => 'Manu-manong i-set up';

  @override
  String get networkSaveAndSync => 'I-save at i-sync';

  @override
  String get networkServerRemovalFailed =>
      'Hindi matanggal ang server. Subukan muli.';

  @override
  String get networkDiscoveryTapToContinue =>
      'I-tap ang nahanap na server para i-set up.';

  @override
  String get networkSmbHost => 'Host';

  @override
  String get networkSmbPort => 'Port';

  @override
  String get networkSmbShare => 'Share';

  @override
  String get networkSmbFolder => 'Folder (opsyonal)';

  @override
  String get networkSmbHostHint => '192.168.1.20 o nas.local';

  @override
  String get networkSmbShareHint => 'musika';

  @override
  String get networkSmbFolderHint => 'Musika/Mga Album';

  @override
  String get networkCheckConnectionsSubtitle =>
      'Muling subukan ang koneksyon, pag-sign in, at access sa library.';

  @override
  String get networkBrowseLibrary => 'I-browse ang library';

  @override
  String get networkBrowseEmpty => 'Wala pang na-sync na kanta';

  @override
  String get networkSongsLabel => 'Mga Kanta';

  @override
  String get networkSmbBrowse => 'I-browse ang mga share at folder';

  @override
  String get networkSmbBrowseSubtitle =>
      'Pumili ng share at folder na ise-sync';

  @override
  String get networkSmbChooserTitle => 'Pumili ng folder';

  @override
  String get networkSmbChooseShare => 'Pumili ng share';

  @override
  String get networkSmbUseFolder => 'Gamitin ang folder na ito';

  @override
  String get networkSmbNoFolders => 'Walang subfolder dito';

  @override
  String get networkSmbParentFolder => 'Umakyat ng isang antas';

  @override
  String get networkSmbBrowseFailed => 'Hindi ma-load ang folder na ito.';

  @override
  String get networkSmbNoShares => 'Walang nahanap na share';

  @override
  String get unknownGenre => 'Hindi kilalang genre';

  @override
  String get librarySource => 'Pinagmulan';

  @override
  String get librarySourceAllMusic => 'Lahat ng musika';

  @override
  String get librarySourceOnDevice => 'Sa device na ito';

  @override
  String get librarySourceServers => 'Mga server';

  @override
  String get librarySourceBrowseServer => 'I-browse ang server';

  @override
  String get librarySourceManageSources => 'Pamahalaan ang mga network source';

  @override
  String get genreBrowserTitle => 'Mga genre';

  @override
  String get networkBrowseSyncedLibrary => 'Na-sync na library';

  @override
  String get networkBrowseOnServer => 'Sa server';

  @override
  String get networkBrowseChooseSync => 'Piliin ang ise-sync';

  @override
  String get networkBrowseScopeTitle => 'Piliin ang ise-sync';

  @override
  String get networkBrowseScopeEntire => 'Buong server';

  @override
  String get networkBrowseScopeSelected => 'Mga piling library at folder';

  @override
  String get networkBrowseScopeHint =>
      'Itatago ang mga hindi piniling musika pagkatapos ng susunod na matagumpay na sync. Mananatili ang iyong mga pag-edit at playlist.';

  @override
  String get networkBrowseSaveScope => 'I-save at i-sync';

  @override
  String get networkBrowseLoadMore => 'Mag-load pa';

  @override
  String get networkBrowseUnsupported =>
      'Hindi sinusuportahan ng server na ito ang remote browsing.';

  @override
  String get networkBrowseOpenFailed =>
      'Hindi ma-load ang folder na ito mula sa server.';

  @override
  String get networkBrowseSyncNow => 'I-sync ngayon';

  @override
  String networkBrowseSelectedRoots(Object count) {
    return '$count ang napili';
  }

  @override
  String get networkStorage => 'Storage ng network';

  @override
  String get offlineDownloadsSection => 'Mga offline download';

  @override
  String get downloadedMusic => 'Mga na-download na musika';

  @override
  String get downloadLocation => 'Lokasyon ng download';

  @override
  String get availableSpace => 'Libreng espasyo';

  @override
  String get manageDownloads => 'Pamahalaan ang mga download';

  @override
  String get streamingCache => 'Cache ng streaming';

  @override
  String get cacheUsage => 'Gamit ng cache';

  @override
  String get cacheLimit => 'Limit ng cache';

  @override
  String get clearCache => 'Burahin ang cache';

  @override
  String get clearCacheConfirmTitle => 'Burahin ang streaming cache?';

  @override
  String get clearCacheConfirmBody =>
      'Aalisin ang pansamantalang naka-cache na audio. Mananatili ang permanenteng offline download.';

  @override
  String get clearedCache => 'Nabura na ang streaming cache';

  @override
  String get networkPreferences => 'Mga kagustuhan sa network';

  @override
  String get downloadWifiOnly => 'Mag-download lamang sa Wi-Fi';

  @override
  String get downloadWifiOnlySubtitle =>
      'Maghintay ng Wi-Fi o Ethernet bago mag-download ng offline na musika.';

  @override
  String get prefetchWifiOnly => 'Mag-prefetch lamang sa Wi-Fi';

  @override
  String get prefetchWifiOnlySubtitle =>
      'Maghintay ng Wi-Fi o Ethernet bago ihanda ang susunod na mga track.';

  @override
  String get storageByServer => 'Storage bawat server';

  @override
  String get downloadForOffline => 'I-download para sa offline';

  @override
  String get removeDownload => 'Alisin ang download';

  @override
  String get removeDownloadConfirmTitle => 'Alisin ang naka-save na kopya?';

  @override
  String get removeDownloadConfirmBody =>
      'Buburahin sa device na ito ang naka-save na orihinal.';

  @override
  String get downloadQueued => 'Nakapila para sa offline download';

  @override
  String get downloadRemoved => 'Naalis ang offline download';

  @override
  String get downloadQueue => 'Pila ng download';

  @override
  String get waitingForWifi => 'Naghihintay ng Wi-Fi';

  @override
  String get waitingForStorage => 'Naghihintay ng storage';

  @override
  String get waitingForSdCard => 'Naghihintay ng SD card';

  @override
  String get failedDownloads => 'Mga bigong download';

  @override
  String get clearQueue => 'Burahin ang pila';

  @override
  String get offlineAvailable => 'Magagamit offline';

  @override
  String get offlineUpdateAvailable => 'May update';

  @override
  String get offlineServerCopyMissing => 'Wala na ang kopya sa server';

  @override
  String get offlineStorageUnavailable => 'Hindi available ang SD card';

  @override
  String get downloadAlbumForOffline => 'I-download ang album para sa offline';

  @override
  String get downloadPlaylistForOffline =>
      'I-download ang playlist para sa offline';

  @override
  String get removeAlbumDownloads => 'Alisin ang mga download ng album';

  @override
  String get removePlaylistDownloads => 'Alisin ang mga download ng playlist';

  @override
  String get downloadInProgress => 'Nagda-download ng offline na kopya';

  @override
  String get librarySourceDownloaded => 'Na-download';

  @override
  String get internalStorage => 'Internal na storage';

  @override
  String get sdCardStorage => 'SD card';

  @override
  String get upnpResourceUnavailable => 'Hindi available ang resource ng UPnP';

  @override
  String get saveLocalCopy => 'I-save ang lokal na kopya';

  @override
  String get reloadFromServer => 'I-reload mula sa server';

  @override
  String get reloadedPlaylistFromServer =>
      'Na-reload ang playlist mula sa server.';

  @override
  String get couldNotReloadPlaylist => 'Hindi ma-reload ang playlist.';

  @override
  String get playlistSavedLocally =>
      'Naka-save ang lokal na kopya sa iyong mga playlist.';

  @override
  String get playlistChangedReorder =>
      'Nagbago ang playlist sa server. Hindi na-save ang bagong ayos.';

  @override
  String get playlistChangedRemove =>
      'Nagbago ang playlist sa server. Hindi natanggal ang kanta.';

  @override
  String get couldNotReorderPlaylist => 'Hindi maayos ang playlist.';

  @override
  String get couldNotRemoveSong => 'Hindi matanggal ang kanta.';

  @override
  String get couldNotDeletePlaylist => 'Hindi matanggal ang playlist.';

  @override
  String get downloadCompleteTitle => 'Kumpleto ang download';

  @override
  String downloadCompleteBody(String title) {
    return 'Available offline na ang $title';
  }

  @override
  String get downloadsCompleteTitle => 'Kumpleto ang mga download';

  @override
  String downloadsCompleteBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kanta ang available offline',
      one: '$count kanta ang available offline',
    );
    return '$_temp0';
  }

  @override
  String get downloadsFinishedTitle => 'Tapos na ang mga download';

  @override
  String downloadsFinishedBody(int completed, int failed) {
    return '$completed na-download, $failed ang nabigo';
  }

  @override
  String get restoreFolderAccess => 'Ibalik ang access sa folder';

  @override
  String scanMetadataProgress(int processed, int total) {
    return '$processed ng $total metadata file';
  }

  @override
  String scanCueTracksFound(int count) {
    return '$count CUE track';
  }

  @override
  String get networkAutoSync => 'Awtomatikong pag-sync';

  @override
  String get networkAutoSyncSubtitle =>
      'I-refresh ang library ng server na ito sa background ayon sa iskedyul.';

  @override
  String get networkAutoSyncRequiresSync =>
      'Magpatakbo muna ng library sync bago paganahin ang awtomatikong pag-sync.';

  @override
  String get networkAutoSyncFrequency => 'Dalas';

  @override
  String networkAutoSyncEveryHours(int hours) {
    return 'Bawat $hours oras';
  }

  @override
  String get networkAutoSyncWifiOnly => 'Wi-Fi o Ethernet lamang';

  @override
  String get networkAutoSyncWifiOnlySubtitle =>
      'Laktawan ang mobile data, VPN at hindi kilalang koneksyon.';

  @override
  String get networkAutoSyncChargingOnly => 'Habang nagcha-charge lamang';

  @override
  String get networkAutoSyncChargingOnlySubtitle =>
      'Maghintay hanggang magcha-charge ang telepono.';

  @override
  String get networkAutoSyncLastSuccess => 'Huling matagumpay na library sync';

  @override
  String get networkAutoSyncNextEligible =>
      'Susunod na karapat-dapat na pag-sync';

  @override
  String get networkAutoSyncWaiting => 'Naghihintay';

  @override
  String get networkAutoSyncWaitingOffline => 'Naghihintay ng koneksyon';

  @override
  String get networkAutoSyncWaitingWifi => 'Naghihintay ng Wi-Fi o Ethernet';

  @override
  String get networkAutoSyncWaitingCharging => 'Naghihintay ng pagcha-charge';

  @override
  String get networkAutoSyncWaitingSuspended =>
      'Naka-pause ang awtomatikong pag-sync';

  @override
  String get networkAutoSyncWaitingPendingScope =>
      'Naghihintay hanggang suriin mo ang napiling saklaw ng pag-sync';

  @override
  String get networkAutoSyncWaitingNotDue => 'Naghihintay ng susunod na agwat';

  @override
  String get networkAutoSyncPausedAuth =>
      'Naka-pause dahil nabigo ang pag-sign in. I-update ang credentials, pagkatapos ay i-resume.';

  @override
  String get networkAutoSyncPausedEmpty =>
      'Naka-pause dahil nagbalik ng walang laman na library ang server. Suriin ang server, pagkatapos ay i-resume.';

  @override
  String get networkAutoSyncResume => 'I-resume ang awtomatikong pag-sync';

  @override
  String get networkAutoSyncAndroidNote =>
      'Maaaring i-delay ng Android ang background sync kapag nasa Doze mode ang telepono, mababa ang battery o force-stopped ang Flick. Tahimik ang mga matagumpay na naka-iskedyul na pag-sync.';

  @override
  String get networkAutoSyncSaveFailed =>
      'Hindi ma-save ang mga setting ng awtomatikong pag-sync.';

  @override
  String get networkSyncTriggerManual => 'Manwal';

  @override
  String get networkSyncTriggerScheduled => 'Naka-iskedyul';

  @override
  String get networkSyncTriggerRetry => 'Subukan muli';

  @override
  String get networkSyncTriggerSyncAll => 'I-sync lahat';

  @override
  String get networkSyncTriggerScopeChange => 'Pagbabago ng saklaw';

  @override
  String get networkSyncReconciliationAuthoritative => 'Buong imbentaryo';

  @override
  String get networkSyncReconciliationDelta => 'Mga binagong item';

  @override
  String get networkSyncReconciliationUnchanged => 'Walang pagbabago sa track';

  @override
  String get networkSyncHistory => 'Kasaysayan ng pag-sync';

  @override
  String get networkSyncHistorySubtitle =>
      'Mga kamakailang manual at naka-iskedyul na pagtakbo';

  @override
  String get networkSyncHistoryEmpty =>
      'Wala pang naitalang pagtakbo ng pag-sync';

  @override
  String get networkSyncHistoryViewAll => 'Tingnan lahat';

  @override
  String get networkSyncHistoryClear => 'Burahin ang kasaysayan';

  @override
  String get networkSyncHistoryClearConfirm =>
      'Alisin ang lahat ng kasaysayan ng pag-sync para sa server na ito? Mananatili ang kasalukuyang library at mga download.';

  @override
  String get networkSyncHistoryCleared => 'Nabura ang kasaysayan ng pag-sync';

  @override
  String get networkSyncHistoryCounters => 'Mga pagbabago';

  @override
  String networkSyncHistoryChanges(int added, int updated, int removed) {
    return 'Nagdagdag ng $added · Nag-update ng $updated · Nag-alis ng $removed';
  }

  @override
  String networkSyncHistoryRetries(int count) {
    return '$count pagsubok muli';
  }

  @override
  String get networkSyncHistoryDuration => 'Tagal';

  @override
  String networkSyncHistoryDurationValue(int seconds) {
    return '$seconds seg';
  }

  @override
  String get networkSyncHistoryCommitted => 'Na-update ang library';

  @override
  String get networkSyncHistoryNotCommitted => 'Hindi nagbago ang library';

  @override
  String networkSyncHistoryRunTitle(int generation) {
    return 'Pagtakbo ng pag-sync #$generation';
  }

  @override
  String get networkSyncHistoryRequestedMode => 'Hiniling na mode';

  @override
  String get networkSyncHistoryEffectiveMode => 'Inilapat na mode';

  @override
  String get networkSyncHistoryReconciliation => 'Pagkakasundo';

  @override
  String get networkSyncHistoryProtocol => 'Protokol';

  @override
  String get networkSyncHistoryTrigger => 'Nag-trigger';

  @override
  String get networkSyncHistoryFinishedAt => 'Tapos na';

  @override
  String get networkSyncActionUpdateCredentials => 'I-update ang credentials';

  @override
  String get networkSyncActionTestConnection => 'Subukan ang koneksyon';

  @override
  String get networkSyncActionCheckAccess => 'Suriin ang access sa server';

  @override
  String get networkSyncActionRunDiagnostics => 'Patakbuhin ang diagnostics';

  @override
  String get networkSyncActionManageStorage => 'Pamahalaan ang storage';

  @override
  String get networkSyncActionRetrySync => 'Subukan muli ang pag-sync';

  @override
  String get networkSyncActionReviewLibrary => 'Suriin ang library';

  @override
  String get networkSyncCredentialsUpdatedMessage =>
      'Na-update ang credentials. Subukan muli ang pag-sync ngayon, o i-resume ang awtomatikong pag-sync kung naka-pause ito.';

  @override
  String get networkStorageReserveNote =>
      'Nagtatabi ang Flick ng 512 MiB na libre sa download volume para hindi mabigo ang pag-play at mga system update.';

  @override
  String get networkStorageCacheNote =>
      'Ang pag-clear ng pansamantalang cache ay nagpapalabas ng espasyo at pinapanatili ang mga permanenteng offline download.';

  @override
  String networkStorageUnavailableFiles(int count) {
    return 'Hindi available ang $count na na-download na file dahil offline ang storage volume nila.';
  }

  @override
  String get networkStorageSourceMissingHint =>
      'Wala na sa server ang mga track na ito. Suriin ang mga ito para alisin ang lumang download.';

  @override
  String get networkStorageUpdateAvailableHint =>
      'May mga mas bagong kopya sa server. I-refresh ang mga download para i-update ang mga ito.';

  @override
  String get networkStorageRefreshDownloads =>
      'I-refresh ang mga available na update';

  @override
  String get networkStorageNoVolume =>
      'Hindi available ang download storage. Ikonekta ang SD card o pumili ng ibang lokasyon.';

  @override
  String get networkStorageWaitingJobs =>
      'May mga download na naghihintay ng storage o Wi-Fi.';

  @override
  String get networkStorageChangeLocationNote =>
      'Ang pagpapalit ng lokasyon ay para sa mga bagong download lamang; mananatili sa kinaroroonan ang mga existing download.';

  @override
  String get networkStorageFlaggedDownloads =>
      'Mga download na kailangan ng atensyon';

  @override
  String offlineDownloadedOfTotal(int downloaded, int total) {
    return '$downloaded sa $total ang na-download';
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
  String get buildFlavorCanary => 'nightly — build pang-test';

  @override
  String get canaryUpdateAvailable => 'May Nightly Update';

  @override
  String get canaryUpdateSubtitle =>
      'May bagong nightly build na available para sa testing.';

  @override
  String get downloadCanaryUpdate => 'I-download ang Nightly';

  @override
  String get getCanaryUpdate =>
      'Kunin ang pinakabagong nightly build mula sa GitHub.';

  @override
  String get flickChecksCanaryChannelFor =>
      'Chine-check ng Flick ang nightly release sa GitHub kapag online ka';

  @override
  String get canaryUpdateDownloading => 'Dina-download ang nightly update…';

  @override
  String canaryUpdateDownloadingPercent(int percent) {
    return 'Dina-download ang nightly update… $percent%';
  }

  @override
  String get canaryUpdateVerifying => 'Bine-verify ang nightly update…';

  @override
  String get canaryUpdateVerificationFailed =>
      'Hindi ma-verify ang na-download na update.';

  @override
  String get canaryUpdatePermissionRequired =>
      'Payagan ang pag-install para sa Flick Nightly, pagkatapos bumalik sa Flick para magpatuloy.';

  @override
  String get canaryUpdateAllowInstalls => 'Payagan ang pag-install';

  @override
  String get canaryUpdateInstalling =>
      'Kumpirmahin ang update sa system installer.';

  @override
  String get canaryUpdateFailed => 'Hindi ma-install ang nightly update.';

  @override
  String get canaryUpdateCanceled => 'Kinansela ang nightly update.';

  @override
  String get canaryUpdateInstalled => 'Na-install ang nightly update.';

  @override
  String get reduceVolumeOnStartup => 'Bawasan ang volume sa startup';

  @override
  String get reduceVolumeOnStartupSubtitle =>
      'Bawasan ang playback sa safe na antas kapag bumukas ang Flick na may nakakonektang headphones. Palaging binabawasan ang mga bagong koneksyon.';

  @override
  String get scrobbleToLastFm => 'Mag-scrobble sa Last.fm';

  @override
  String get scrobbleToLastFmSubtitle =>
      'Magpadala lang ng plays kapag konektado at naka-on ito. Kapag in-off, itatapon ang mga hindi pa naipadalang scrobble.';

  @override
  String get scrobbleToListenBrainz => 'Mag-scrobble sa ListenBrainz';

  @override
  String get scrobbleToListenBrainzSubtitle =>
      'Magpadala lang ng listens kapag konektado at naka-on ito. Kapag in-off, itatapon ang mga hindi pa naipadalang listen.';

  @override
  String get scrobblingPaused => 'Naka-pause ang scrobbling';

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
      'Hindi ma-embed ang artwork sa audio file.';

  @override
  String couldNotEmbedArtworkWithReason(String error) {
    return 'Hindi ma-embed ang artwork: $error';
  }

  @override
  String get couldNotRestoreOriginalAudioFile =>
      'Hindi maibalik ang orihinal na audio file. Maaaring nasira ang file.';

  @override
  String get couldNotVerifyEmbeddedArtwork =>
      'Hindi ma-verify ang naka-embed na artwork; naibalik ang orihinal na file.';

  @override
  String get fileChangedWhileEmbeddingArtwork =>
      'Nagbago ang audio file habang ine-embed ang artwork. Subukan muli.';

  @override
  String get onlyLocalSongsCanEmbedArtwork =>
      'Mga lokal na kanta lang ang mabibigyan ng naka-embed na artwork.';

  @override
  String get onlyFlacAndMp3SupportArtworkEmbedding =>
      'Kasulukuyang sinusuportahan ang pag-embed ng artwork para sa FLAC at MP3 file lamang.';

  @override
  String get embedInAudioFile => 'I-embed sa audio file';

  @override
  String get embedArtworkOnlySong =>
      'Ang pag-embed ay para lang sa kantang ito.';

  @override
  String get embedArtworkOnlineUnavailable =>
      'Hindi ma-e-embed ang online artwork. Pumili ng lokal na JPEG o PNG na pag-aari mo o may pahintulot kang gamitin.';

  @override
  String get embedArtworkConfirmTitle => 'I-embed ang artwork sa file na ito?';

  @override
  String get embedArtworkConfirmBody =>
      'Papalitan ng Flick ang front cover na naka-embed sa audio file na ito. Mananatili ang iba pang tag, larawan, at audio data. Ibabalik ang orihinal na file kung mabigo ang pagsulat.';

  @override
  String get embedArtworkRightsConfirmation =>
      'Pag-aari ko ang larawang ito o may pahintulot akong gamitin ito.';

  @override
  String get embedArtworkConfirmButton => 'I-embed';

  @override
  String embeddedArtworkFor(String title) {
    return 'Naka-embed na artwork sa $title';
  }

  @override
  String get gridColumns => 'Mga column ng grid';

  @override
  String get gridColumnsAutomaticHint => 'Umaangkop sa lapad ng screen';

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
  String get songViewGrid => 'Tanaw ng kanta: Grid';

  @override
  String get useTheGridSongsBrowser => 'Gamitin ang grid na tanaw ng mga kanta';
}

/// The translations for Tagalog, using the Tagalog Baybayin Alibata script (`tl_Tglg`).
class AppLocalizationsTlTglg extends AppLocalizationsTl {
  AppLocalizationsTlTglg() : super('tl_Tglg');

  @override
  String get playingLabel => 'ᜆᜓᜋᜓᜆᜓᜄ᜔ᜆᜓᜄ᜔';

  @override
  String get albums => 'ᜋᜅ ᜀᜎ᜔ᜊᜓᜋ᜔';

  @override
  String get artists => 'ᜋᜅ ᜃᜓᜋᜈ᜔ᜆ';

  @override
  String get favorites => 'ᜋᜅ ᜉᜊᜓᜇᜒᜆᜓ';

  @override
  String get folders => 'ᜋᜅ ᜉᜓᜎ᜔ᜇᜒᜇ᜔';

  @override
  String get libraryLabel => 'ᜀᜃ᜔ᜎᜆᜈ᜔';

  @override
  String get nowPlaying => 'ᜃᜐᜎᜓᜃᜓᜌᜅ᜔ ᜆᜓᜋᜓᜆᜓᜄ᜔ᜆᜓᜄ᜔';

  @override
  String get playlists => 'ᜋᜅ ᜆᜎᜀᜈ᜔ ᜈᜅ᜔ ᜃᜈ᜔ᜆ';

  @override
  String get queue => 'ᜉᜒᜎ';

  @override
  String get settings => 'ᜋᜅ ᜉᜄ᜔ᜐᜐᜀᜌᜓᜐ᜔';

  @override
  String get songs14 => 'ᜋᜅ ᜃᜈ᜔ᜆ';
}
