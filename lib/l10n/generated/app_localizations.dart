import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_tl.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('ja'),
    Locale('tl'),
    Locale.fromSubtags(languageCode: 'tl', scriptCode: 'Tglg'),
    Locale('zh'),
  ];

  /// No description provided for @appRouterTitle.
  ///
  /// In en, this message translates to:
  /// **'App Router'**
  String get appRouterTitle;

  /// No description provided for @appRouterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Experimental · Play another app through Flick’s USB output.'**
  String get appRouterSubtitle;

  /// No description provided for @appRouterRoutingSection.
  ///
  /// In en, this message translates to:
  /// **'Routing'**
  String get appRouterRoutingSection;

  /// No description provided for @appRouterOptionsSection.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get appRouterOptionsSection;

  /// No description provided for @appRouterEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable App Router'**
  String get appRouterEnable;

  /// No description provided for @appRouterEnableHint.
  ///
  /// In en, this message translates to:
  /// **'Shows the controls. You still start each session manually.'**
  String get appRouterEnableHint;

  /// No description provided for @appRouterSilencePhoneOutput.
  ///
  /// In en, this message translates to:
  /// **'Silence phone output while routing'**
  String get appRouterSilencePhoneOutput;

  /// No description provided for @appRouterPhoneOutputSummary.
  ///
  /// In en, this message translates to:
  /// **'Sets Android Media volume to zero, which also affects other apps. DAC volume stays the same.'**
  String get appRouterPhoneOutputSummary;

  /// No description provided for @appRouterSilencePhoneOutputHint.
  ///
  /// In en, this message translates to:
  /// **'Sets Android Media volume to zero, not DAC volume. Other media apps are silenced too. Restores the previous level on Stop unless you change volume or audio outputs. Change this before starting.'**
  String get appRouterSilencePhoneOutputHint;

  /// No description provided for @appRouterPhoneOutputSilenced.
  ///
  /// In en, this message translates to:
  /// **'Android media output silenced · DAC volume unchanged'**
  String get appRouterPhoneOutputSilenced;

  /// No description provided for @appRouterUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Requires Android 10 or newer and a compatible USB DAC.'**
  String get appRouterUnavailable;

  /// No description provided for @appRouterEchoTitle.
  ///
  /// In en, this message translates to:
  /// **'Check for sound from the phone'**
  String get appRouterEchoTitle;

  /// No description provided for @appRouterEchoWarning.
  ///
  /// In en, this message translates to:
  /// **'Android copies audio instead of replacing normal output. If both the phone and DAC sound, use the optional phone-output silencing or lower Android Media volume to zero. The source app keeps playing after Stop or DAC disconnection.'**
  String get appRouterEchoWarning;

  /// No description provided for @appRouterCaptureExplanation.
  ///
  /// In en, this message translates to:
  /// **'Only audio that the selected app allows Android to capture can be routed. Android may mix or resample it before Flick receives it. This is not verified source-to-DAC bit-perfect playback, and latency makes it unsuitable for video.'**
  String get appRouterCaptureExplanation;

  /// No description provided for @appRouterSource.
  ///
  /// In en, this message translates to:
  /// **'Music app'**
  String get appRouterSource;

  /// No description provided for @appRouterChooseSource.
  ///
  /// In en, this message translates to:
  /// **'Choose an app'**
  String get appRouterChooseSource;

  /// No description provided for @appRouterDac.
  ///
  /// In en, this message translates to:
  /// **'USB DAC'**
  String get appRouterDac;

  /// No description provided for @appRouterChooseDac.
  ///
  /// In en, this message translates to:
  /// **'Choose a connected DAC'**
  String get appRouterChooseDac;

  /// No description provided for @appRouterNoDacs.
  ///
  /// In en, this message translates to:
  /// **'No USB DAC found. Connect one, then refresh.'**
  String get appRouterNoDacs;

  /// No description provided for @appRouterRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh DACs'**
  String get appRouterRefresh;

  /// No description provided for @appRouterFormat.
  ///
  /// In en, this message translates to:
  /// **'Capture: 48 kHz · 16-bit · stereo PCM'**
  String get appRouterFormat;

  /// No description provided for @appRouterSourceUnverified.
  ///
  /// In en, this message translates to:
  /// **'Source fidelity unverified'**
  String get appRouterSourceUnverified;

  /// No description provided for @appRouterDacRate.
  ///
  /// In en, this message translates to:
  /// **'DAC: {rate} Hz'**
  String appRouterDacRate(int rate);

  /// No description provided for @appRouterBufferFill.
  ///
  /// In en, this message translates to:
  /// **'Buffer: {buffer} ms'**
  String appRouterBufferFill(int buffer);

  /// No description provided for @appRouterNoAudio.
  ///
  /// In en, this message translates to:
  /// **'Only silence has arrived so far. Start music in the selected app. If phone-output silencing is enabled, stop routing, turn it off and retry; some devices also silence capture. Otherwise, the app or device may block capture.'**
  String get appRouterNoAudio;

  /// No description provided for @appRouterStop.
  ///
  /// In en, this message translates to:
  /// **'Stop routing'**
  String get appRouterStop;

  /// No description provided for @appRouterStart.
  ///
  /// In en, this message translates to:
  /// **'Start routing'**
  String get appRouterStart;

  /// No description provided for @appRouterStartHint.
  ///
  /// In en, this message translates to:
  /// **'Grant Android audio access and capture permission, then play in the selected app.'**
  String get appRouterStartHint;

  /// No description provided for @appRouterAfterStart.
  ///
  /// In en, this message translates to:
  /// **'Then open your music app and play there. Flick’s playback stays stopped until you stop routing and explicitly play in Flick again.'**
  String get appRouterAfterStart;

  /// No description provided for @appRouterHowItWorks.
  ///
  /// In en, this message translates to:
  /// **'How routing works'**
  String get appRouterHowItWorks;

  /// No description provided for @appRouterPermissions.
  ///
  /// In en, this message translates to:
  /// **'Android will ask for audio access (labelled microphone) and capture consent. Flick captures playback only, not the microphone. Nothing is saved or sent over the network.'**
  String get appRouterPermissions;

  /// No description provided for @appRouterPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Audio capture or USB permission was not granted.'**
  String get appRouterPermissionDenied;

  /// No description provided for @appRouterSearchApps.
  ///
  /// In en, this message translates to:
  /// **'Search installed apps'**
  String get appRouterSearchApps;

  /// No description provided for @appRouterNoApps.
  ///
  /// In en, this message translates to:
  /// **'No matching apps.'**
  String get appRouterNoApps;

  /// No description provided for @appRouterCheckingPermissions.
  ///
  /// In en, this message translates to:
  /// **'Checking audio and USB permissions…'**
  String get appRouterCheckingPermissions;

  /// No description provided for @appRouterPreparing.
  ///
  /// In en, this message translates to:
  /// **'Stopping Flick playback…'**
  String get appRouterPreparing;

  /// No description provided for @appRouterConsent.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Android consent…'**
  String get appRouterConsent;

  /// No description provided for @appRouterStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting audio capture…'**
  String get appRouterStarting;

  /// No description provided for @appRouterCapturing.
  ///
  /// In en, this message translates to:
  /// **'Routing audio'**
  String get appRouterCapturing;

  /// No description provided for @appRouterStopping.
  ///
  /// In en, this message translates to:
  /// **'Stopping and releasing USB…'**
  String get appRouterStopping;

  /// No description provided for @appRouterFailed.
  ///
  /// In en, this message translates to:
  /// **'Routing stopped with an error'**
  String get appRouterFailed;

  /// No description provided for @appRouterStopped.
  ///
  /// In en, this message translates to:
  /// **'Not routing'**
  String get appRouterStopped;

  /// No description provided for @appRouterEnableRequired.
  ///
  /// In en, this message translates to:
  /// **'Enable App Router on Android 10 or newer first.'**
  String get appRouterEnableRequired;

  /// No description provided for @appRouterAlreadyRunning.
  ///
  /// In en, this message translates to:
  /// **'An App Router session is already starting or running.'**
  String get appRouterAlreadyRunning;

  /// No description provided for @appRouterStopBeforeChanging.
  ///
  /// In en, this message translates to:
  /// **'Stop App Router before changing phone-output silencing.'**
  String get appRouterStopBeforeChanging;

  /// No description provided for @appRouterSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the App Router setting.'**
  String get appRouterSaveFailed;

  /// No description provided for @appRouterDiagnosticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Session diagnostics'**
  String get appRouterDiagnosticsTitle;

  /// No description provided for @appRouterDiagnosticsHint.
  ///
  /// In en, this message translates to:
  /// **'Copy device, app and stream details—no audio or track information. The last session is kept only while Flick’s process is running. Review the report before sharing.'**
  String get appRouterDiagnosticsHint;

  /// No description provided for @appRouterDiagnosticsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Start a routing session to collect diagnostics. Copying never starts playback or capture.'**
  String get appRouterDiagnosticsEmpty;

  /// No description provided for @appRouterDiagnosticsCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current session'**
  String get appRouterDiagnosticsCurrent;

  /// No description provided for @appRouterDiagnosticsLast.
  ///
  /// In en, this message translates to:
  /// **'Last session'**
  String get appRouterDiagnosticsLast;

  /// No description provided for @appRouterDiagnosticsSummary.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s · Underruns: {underruns} · Dropped samples: {dropped}'**
  String appRouterDiagnosticsSummary(
    int seconds,
    String underruns,
    String dropped,
  );

  /// No description provided for @appRouterCopyDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Copy diagnostics'**
  String get appRouterCopyDiagnostics;

  /// No description provided for @appRouterDiagnosticsCopied.
  ///
  /// In en, this message translates to:
  /// **'App Router diagnostics copied'**
  String get appRouterDiagnosticsCopied;

  /// No description provided for @lockScreenVisualizerTitle.
  ///
  /// In en, this message translates to:
  /// **'Lock-screen visualizer'**
  String get lockScreenVisualizerTitle;

  /// No description provided for @lockScreenVisualizerDescription.
  ///
  /// In en, this message translates to:
  /// **'Show only a smooth, full-screen visualizer on pure black over the lock screen. AOD-style, not system AOD. Your device stays locked. Does not open automatically.'**
  String get lockScreenVisualizerDescription;

  /// No description provided for @lockScreenVisualizerOpen.
  ///
  /// In en, this message translates to:
  /// **'Open visualizer screen'**
  String get lockScreenVisualizerOpen;

  /// No description provided for @lockScreenVisualizerInstructions.
  ///
  /// In en, this message translates to:
  /// **'Open here, then lock and wake your phone. Uses your visualizer style, colors, frequency and movement. Tap or use Back to close. Normal screen timeout still applies; no animation on system AOD.'**
  String get lockScreenVisualizerInstructions;

  /// No description provided for @lockScreenVisualizerHint.
  ///
  /// In en, this message translates to:
  /// **'Tap or use Back to close. Your device stays locked. This view does not animate on system AOD.'**
  String get lockScreenVisualizerHint;

  /// No description provided for @lockScreenVisualizerNoTrack.
  ///
  /// In en, this message translates to:
  /// **'Play a song in Flick to see its spectrum.'**
  String get lockScreenVisualizerNoTrack;

  /// No description provided for @lockScreenVisualizerPaused.
  ///
  /// In en, this message translates to:
  /// **'Playback paused'**
  String get lockScreenVisualizerPaused;

  /// No description provided for @lockScreenVisualizerOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open. Keep Flick unlocked, use Standard (just_audio) or Flick\'s High Quality Engine PCM, and allow microphone access if requested.'**
  String get lockScreenVisualizerOpenFailed;

  /// No description provided for @lockScreenVisualizerSimulatedTitle.
  ///
  /// In en, this message translates to:
  /// **'Simulated AOD (experimental)'**
  String get lockScreenVisualizerSimulatedTitle;

  /// No description provided for @lockScreenVisualizerSimulatedDescription.
  ///
  /// In en, this message translates to:
  /// **'Wakes the display when you lock it while a song is playing and shows the same visualizer. This is not the system AOD: the screen stays on, uses more battery, and needs Display over other apps. Stops after 30 minutes or on low battery.'**
  String get lockScreenVisualizerSimulatedDescription;

  /// No description provided for @lockScreenVisualizerSimulatedPermission.
  ///
  /// In en, this message translates to:
  /// **'Allow Display over other apps in system settings to use Simulated AOD.'**
  String get lockScreenVisualizerSimulatedPermission;

  /// No description provided for @tourCore.
  ///
  /// In en, this message translates to:
  /// **'Find & play music'**
  String get tourCore;

  /// No description provided for @tourLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library tools'**
  String get tourLibrary;

  /// No description provided for @tourPlayer.
  ///
  /// In en, this message translates to:
  /// **'Player & queue'**
  String get tourPlayer;

  /// No description provided for @tourAppearance.
  ///
  /// In en, this message translates to:
  /// **'Make Flick yours'**
  String get tourAppearance;

  /// No description provided for @tourAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio & output'**
  String get tourAudio;

  /// No description provided for @tourGuides.
  ///
  /// In en, this message translates to:
  /// **'Explore guides'**
  String get tourGuides;

  /// No description provided for @tourPickerBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a short guide. Try the real controls, or continue at your own pace.'**
  String get tourPickerBody;

  /// No description provided for @tourWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your music, one step away'**
  String get tourWelcomeTitle;

  /// No description provided for @tourWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Find a song, play it, and meet your player. You can use the real controls, continue without trying them, or leave at any time.'**
  String get tourWelcomeBody;

  /// No description provided for @tourAddBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a music folder to scan just that folder. You can cancel the picker or continue without adding anything. Songs and player controls will be here when your library is ready.'**
  String get tourAddBody;

  /// No description provided for @tourSearchBody.
  ///
  /// In en, this message translates to:
  /// **'Type a song or artist into the highlighted search field. Search lives in its own tab when you add it to your navigation. Continue if you would rather browse.'**
  String get tourSearchBody;

  /// No description provided for @tourPlayTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick something to play'**
  String get tourPlayTitle;

  /// No description provided for @tourPlayBody.
  ///
  /// In en, this message translates to:
  /// **'Tap a song you want to hear. The guide moves on when playback starts. Nothing starts automatically; if music is unavailable or playback fails, you can still continue.'**
  String get tourPlayBody;

  /// No description provided for @tourMiniBody.
  ///
  /// In en, this message translates to:
  /// **'The mini player follows your music. Tap it to open the full player, or use Open player below. A song must be loaded first; you can continue without one.'**
  String get tourMiniBody;

  /// No description provided for @tourFullBody.
  ///
  /// In en, this message translates to:
  /// **'Use the player to pause, skip, and seek. Queue, lyrics, and other actions depend on your chosen layout. The guide will not change your volume, queue, or audio settings.'**
  String get tourFullBody;

  /// No description provided for @tourFinishTitle.
  ///
  /// In en, this message translates to:
  /// **'Take it from here'**
  String get tourFinishTitle;

  /// No description provided for @tourFinishBody.
  ///
  /// In en, this message translates to:
  /// **'Done closes this guide. Explore another guide whenever you like, or find them again in Settings → App info → Interactive Tutorial.'**
  String get tourFinishBody;

  /// No description provided for @tourSortBody.
  ///
  /// In en, this message translates to:
  /// **'Open the highlighted sort control to explore sorting and filters. Opening it is enough for this guide; no need to change your library view.'**
  String get tourSortBody;

  /// No description provided for @tourActionsBody.
  ///
  /// In en, this message translates to:
  /// **'Long-press a song for its actions, including Play next, queue, and song information. Opening the menu does not change your queue. Continue if there are no songs yet.'**
  String get tourActionsBody;

  /// No description provided for @tourPlaylistsBody.
  ///
  /// In en, this message translates to:
  /// **'Find Playlists in the library menu or your customized navigation. Use a song’s actions to add it to a playlist. Read the playlist guide for the full workflow.'**
  String get tourPlaylistsBody;

  /// No description provided for @tourQueueBody.
  ///
  /// In en, this message translates to:
  /// **'Open Queue from the full player to see upcoming songs. Its button depends on your layout. You can look without reordering or removing anything.'**
  String get tourQueueBody;

  /// No description provided for @tourLyricsBody.
  ///
  /// In en, this message translates to:
  /// **'Open Lyrics in the full player if your layout includes it. Lyrics are not available for every song. Continue or read the manual if the control or lyrics are unavailable.'**
  String get tourLyricsBody;

  /// No description provided for @tourNavBody.
  ///
  /// In en, this message translates to:
  /// **'Long-press the navigation bar to customize it, or open Navigation settings below. Choose your own tabs and order; this guide never changes them for you.'**
  String get tourNavBody;

  /// No description provided for @tourPlayerLayoutTitle.
  ///
  /// In en, this message translates to:
  /// **'A player that fits you'**
  String get tourPlayerLayoutTitle;

  /// No description provided for @tourLayoutBody.
  ///
  /// In en, this message translates to:
  /// **'Explore Player layout to choose how your player looks and which actions it shows. Changes are optional and yours to make.'**
  String get tourLayoutBody;

  /// No description provided for @tourOutputTitle.
  ///
  /// In en, this message translates to:
  /// **'Know your output'**
  String get tourOutputTitle;

  /// No description provided for @tourOutputBody.
  ///
  /// In en, this message translates to:
  /// **'Audio settings show the available output paths. USB DAC and device hi-res support depend on connected hardware. This guide does not enable a mode or promise bit-perfect output; check the player’s output indicator.'**
  String get tourOutputBody;

  /// No description provided for @tourDspTitle.
  ///
  /// In en, this message translates to:
  /// **'Shape sound deliberately'**
  String get tourDspTitle;

  /// No description provided for @tourDspBody.
  ///
  /// In en, this message translates to:
  /// **'The equalizer and other DSP tools are optional. Processing changes the signal and is bypassed in bit-perfect mode. Explore the controls without enabling anything, and adjust to taste.'**
  String get tourDspBody;

  /// No description provided for @tourNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get tourNotNow;

  /// No description provided for @tourEnd.
  ///
  /// In en, this message translates to:
  /// **'End tour'**
  String get tourEnd;

  /// No description provided for @tourStart.
  ///
  /// In en, this message translates to:
  /// **'Start tour'**
  String get tourStart;

  /// No description provided for @tourContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get tourContinue;

  /// No description provided for @tourUseCurrent.
  ///
  /// In en, this message translates to:
  /// **'Use the current song'**
  String get tourUseCurrent;

  /// No description provided for @tourReadMore.
  ///
  /// In en, this message translates to:
  /// **'Read this in the manual'**
  String get tourReadMore;

  /// No description provided for @tourOpenNavigation.
  ///
  /// In en, this message translates to:
  /// **'Open Navigation settings'**
  String get tourOpenNavigation;

  /// No description provided for @tourOpenLayout.
  ///
  /// In en, this message translates to:
  /// **'Open Player layout'**
  String get tourOpenLayout;

  /// No description provided for @tourOpenAudio.
  ///
  /// In en, this message translates to:
  /// **'Open Audio settings'**
  String get tourOpenAudio;

  /// No description provided for @tourActionConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Got it. On to the next step.'**
  String get tourActionConfirmed;

  /// No description provided for @tourUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Control not visible? You can continue, or use the manual below.'**
  String get tourUnavailable;

  /// No description provided for @onboardingShowMeAround.
  ///
  /// In en, this message translates to:
  /// **'Show me around'**
  String get onboardingShowMeAround;

  /// No description provided for @onboardingStartListening.
  ///
  /// In en, this message translates to:
  /// **'Start listening'**
  String get onboardingStartListening;

  /// No description provided for @onboardingExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore Flick'**
  String get onboardingExplore;

  /// No description provided for @musicImportChooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose music folder'**
  String get musicImportChooseFolder;

  /// No description provided for @musicImportChooseAnother.
  ///
  /// In en, this message translates to:
  /// **'Choose another folder'**
  String get musicImportChooseAnother;

  /// No description provided for @musicImportPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Flick can find music through Android\'s media library, or scan folders you choose. Manage sources later in Settings.'**
  String get musicImportPrivacy;

  /// No description provided for @musicImportPicking.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder in the system picker. You can cancel and come back later.'**
  String get musicImportPicking;

  /// No description provided for @musicImportScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning your music. You can keep exploring while it runs.'**
  String get musicImportScanning;

  /// No description provided for @musicImportStopping.
  ///
  /// In en, this message translates to:
  /// **'Stopping the scan…'**
  String get musicImportStopping;

  /// No description provided for @musicImportEmpty.
  ///
  /// In en, this message translates to:
  /// **'No supported music found. Try another source or folder.'**
  String get musicImportEmpty;

  /// No description provided for @musicImportCancelled.
  ///
  /// In en, this message translates to:
  /// **'Import cancelled. Any songs already imported stay in your library. Try again whenever you like.'**
  String get musicImportCancelled;

  /// No description provided for @musicImportUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This folder is unavailable. Reconnect the storage and retry, or choose the folder again to restore access.'**
  String get musicImportUnavailable;

  /// No description provided for @musicImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not import this folder. Check that it is accessible, then retry or choose another folder.'**
  String get musicImportFailed;

  /// No description provided for @musicImportOverlapping.
  ///
  /// In en, this message translates to:
  /// **'This folder overlaps one already in your library. Choose a different folder, or rescan the existing one in Settings.'**
  String get musicImportOverlapping;

  /// No description provided for @musicImportBusy.
  ///
  /// In en, this message translates to:
  /// **'Another library task is running. Wait for it to finish or stop it before importing.'**
  String get musicImportBusy;

  /// No description provided for @musicImportInterrupted.
  ///
  /// In en, this message translates to:
  /// **'The last import was interrupted. Retry to scan this folder again, or choose another folder.'**
  String get musicImportInterrupted;

  /// No description provided for @musicImportLibraryCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No songs in your library yet.} one{1 song in your library.} other{{count} songs in your library.}}'**
  String musicImportLibraryCount(int count);

  /// No description provided for @musicImportFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 song found} other{{count} songs found}}'**
  String musicImportFound(int count);

  /// No description provided for @musicImportProcessed.
  ///
  /// In en, this message translates to:
  /// **'{processed} of {total} files processed'**
  String musicImportProcessed(int processed, int total);

  /// Personal note shown only in the Taglish locale, above the donation cards.
  ///
  /// In en, this message translates to:
  /// **'Thank you for supporting Flick.'**
  String get filipinoDonationNote;

  /// Compact player status heading; the Filipino Baybayin label says Tumutugtog.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get playingLabel;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:85
  ///
  /// In en, this message translates to:
  /// **'A draggable overlay shows while using other apps'**
  String get aDraggableOverlayShowsWhileUsing;

  /// lib/features/recap/screens/listening_recap_screen.dart:476
  ///
  /// In en, this message translates to:
  /// **'A little record of what stayed on repeat.'**
  String get aLittleRecordOfWhatStayed;

  /// lib/features/menu/screens/menu_screen.dart:1234
  ///
  /// In en, this message translates to:
  /// **'A newer Flick build is on the Play Store.'**
  String get aNewerFlickBuildIsOn;

  /// lib/features/playlists/screens/playlists_screen.dart:444
  ///
  /// In en, this message translates to:
  /// **'A playlist with this name already exists'**
  String get aPlaylistWithThisNameAlready;

  /// lib/features/settings/screens/app_info_settings_screen.dart:470
  ///
  /// In en, this message translates to:
  /// **'A premium music player with custom UAC 2.0 powered by Rust for the best audio experience.'**
  String get aPremiumMusicPlayerWithCustom;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:87
  ///
  /// In en, this message translates to:
  /// **'A smooth continuous wave across frequencies'**
  String get aSmoothContinuousWaveAcrossFrequencies;

  /// lib/features/settings/widgets/mini_player_customization.dart:369
  ///
  /// In en, this message translates to:
  /// **'A song with a long title to preview'**
  String get aSongWithALongTitle;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'A swipe gesture (when configured) toggles an inline visualizer inside the mini player.'**
  String get aSwipeGestureWhenConfigured;

  /// lib/features/menu/screens/menu_screen.dart:1768
  ///
  /// In en, this message translates to:
  /// **'A tighter mix of favorites and the songs you keep circling back to.'**
  String get aTighterMixOfFavoritesAnd;

  /// lib/features/milestone/widgets/streak_popup.dart:95
  ///
  /// In en, this message translates to:
  /// **'A week and counting — your dedication shows.'**
  String get aWeekAndCountingYourDedication;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:680
  ///
  /// In en, this message translates to:
  /// **'AAudio'**
  String get aaudio;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:638
  ///
  /// In en, this message translates to:
  /// **'AAudio (Android 8.1+)'**
  String get aaudioAndroid81;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:637
  ///
  /// In en, this message translates to:
  /// **'AAudio with OpenSL ES fallback (default)'**
  String get aaudioWithOpenslEsFallbackDefault;

  /// lib/features/artists/screens/artist_detail_screen.dart:654
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// lib/features/settings/screens/app_info_settings_screen.dart:419
  ///
  /// In en, this message translates to:
  /// **'About Flick Player'**
  String get aboutFlickPlayer;

  /// lib/features/albums/screens/album_detail_screen.dart:519
  ///
  /// In en, this message translates to:
  /// **'About this album'**
  String get aboutThisAlbum;

  /// Artist detail biography section and its expanded sheet.
  ///
  /// In en, this message translates to:
  /// **'About them'**
  String get aboutThem;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:398
  ///
  /// In en, this message translates to:
  /// **'Absolute Volume Sync'**
  String get absoluteVolumeSync;

  /// lib/features/settings/screens/widget_settings_screen.dart:263
  ///
  /// In en, this message translates to:
  /// **'Accent Color'**
  String get accentColor;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1102
  ///
  /// In en, this message translates to:
  /// **'AccurateRip'**
  String get accuraterip;

  /// lib/features/milestone/widgets/milestone_card.dart:211
  ///
  /// In en, this message translates to:
  /// **'Achieved {arg1}'**
  String achieved(Object arg1);

  /// lib/features/milestone/widgets/milestone_card.dart:174
  ///
  /// In en, this message translates to:
  /// **'ACHIEVEMENT UNLOCKED'**
  String get achievementUnlocked;

  /// lib/widgets/uac2/uac2_fallback_manager.dart:179
  ///
  /// In en, this message translates to:
  /// **'Activate Fallback'**
  String get activateFallback;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:670
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// lib/features/settings/screens/equalizer_screen.dart:2166
  ///
  /// In en, this message translates to:
  /// **'{activeCount} active bands'**
  String activeBands(Object activeCount);

  /// lib/features/recap/widgets/replay_card_options.dart:23
  ///
  /// In en, this message translates to:
  /// **'Active days'**
  String get activeDays;

  /// lib/features/settings/screens/interface_settings_screen.dart:276
  ///
  /// In en, this message translates to:
  /// **'Active Queue'**
  String get activeQueue;

  /// lib/features/settings/screens/interface_settings_screen.dart:211
  ///
  /// In en, this message translates to:
  /// **'Adaptive'**
  String get adaptive;

  /// lib/features/settings/screens/equalizer_screen.dart:3016
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// lib/features/settings/widgets/mini_player_customization.dart:185
  ///
  /// In en, this message translates to:
  /// **'Add a next-track button'**
  String get addANextTrackButton;

  /// lib/features/settings/widgets/mini_player_customization.dart:177
  ///
  /// In en, this message translates to:
  /// **'Add a previous-track button'**
  String get addAPreviousTrackButton;

  /// lib/features/player/screens/lyrics_sync_screen.dart:475
  ///
  /// In en, this message translates to:
  /// **'Add at least one lyric line first.'**
  String get addAtLeastOneLyricLine;

  /// lib/features/albums/screens/album_detail_screen.dart:313
  ///
  /// In en, this message translates to:
  /// **'Add Description'**
  String get addDescription;

  /// lib/features/albums/screens/album_detail_screen.dart:338
  ///
  /// In en, this message translates to:
  /// **'Add description'**
  String get addDescription2;

  /// lib/features/settings/screens/library_settings_screen.dart:2117
  ///
  /// In en, this message translates to:
  /// **'Add Music Folder'**
  String get addMusicFolder;

  /// lib/features/folders/screens/folders_screen.dart:376
  ///
  /// In en, this message translates to:
  /// **'Add music folders in Settings'**
  String get addMusicFoldersInSettings;

  /// lib/features/albums/screens/albums_screen.dart:450
  ///
  /// In en, this message translates to:
  /// **'Add music with album tags to see them here'**
  String get addMusicWithAlbumTagsTo;

  /// lib/features/artists/screens/artists_screen.dart:485
  ///
  /// In en, this message translates to:
  /// **'Add music with artist tags to see them here'**
  String get addMusicWithArtistTagsTo;

  /// lib/features/settings/screens/network_sources_screen.dart:154
  ///
  /// In en, this message translates to:
  /// **'Add Server'**
  String get addServer;

  /// lib/features/playlists/screens/playlist_detail_screen.dart:530
  ///
  /// In en, this message translates to:
  /// **'Add songs from the player menu'**
  String get addSongsFromThePlayerMenu;

  /// lib/features/queue/screens/queue_screen.dart:467
  ///
  /// In en, this message translates to:
  /// **'Add songs from the player or song actions menu.'**
  String get addSongsFromThePlayerOr;

  /// lib/features/songs/screens/songs_screen.dart:1407
  ///
  /// In en, this message translates to:
  /// **'Add {arg1} songs to playlist'**
  String addSongsToPlaylist(Object arg1);

  /// lib/features/player/widgets/add_to_playlist_sheet.dart:52
  ///
  /// In en, this message translates to:
  /// **'Add {arg1} Songs to Playlist'**
  String addSongsToPlaylist2(Object arg1);

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Add the Search tab via long-press on the nav bar → Bottom Bar Settings.'**
  String get addTheSearchTabVia;

  /// lib/features/songs/screens/songs_screen.dart:2008
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get addToFavorites;

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:88
  ///
  /// In en, this message translates to:
  /// **'Add to Favorites'**
  String get addToFavorites2;

  /// lib/features/albums/screens/album_detail_screen.dart:344
  ///
  /// In en, this message translates to:
  /// **'Add to playlist'**
  String get addToPlaylist;

  /// lib/features/player/widgets/song_actions_sheet.dart:211
  ///
  /// In en, this message translates to:
  /// **'Add to Playlist'**
  String get addToPlaylist2;

  /// lib/features/player/widgets/song_actions_sheet.dart:202
  ///
  /// In en, this message translates to:
  /// **'Add to Queue'**
  String get addToQueue;

  /// lib/features/songs/screens/songs_screen.dart:2000
  ///
  /// In en, this message translates to:
  /// **'Add to queue'**
  String get addToQueue2;

  /// lib/features/player/widgets/add_to_playlist_sheet.dart:158
  ///
  /// In en, this message translates to:
  /// **'Added {arg1} songs to \"{arg2}\"'**
  String addedSongsTo(Object arg1, Object arg2);

  /// lib/features/songs/screens/songs_screen.dart:1489
  ///
  /// In en, this message translates to:
  /// **'Added {arg1} songs to {playlistName}'**
  String addedSongsTo2(Object arg1, Object playlistName);

  /// lib/features/albums/screens/album_detail_screen.dart:300
  ///
  /// In en, this message translates to:
  /// **'Added {arg1} songs to favorites'**
  String addedSongsToFavorites(Object arg1);

  /// lib/features/songs/screens/songs_screen.dart:1363
  ///
  /// In en, this message translates to:
  /// **'Added {arg1} songs to favorites'**
  String addedSongsToFavorites3(Object arg1);

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:493
  ///
  /// In en, this message translates to:
  /// **'Added to {arg1}'**
  String addedTo(Object arg1);

  /// lib/features/player/widgets/add_to_playlist_sheet.dart:157
  ///
  /// In en, this message translates to:
  /// **'Added to \"{arg1}\"'**
  String addedTo2(Object arg1);

  /// lib/features/player/widgets/player_action_button_row.dart:487
  ///
  /// In en, this message translates to:
  /// **'Added to favorites'**
  String get addedToFavorites;

  /// lib/features/songs/screens/songs_screen.dart:1297
  ///
  /// In en, this message translates to:
  /// **'Added \"{arg1}\" to favorites'**
  String addedToFavorites2(Object arg1);

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Adding favorites'**
  String get addingFavorites;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Adding the widget'**
  String get addingTheWidget;

  /// lib/features/settings/screens/equalizer_screen.dart:3393
  ///
  /// In en, this message translates to:
  /// **'Adds pre-drive and catches peaks against a final output ceiling.'**
  String get addsPreDriveAndCatchesPeaks;

  /// lib/features/settings/screens/audio_settings_screen.dart:63
  ///
  /// In en, this message translates to:
  /// **'Adjust sound to suit your headphones, hearing, and preferences'**
  String get adjustAudioFrequencies;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Adjust playback speed (0.5x\\u20132x) from the speed control. Pitch is preserved.'**
  String get adjustPlaybackSpeed05x;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:275
  ///
  /// In en, this message translates to:
  /// **'Adjust spacing between buttons'**
  String get adjustSpacingBetweenButtons;

  /// lib/features/settings/widgets/mini_player_customization.dart:198
  ///
  /// In en, this message translates to:
  /// **'Adjust the mini player surface'**
  String get adjustTheMiniPlayerSurface;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:259
  ///
  /// In en, this message translates to:
  /// **'Adjust the size of the bottom bar'**
  String get adjustTheSizeOfTheBottom;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:291
  ///
  /// In en, this message translates to:
  /// **'Adjust the size of the icons'**
  String get adjustTheSizeOfTheIcons;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:226
  ///
  /// In en, this message translates to:
  /// **'Scale the bar inward from its usual side margins'**
  String get adjustTheWidthOfTheBottom;

  /// lib/models/advance_list_order.dart:15
  ///
  /// In en, this message translates to:
  /// **'Advance to a random category'**
  String get advanceToARandomCategory;

  /// lib/models/advance_list_order.dart:13
  ///
  /// In en, this message translates to:
  /// **'Advance to the next category alphabetically'**
  String get advanceToTheNextCategoryAlphabetically;

  /// lib/models/advance_list_order.dart:14
  ///
  /// In en, this message translates to:
  /// **'Advance to the next most recently added category'**
  String get advanceToTheNextMostRecently;

  /// lib/features/player/screens/lyrics_sync_screen.dart:905
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get advanced;

  /// lib/features/player/screens/lyrics_sync_screen.dart:686
  ///
  /// In en, this message translates to:
  /// **'Advanced mode'**
  String get advancedMode;

  /// lib/features/menu/screens/menu_screen.dart:1782
  ///
  /// In en, this message translates to:
  /// **'After Hours'**
  String get afterHours;

  /// lib/features/settings/widgets/apple_music_settings_tile.dart:40
  ///
  /// In en, this message translates to:
  /// **'After scanning, match files with missing tags against Apple Music. Only confident matches apply automatically.'**
  String get afterScanningMatchFilesWithMissing;

  /// lib/features/settings/screens/equalizer_screen.dart:1891
  ///
  /// In en, this message translates to:
  /// **'Air'**
  String get air;

  /// lib/widgets/alac_conversion_indicator.dart:128
  ///
  /// In en, this message translates to:
  /// **'ALAC Audio'**
  String get alacAudio;

  /// lib/widgets/alac_conversion_indicator.dart:79
  ///
  /// In en, this message translates to:
  /// **'ALAC {arg1}-bit'**
  String alacBit(Object arg1);

  /// lib/features/albums/widgets/identify_album_sheet.dart:263
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get album;

  /// lib/features/settings/screens/widget_settings_screen.dart:200
  ///
  /// In en, this message translates to:
  /// **'Album Art'**
  String get albumArt;

  /// lib/features/recap/screens/replay_studio_screen.dart:598
  ///
  /// In en, this message translates to:
  /// **'Album art'**
  String get albumArt2;

  /// lib/features/settings/screens/privacy_policy_screen.dart:64
  ///
  /// In en, this message translates to:
  /// **'Album Art Import'**
  String get albumArtImport;

  /// lib/features/player/widgets/song_metadata_sheet.dart:68
  ///
  /// In en, this message translates to:
  /// **'Album Artist'**
  String get albumArtist;

  /// lib/features/search/models/search_category.dart:24
  ///
  /// In en, this message translates to:
  /// **'Album Artists'**
  String get albumArtists;

  /// lib/features/settings/screens/library_settings_screen.dart:2190
  ///
  /// In en, this message translates to:
  /// **'Album Artwork'**
  String get albumArtwork;

  /// lib/features/player/widgets/player_layout_sheet.dart:395
  ///
  /// In en, this message translates to:
  /// **'Album Colors'**
  String get albumColors;

  /// Verification badge tooltip when every expected track and disc is present.
  ///
  /// In en, this message translates to:
  /// **'Complete album (based on tags)'**
  String get albumComplete;

  /// Explains the tag-only evidence for the verified-complete album badge.
  ///
  /// In en, this message translates to:
  /// **'All expected tracks and discs are in your library, according to the embedded tags.'**
  String get albumCompleteExplanation;

  /// Compact label for complete-album indicators in the metadata line and album grid.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get albumCompleteShort;

  /// Title of the top sheet explaining tag-based album completeness.
  ///
  /// In en, this message translates to:
  /// **'Album is complete'**
  String get albumCompleteTitle;

  /// Clarifies that album completeness is not verified against an online catalog.
  ///
  /// In en, this message translates to:
  /// **'Checked against file tags, not an online tracklist.'**
  String get albumCompleteVerificationNote;

  /// Album detail status when track or disc totals are missing or conflicting.
  ///
  /// In en, this message translates to:
  /// **'Album completeness can\'t be verified from the track tags.'**
  String get albumCompletenessUnknown;

  /// lib/features/artists/screens/artists_screen.dart:878
  ///
  /// In en, this message translates to:
  /// **'Album Count'**
  String get albumCount;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Album detail'**
  String get albumDetail;

  /// Compact album-grid badge label for an incomplete album.
  ///
  /// In en, this message translates to:
  /// **'Incomplete'**
  String get albumIncompleteShort;

  /// lib/features/songs/screens/songs_screen.dart:2958
  ///
  /// In en, this message translates to:
  /// **'ALBUM LIMIT'**
  String get albumLimit;

  /// Lists the disc numbers absent from an incomplete multi-disc album.
  ///
  /// In en, this message translates to:
  /// **'Missing disc numbers: {numbers}'**
  String albumMissingDiscNumbers(String numbers);

  /// Number of whole discs absent from an incomplete album.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Missing 1 disc} other{Missing {count} discs}}'**
  String albumMissingDiscs(int count);

  /// Lists missing disc:track positions for a multi-disc album.
  ///
  /// In en, this message translates to:
  /// **'Missing positions (disc:track): {positions}'**
  String albumMissingPositions(String positions);

  /// Lists the track numbers absent from a single-disc album.
  ///
  /// In en, this message translates to:
  /// **'Missing track numbers: {numbers}'**
  String albumMissingTrackNumbers(String numbers);

  /// Number of tracks absent from an incomplete album.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Missing 1 track} other{Missing {count} tracks}}'**
  String albumMissingTracks(int count);

  /// lib/features/albums/screens/albums_screen.dart:916
  ///
  /// In en, this message translates to:
  /// **'Album Name'**
  String get albumName;

  /// lib/features/songs/screens/songs_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Album options'**
  String get albumOptions;

  /// lib/features/albums/screens/albums_screen.dart:252
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get albums;

  /// lib/features/albums/screens/albums_screen.dart:260
  ///
  /// In en, this message translates to:
  /// **'{arg1} albums'**
  String albums2(Object arg1);

  /// lib/features/artists/screens/artists_screen.dart:401
  ///
  /// In en, this message translates to:
  /// **'{_totalAlbums} albums'**
  String albums3(Object _totalAlbums);

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Albums appear as a grid of cover art. Tap any album to open its detail screen with the full tracklist.'**
  String get albumsAppearAsAGrid;

  /// lib/features/songs/screens/songs_screen.dart:2968
  ///
  /// In en, this message translates to:
  /// **'Albums shown per page'**
  String get albumsShownPerPage;

  /// lib/features/artists/screens/artist_detail_screen.dart:620
  ///
  /// In en, this message translates to:
  /// **'{arg1} albums • {arg2} songs'**
  String albumsSongs(Object arg1, Object arg2);

  /// lib/features/settings/screens/lyrics_settings_screen.dart:69
  ///
  /// In en, this message translates to:
  /// **'Align lyric text to the center'**
  String get alignLyricTextToTheCenter;

  /// lib/features/settings/screens/lyrics_settings_screen.dart:57
  ///
  /// In en, this message translates to:
  /// **'Align lyric text to the left edge'**
  String get alignLyricTextToTheLeft;

  /// lib/features/settings/screens/lyrics_settings_screen.dart:81
  ///
  /// In en, this message translates to:
  /// **'Align lyric text to the right edge'**
  String get alignLyricTextToTheRight;

  /// lib/features/search/widgets/search_filter_chips.dart:60
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// lib/features/artists/screens/artists_screen.dart:511
  ///
  /// In en, this message translates to:
  /// **'All Artists'**
  String get allArtists;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:264
  ///
  /// In en, this message translates to:
  /// **'All clear — no duplicates'**
  String get allClearNoDuplicates;

  /// lib/features/settings/screens/privacy_policy_screen.dart:41
  ///
  /// In en, this message translates to:
  /// **'Library metadata, play history, playlists, equalizer presets, and app preferences are stored locally on your device. Integration credentials for Last.fm, ListenBrainz, and network music sources are kept in Android Keystore-backed secure storage. Last.fm passwords are never stored. Data leaves your device only when you enable an integration.'**
  String get allDataIsStoredLocallyOn;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'All favorited tracks in one place. Play, shuffle, or manage from here.'**
  String get allFavoritedTracksInOne;

  /// lib/features/settings/screens/library_settings_screen.dart:682
  ///
  /// In en, this message translates to:
  /// **'All Folders'**
  String get allFolders;

  /// lib/providers/songs_provider.dart:116
  ///
  /// In en, this message translates to:
  /// **'All Formats'**
  String get allFormats;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:125
  ///
  /// In en, this message translates to:
  /// **'All frequencies equally'**
  String get allFrequenciesEqually;

  /// lib/providers/equalizer_provider.dart:41
  ///
  /// In en, this message translates to:
  /// **'All Pass'**
  String get allPass;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:701
  ///
  /// In en, this message translates to:
  /// **'All results are hidden by active filters.'**
  String get allResultsAreHiddenByActive;

  /// lib/models/playback_context.dart:15
  ///
  /// In en, this message translates to:
  /// **'All Songs'**
  String get allSongs;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1392
  ///
  /// In en, this message translates to:
  /// **'All words stamped'**
  String get allWordsStamped;

  /// lib/features/settings/screens/library_settings_screen.dart:1982
  ///
  /// In en, this message translates to:
  /// **'Allow Flick to run without aggressive background limits so rescans and background features keep working'**
  String get allowFlickToRunWithoutAggressive;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:683
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get allowed;

  /// lib/models/advance_list_order.dart:7
  ///
  /// In en, this message translates to:
  /// **'Alphabetical'**
  String get alphabetical;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:193
  ///
  /// In en, this message translates to:
  /// **'Alphabetical index rail on the songs screen'**
  String get alphabeticalIndexRailOnTheSongs;

  /// lib/features/settings/widgets/mini_player_customization.dart:234
  ///
  /// In en, this message translates to:
  /// **'Also respects your system text size'**
  String get alsoRespectsYourSystemTextSize;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1003
  ///
  /// In en, this message translates to:
  /// **'Alt {arg1}'**
  String alt(Object arg1);

  /// lib/features/settings/screens/widget_settings_screen.dart:275
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get amber;

  /// lib/features/settings/screens/library_settings_screen.dart:2141
  ///
  /// In en, this message translates to:
  /// **'Analyze loudness and write ReplayGain tags for all songs'**
  String get analyzeLoudnessAndWriteReplaygainTags;

  /// lib/features/settings/screens/library_settings_screen.dart:798
  ///
  /// In en, this message translates to:
  /// **'Analyzing audio'**
  String get analyzingAudio;

  /// lib/features/settings/screens/library_settings_screen.dart:825
  ///
  /// In en, this message translates to:
  /// **'Analyzing loudness'**
  String get analyzingLoudness;

  /// lib/features/albums/widgets/identify_album_sheet.dart:58
  ///
  /// In en, this message translates to:
  /// **' and artwork'**
  String get andArtwork;

  /// lib/features/menu/screens/menu_screen.dart:1439
  ///
  /// In en, this message translates to:
  /// **'{arg1} and more in rotation'**
  String andMoreInRotation(Object arg1);

  /// lib/features/settings/screens/casting_settings_screen.dart:121
  ///
  /// In en, this message translates to:
  /// **'Android'**
  String get android;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:346
  ///
  /// In en, this message translates to:
  /// **'Android Audio API'**
  String get androidAudioApi;

  /// lib/services/metadata_editor_service.dart:184
  ///
  /// In en, this message translates to:
  /// **'Android blocked writing to this file. Remove and re-add the folder in Settings to grant edit access, then try again.'**
  String get androidBlockedWritingToThisFile;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:352
  ///
  /// In en, this message translates to:
  /// **'Android Developer Options — the reliable way to switch codec (in-app forcing uses a hidden system API that is blocked on stock Android)'**
  String get androidDeveloperOptionsTheReliableWay;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Android did not return a gallery path for the saved image.'**
  String get androidDidNotReturnGalleryPath;

  /// lib/features/settings/screens/uac2_settings_screen.dart:931
  ///
  /// In en, this message translates to:
  /// **'Android dock route'**
  String get androidDockRoute;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:797
  ///
  /// In en, this message translates to:
  /// **'Android-managed Rust playback path using the native Oboe backend.'**
  String get androidManagedRustPlaybackPathUsing;

  /// lib/features/settings/screens/uac2_settings_screen.dart:925
  ///
  /// In en, this message translates to:
  /// **'Android USB route'**
  String get androidUsbRoute;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:166
  ///
  /// In en, this message translates to:
  /// **'Animated Album Art'**
  String get animatedAlbumArt;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:65
  ///
  /// In en, this message translates to:
  /// **'Animation Style'**
  String get animationStyle;

  /// lib/features/settings/screens/interface_settings_screen.dart:194
  ///
  /// In en, this message translates to:
  /// **'Animation style and frequency focus'**
  String get animationStyleAndFrequencyFocus;

  /// lib/features/settings/screens/interface_settings_screen.dart:87
  ///
  /// In en, this message translates to:
  /// **'Animations'**
  String get animations;

  /// lib/features/settings/screens/settings_screen.dart:187
  ///
  /// In en, this message translates to:
  /// **'Animations and haptic feedback'**
  String get animationsAndHapticFeedback;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Animations and haptic feedback toggles.'**
  String get animationsAndHapticFeedbackToggles;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:447
  ///
  /// In en, this message translates to:
  /// **'API Key'**
  String get apiKey;

  /// lib/features/settings/screens/app_info_settings_screen.dart:598
  ///
  /// In en, this message translates to:
  /// **'App Info'**
  String get appInfo;

  /// Application name. Used by MaterialApp.onGenerateTitle and shown in the Android task switcher.
  ///
  /// In en, this message translates to:
  /// **'Flick Player'**
  String get appTitle;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:253
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:394
  ///
  /// In en, this message translates to:
  /// **'Appears in the overflow menu'**
  String get appearsInTheOverflowMenu;

  /// lib/features/albums/screens/album_detail_screen.dart:417
  ///
  /// In en, this message translates to:
  /// **'Apple Music data unavailable'**
  String get appleMusicDataUnavailable;

  /// lib/features/albums/screens/album_detail_screen.dart:416
  ///
  /// In en, this message translates to:
  /// **'Apple Music data updated'**
  String get appleMusicDataUpdated;

  /// lib/features/albums/widgets/identify_album_sheet.dart:141
  ///
  /// In en, this message translates to:
  /// **'Apple Music lookup failed. Check your connection.'**
  String get appleMusicLookupFailedCheckYour;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:168
  ///
  /// In en, this message translates to:
  /// **'Play animated covers and apply subtle zoom and glow effects to static artwork'**
  String get appleMusicMotionArtOnAlbums;

  /// lib/features/settings/screens/equalizer_screen.dart:497
  ///
  /// In en, this message translates to:
  /// **'Applied AutoEQ for {arg1}'**
  String appliedAutoeqFor(Object arg1);

  /// lib/features/settings/screens/equalizer_screen.dart:1073
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// lib/features/settings/screens/widgets/autoeq_search_sheet.dart:433
  ///
  /// In en, this message translates to:
  /// **'Apply {arg1}'**
  String apply2(Object arg1);

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:351
  ///
  /// In en, this message translates to:
  /// **'Apply Selected'**
  String get applySelected;

  /// lib/features/albums/widgets/identify_album_sheet.dart:581
  ///
  /// In en, this message translates to:
  /// **'Apply to {count, plural, =1{{count} song} other{{count} songs}}'**
  String applyTo(int count);

  /// lib/features/menu/screens/restarting_screen.dart:11
  ///
  /// In en, this message translates to:
  /// **'Applying new audio engine…'**
  String get applyingNewAudioEngine;

  /// lib/features/milestone/screens/milestones_screen.dart:505
  ///
  /// In en, this message translates to:
  /// **'Apr'**
  String get apr;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:596
  ///
  /// In en, this message translates to:
  /// **'aptX Adaptive'**
  String get aptxAdaptive;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:595
  ///
  /// In en, this message translates to:
  /// **'aptX HD'**
  String get aptxHd;

  /// lib/features/playlists/screens/playlists_screen.dart:329
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this playlist?'**
  String get areYouSureYouWantTo;

  /// lib/features/recently_played/screens/recently_played_screen.dart:198
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to clear your entire listening history? This cannot be undone.'**
  String get areYouSureYouWantTo2;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1440
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to reset all UAC2 preferences? This action cannot be undone.'**
  String get areYouSureYouWantTo3;

  /// lib/features/settings/screens/orbit_settings_screen.dart:137
  ///
  /// In en, this message translates to:
  /// **'Art Resolution'**
  String get artResolution;

  /// lib/features/albums/widgets/identify_album_sheet.dart:254
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get artist;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Artist detail'**
  String get artistDetail;

  /// lib/features/player/widgets/player_navigation.dart:45
  ///
  /// In en, this message translates to:
  /// **'Artist is not available for this song'**
  String get artistIsNotAvailableForThis;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Artist list'**
  String get artistList;

  /// lib/features/settings/screens/widget_settings_screen.dart:215
  ///
  /// In en, this message translates to:
  /// **'Artist Name'**
  String get artistName;

  /// lib/services/milestone_service.dart:226
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{artist} other{artists}}'**
  String artistUnit(int count);

  /// lib/features/artists/screens/artists_screen.dart:253
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get artists;

  /// lib/features/artists/screens/artists_screen.dart:261
  ///
  /// In en, this message translates to:
  /// **'{arg1} artists'**
  String artists2(Object arg1);

  /// lib/features/menu/screens/menu_screen.dart:887
  ///
  /// In en, this message translates to:
  /// **'Artists In Rotation'**
  String get artistsInRotation;

  /// lib/features/recap/widgets/replay_card_options.dart:12
  ///
  /// In en, this message translates to:
  /// **'Artwork'**
  String get artwork;

  /// lib/features/settings/screens/library_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Artwork Cache Limit'**
  String get artworkCacheLimit;

  /// lib/features/settings/screens/library_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Artwork cache limit: {size}'**
  String artworkCacheLimit2(Object size);

  /// lib/features/settings/screens/library_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Artwork cache unlimited'**
  String get artworkCacheLimitUnlimited;

  /// lib/features/settings/screens/library_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Could not remove {count} artwork files'**
  String artworkCachePartialClear(int count);

  /// lib/features/settings/screens/library_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Size unavailable'**
  String get artworkCacheSizeUnavailable;

  /// lib/features/settings/screens/library_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Artwork Loading'**
  String get artworkLoading;

  /// lib/features/settings/screens/library_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Full library'**
  String get artworkLoadingFullLibrary;

  /// lib/features/settings/screens/library_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Preload all covers in the background within the cache limit'**
  String get artworkLoadingFullLibrarySubtitle;

  /// lib/features/settings/screens/library_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Smart'**
  String get artworkLoadingSmart;

  /// lib/features/settings/screens/library_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Load covers for visible and playing music only'**
  String get artworkLoadingSmartSubtitle;

  /// lib/features/settings/screens/library_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Cached album art will be removed. Songs and original artwork files are kept.'**
  String get clearCachedAlbumArtGeneric;

  /// lib/features/settings/screens/library_settings_screen.dart:286
  ///
  /// In en, this message translates to:
  /// **'Artwork cache cleared'**
  String get artworkCacheCleared;

  /// lib/features/player/widgets/player_layout_sheet.dart:203
  ///
  /// In en, this message translates to:
  /// **'Artwork Card'**
  String get artworkCard;

  /// No description provided for @fluidBackground.
  ///
  /// In en, this message translates to:
  /// **'Fluid background'**
  String get fluidBackground;

  /// No description provided for @fluidBackgroundSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Uses Diffuse\'s fluid renderer. Install Diffuse to enable it'**
  String get fluidBackgroundSubtitle;

  /// No description provided for @getDiffuseForFluidBackgrounds.
  ///
  /// In en, this message translates to:
  /// **'Get Diffuse for fluid backgrounds'**
  String get getDiffuseForFluidBackgrounds;

  /// No description provided for @diffuseInstallBody.
  ///
  /// In en, this message translates to:
  /// **'Fluid backgrounds are rendered by Diffuse. Install Diffuse, then choose Fluid background again.'**
  String get diffuseInstallBody;

  /// No description provided for @getDiffuse.
  ///
  /// In en, this message translates to:
  /// **'Get Diffuse'**
  String get getDiffuse;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @installDiffuse.
  ///
  /// In en, this message translates to:
  /// **'Install Diffuse'**
  String get installDiffuse;

  /// No description provided for @installDiffuseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Unlocks Diffuse\'s fluid renderer for both player layouts'**
  String get installDiffuseSubtitle;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Artwork lookup failed (HTTP {status}).'**
  String artworkLookupFailed(int status);

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Artwork lookup returned invalid data.'**
  String get artworkLookupInvalidData;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Artwork lookup is temporarily unavailable.'**
  String get artworkLookupTemporarilyUnavailable;

  /// lib/features/player/widgets/player_layout_sheet.dart:239
  ///
  /// In en, this message translates to:
  /// **'Artwork placement'**
  String get artworkPlacement;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:288
  ///
  /// In en, this message translates to:
  /// **'Artwork Placement'**
  String get artworkPlacement2;

  /// lib/features/player/widgets/player_layout_sheet.dart:208
  ///
  /// In en, this message translates to:
  /// **'Artwork size'**
  String get artworkSize;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:239
  ///
  /// In en, this message translates to:
  /// **'Artwork Size'**
  String get artworkSize2;

  /// lib/models/song.dart:367
  ///
  /// In en, this message translates to:
  /// **'ASMR Dreams'**
  String get asmrDreams;

  /// lib/widgets/uac2/uac2_connection_manager.dart:88
  ///
  /// In en, this message translates to:
  /// **' at {arg1}kHz/{arg2}bit'**
  String atKhzBit(Object arg1, Object arg2);

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:1322
  ///
  /// In en, this message translates to:
  /// **'At least one version must stay.'**
  String get atLeastOneVersionMustStay;

  /// lib/features/settings/screens/equalizer_screen.dart:3345
  ///
  /// In en, this message translates to:
  /// **'Attack'**
  String get attack;

  /// lib/features/settings/screens/audio_settings_screen.dart:40
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get audio;

  /// lib/features/settings/screens/uac2_settings_screen.dart:714
  ///
  /// In en, this message translates to:
  /// **'Audio Focus'**
  String get audioFocus;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:215
  ///
  /// In en, this message translates to:
  /// **'Audio Format'**
  String get audioFormat;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:237
  ///
  /// In en, this message translates to:
  /// **'Audio Format is disabled'**
  String get audioFormatIsDisabled;

  /// No description provided for @audioPathSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Your audio path'**
  String get audioPathSummaryTitle;

  /// No description provided for @audioPathProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get audioPathProcessing;

  /// No description provided for @audioProcessingBypassed.
  ///
  /// In en, this message translates to:
  /// **'Supported processing bypassed'**
  String get audioProcessingBypassed;

  /// No description provided for @audioProcessingResampling.
  ///
  /// In en, this message translates to:
  /// **'Resampling active'**
  String get audioProcessingResampling;

  /// No description provided for @audioProcessingDsdToPcm.
  ///
  /// In en, this message translates to:
  /// **'DSD converted to PCM'**
  String get audioProcessingDsdToPcm;

  /// No description provided for @audioProcessingVolumeOnly.
  ///
  /// In en, this message translates to:
  /// **'Volume only'**
  String get audioProcessingVolumeOnly;

  /// No description provided for @audioProcessingDspActive.
  ///
  /// In en, this message translates to:
  /// **'DSP active'**
  String get audioProcessingDspActive;

  /// No description provided for @audioProcessingFallback.
  ///
  /// In en, this message translates to:
  /// **'Fallback route active'**
  String get audioProcessingFallback;

  /// No description provided for @audioPathChecksBitPerfectOff.
  ///
  /// In en, this message translates to:
  /// **'Bit Perfect off'**
  String get audioPathChecksBitPerfectOff;

  /// No description provided for @passthroughDisabledBySelectedMode.
  ///
  /// In en, this message translates to:
  /// **'Disabled by selected mode'**
  String get passthroughDisabledBySelectedMode;

  /// No description provided for @audioPathExplanationVolumeOnly.
  ///
  /// In en, this message translates to:
  /// **'Volume only mode is selected for Direct USB. DSP is bypassed, but Bit Perfect is deliberately disabled.'**
  String get audioPathExplanationVolumeOnly;

  /// No description provided for @audioPathExplanationDspActive.
  ///
  /// In en, this message translates to:
  /// **'DSP processing is active for Direct USB, so Bit Perfect is unavailable.'**
  String get audioPathExplanationDspActive;

  /// No description provided for @audioProcessingNotReported.
  ///
  /// In en, this message translates to:
  /// **'Not reported by this route'**
  String get audioProcessingNotReported;

  /// No description provided for @pcmConversion.
  ///
  /// In en, this message translates to:
  /// **'PCM conversion'**
  String get pcmConversion;

  /// No description provided for @audioPathChecksIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Playback checks incomplete'**
  String get audioPathChecksIncomplete;

  /// No description provided for @dsdFallbackDopVerificationFailed.
  ///
  /// In en, this message translates to:
  /// **'DoP could not be verified on this route; DSD continued as PCM conversion'**
  String get dsdFallbackDopVerificationFailed;

  /// No description provided for @dsdFallbackDopUnavailable.
  ///
  /// In en, this message translates to:
  /// **'DoP is unavailable for this route; DSD is converted to PCM'**
  String get dsdFallbackDopUnavailable;

  /// No description provided for @dsdFallbackNativeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Native DSD is unavailable for this route; using the next available mode'**
  String get dsdFallbackNativeUnavailable;

  /// No description provided for @dsdFallbackMultichannelFolddown.
  ///
  /// In en, this message translates to:
  /// **'Multichannel DSD is folded down to stereo PCM'**
  String get dsdFallbackMultichannelFolddown;

  /// No description provided for @audioPathExplanationDirectUsbPassed.
  ///
  /// In en, this message translates to:
  /// **'Direct USB playback is active. Passing checks cover configuration, format/clock lock, payload health, and transport continuity — not source-to-wire byte identity.'**
  String get audioPathExplanationDirectUsbPassed;

  /// No description provided for @audioPathExplanationDirectUsbIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Direct USB is selected, but not all playback checks have passed. Details below show what was observed.'**
  String get audioPathExplanationDirectUsbIncomplete;

  /// No description provided for @audioPathExplanationResampling.
  ///
  /// In en, this message translates to:
  /// **'This route is resampling the track. Resampling can be intentional, but this stream is not bit-perfect.'**
  String get audioPathExplanationResampling;

  /// No description provided for @audioPathExplanationDsdNative.
  ///
  /// In en, this message translates to:
  /// **'Native DSD is being sent over the active path. Passing checks do not measure source-to-wire byte identity.'**
  String get audioPathExplanationDsdNative;

  /// No description provided for @audioPathExplanationDsdDop.
  ///
  /// In en, this message translates to:
  /// **'DSD is being sent as DSD over PCM (DoP). Passing checks do not measure source-to-wire byte identity.'**
  String get audioPathExplanationDsdDop;

  /// No description provided for @audioPathExplanationDsdToPcm.
  ///
  /// In en, this message translates to:
  /// **'DSD is converted to PCM for this route. This may be needed for multichannel or device compatibility.'**
  String get audioPathExplanationDsdToPcm;

  /// No description provided for @audioPathExplanationFallback.
  ///
  /// In en, this message translates to:
  /// **'Flick is using a fallback output path. Details below show why.'**
  String get audioPathExplanationFallback;

  /// No description provided for @audioPathExplanationManaged.
  ///
  /// In en, this message translates to:
  /// **'This route is managed by Android or the device. Flick can report the selected configuration, but these checks do not cover USB payload health or source-to-wire byte identity.'**
  String get audioPathExplanationManaged;

  /// No description provided for @audioPathExplanationAndroidShared.
  ///
  /// In en, this message translates to:
  /// **'This route is managed by Android. Flick can describe the selected configuration, but cannot observe the USB payload or verify source-to-wire byte identity.'**
  String get audioPathExplanationAndroidShared;

  /// No description provided for @audioPathExplanationNoDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'No playback diagnostics are available yet. This summary will update when playback starts.'**
  String get audioPathExplanationNoDiagnostics;

  /// No description provided for @audioPathChecksPassed.
  ///
  /// In en, this message translates to:
  /// **'Checks passed'**
  String get audioPathChecksPassed;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:480
  ///
  /// In en, this message translates to:
  /// **'Audio Signal Path'**
  String get audioSignalPath;

  /// lib/features/settings/screens/support_flick_screen.dart:173
  ///
  /// In en, this message translates to:
  /// **'Audio Testing Equipment'**
  String get audioTestingEquipment;

  /// lib/features/milestone/screens/milestones_screen.dart:509
  ///
  /// In en, this message translates to:
  /// **'Aug'**
  String get aug;

  /// lib/models/song.dart:319
  ///
  /// In en, this message translates to:
  /// **'Aurora Sounds'**
  String get auroraSounds;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Authentication response missing token'**
  String get authenticationResponseMissingToken;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1224
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get auto;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1427
  ///
  /// In en, this message translates to:
  /// **'Auto Advance'**
  String get autoAdvance;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1716
  ///
  /// In en, this message translates to:
  /// **'Auto — BE-MSB default; only change if native DSD hisses'**
  String get autoBeMsbDefaultOnlyChange;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:491
  ///
  /// In en, this message translates to:
  /// **'Auto Bit-perfect for USB DACs'**
  String get autoBitPerfectForUsbDacs;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:77
  ///
  /// In en, this message translates to:
  /// **'Auto Collapse'**
  String get autoCollapse;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1689
  ///
  /// In en, this message translates to:
  /// **'Auto-fill'**
  String get autoFill;

  /// lib/features/settings/screens/interface_settings_screen.dart:137
  ///
  /// In en, this message translates to:
  /// **'Auto-Focus Search'**
  String get autoFocusSearch;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:216
  ///
  /// In en, this message translates to:
  /// **'Auto Full View'**
  String get autoFullView;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:205
  ///
  /// In en, this message translates to:
  /// **'Auto-hide Timeout'**
  String get autoHideTimeout;

  /// lib/features/settings/widgets/apple_music_settings_tile.dart:38
  ///
  /// In en, this message translates to:
  /// **'Auto-identify untagged albums'**
  String get autoIdentifyUntaggedAlbums;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1637
  ///
  /// In en, this message translates to:
  /// **'Auto (Recommended) — Uses Native DSD, DoP, or PCM conversion based on device support'**
  String get autoNativeDsdOnDapsDop;

  /// lib/widgets/uac2/uac2_connection_manager.dart:183
  ///
  /// In en, this message translates to:
  /// **'Auto-Reconnect'**
  String get autoReconnect;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:217
  ///
  /// In en, this message translates to:
  /// **'Auto-show full view after inactivity'**
  String get autoShowFullViewAfterInactivity;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:170
  ///
  /// In en, this message translates to:
  /// **'Auto-show the Spotify-style immersive full view after inactivity'**
  String get autoShowTheSpotifyStyleImmersive;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1731
  ///
  /// In en, this message translates to:
  /// **'Auto — U8 byte-interleaved (recommended)'**
  String get autoU8ByteInterleavedRecommended;

  /// lib/features/settings/screens/equalizer_screen.dart:758
  ///
  /// In en, this message translates to:
  /// **'AutoEQ headphones'**
  String get autoeqHeadphones;

  /// lib/features/settings/screens/widgets/autoeq_search_sheet.dart:188
  ///
  /// In en, this message translates to:
  /// **'AutoEQ Headphones'**
  String get autoeqHeadphones2;

  /// Inline feedback when AutoEq online lookup cannot load a preset.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load an online preset. Bundled presets still work offline; check the model name or connection.'**
  String get autoeqOnlineSearchFailed;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:311
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get automatic;

  /// Settings toggle for the album completeness overlay icon.
  ///
  /// In en, this message translates to:
  /// **'Album completeness badge'**
  String get albumCompletenessBadge;

  /// Subtitle for the album completeness badge toggle.
  ///
  /// In en, this message translates to:
  /// **'Show the status icon in the bottom-right corner of album artwork'**
  String get albumCompletenessBadgeDescription;

  /// lib/features/settings/screens/app_info_settings_screen.dart:173
  ///
  /// In en, this message translates to:
  /// **'Automatic Update Checks'**
  String get automaticUpdateChecks;

  /// lib/features/settings/screens/interface_settings_screen.dart:138
  ///
  /// In en, this message translates to:
  /// **'Automatically open keyboard when switching to search'**
  String get automaticallyOpenKeyboardWhenSwitchingTo;

  /// lib/features/settings/screens/queue_settings_screen.dart:73
  ///
  /// In en, this message translates to:
  /// **'Autoplay on Queue End'**
  String get autoplayOnQueueEnd;

  /// lib/features/settings/screens/casting_settings_screen.dart:70
  ///
  /// In en, this message translates to:
  /// **'Available Devices'**
  String get availableDevices;

  /// lib/features/settings/screens/equalizer_screen.dart:2405
  ///
  /// In en, this message translates to:
  /// **'B{arg1}'**
  String b(Object arg1);

  /// lib/features/onboarding/widgets/tutorial_overlay.dart:338
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// lib/widgets/common/offline_notice.dart:137
  ///
  /// In en, this message translates to:
  /// **'Back online'**
  String get backOnline;

  /// lib/features/player/screens/full_player_screen.dart:731
  ///
  /// In en, this message translates to:
  /// **'Back to Latch'**
  String get backToLocker;

  /// lib/features/recap/screens/replay_studio_screen.dart:298
  ///
  /// In en, this message translates to:
  /// **'Back to Replay'**
  String get backToReplay;

  /// lib/features/settings/screens/uac2_settings_screen.dart:632
  ///
  /// In en, this message translates to:
  /// **'Backend'**
  String get backend;

  /// lib/features/settings/screens/widget_settings_screen.dart:155
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get background;

  /// No description provided for @blurGradient.
  ///
  /// In en, this message translates to:
  /// **'Blur gradient'**
  String get blurGradient;

  /// No description provided for @blurGradientHint.
  ///
  /// In en, this message translates to:
  /// **'Blurred artwork fades toward the song details.'**
  String get blurGradientHint;

  /// No description provided for @blackGradient.
  ///
  /// In en, this message translates to:
  /// **'Black gradient'**
  String get blackGradient;

  /// No description provided for @blackGradientHint.
  ///
  /// In en, this message translates to:
  /// **'A deep black scrim keeps the classic look.'**
  String get blackGradientHint;

  /// No description provided for @albumArtColorGradient.
  ///
  /// In en, this message translates to:
  /// **'Album art color'**
  String get albumArtColorGradient;

  /// No description provided for @albumArtColorGradientHint.
  ///
  /// In en, this message translates to:
  /// **'Tint the card with colors sampled from the cover.'**
  String get albumArtColorGradientHint;

  /// No description provided for @cardBackground.
  ///
  /// In en, this message translates to:
  /// **'Card background'**
  String get cardBackground;

  /// No description provided for @colorGradient.
  ///
  /// In en, this message translates to:
  /// **'Color gradient'**
  String get colorGradient;

  /// lib/features/settings/widgets/mini_player_customization.dart:197
  ///
  /// In en, this message translates to:
  /// **'Background Opacity'**
  String get backgroundOpacity;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:49
  ///
  /// In en, this message translates to:
  /// **'Background Playback Anchor'**
  String get backgroundPlaybackAnchor;

  /// lib/features/settings/screens/equalizer_screen.dart:3563
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// lib/features/settings/screens/equalizer_screen.dart:3515
  ///
  /// In en, this message translates to:
  /// **'Balance {arg1}'**
  String balance2(Object arg1);

  /// lib/features/settings/screens/equalizer_screen.dart:3550
  ///
  /// In en, this message translates to:
  /// **'Balance, tempo, damp, filter, delays, size, mix, and extra spread controls.'**
  String get balanceTempoDampFilterDelaysSize;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:505
  ///
  /// In en, this message translates to:
  /// **'Balanced bitrate (660 kbps)'**
  String get balancedQualityAndStability;

  /// lib/widgets/equalizer/interactive_eq_graph.dart:211
  ///
  /// In en, this message translates to:
  /// **'Band'**
  String get band;

  /// lib/features/settings/screens/equalizer_screen.dart:1822
  ///
  /// In en, this message translates to:
  /// **'Band Controls'**
  String get bandControls;

  /// lib/features/settings/screens/equalizer_screen.dart:2240
  ///
  /// In en, this message translates to:
  /// **'Band Editors'**
  String get bandEditors;

  /// lib/providers/equalizer_provider.dart:37
  ///
  /// In en, this message translates to:
  /// **'Band Pass'**
  String get bandPass;

  /// lib/features/settings/screens/equalizer_screen.dart:2578
  ///
  /// In en, this message translates to:
  /// **'Band {arg1}  •  {arg2}'**
  String bandU2022(Object arg1, Object arg2);

  /// lib/features/settings/screens/equalizer_screen.dart:2178
  ///
  /// In en, this message translates to:
  /// **'{arg1}/31 bands'**
  String bands(Object arg1);

  /// lib/widgets/equalizer/interactive_eq_graph.dart:294
  ///
  /// In en, this message translates to:
  /// **'{activeCount}/{arg1} bands active'**
  String bandsActive(Object activeCount, Object arg1);

  /// lib/features/settings/screens/equalizer_screen.dart:1749
  ///
  /// In en, this message translates to:
  /// **'{adjustedBands} bands adjusted'**
  String bandsAdjusted(Object adjustedBands);

  /// lib/widgets/equalizer/interactive_eq_graph.dart:291
  ///
  /// In en, this message translates to:
  /// **'{adjustedCount}/{arg1} bands adjusted'**
  String bandsAdjusted2(Object adjustedCount, Object arg1);

  /// lib/features/settings/screens/widgets/autoeq_search_sheet.dart:366
  ///
  /// In en, this message translates to:
  /// **'{arg1} bands · preamp {arg2} dB · {arg3}'**
  String bandsPreampDb(Object arg1, Object arg2, Object arg3);

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:258
  ///
  /// In en, this message translates to:
  /// **'Bar Height'**
  String get barHeight;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:70
  ///
  /// In en, this message translates to:
  /// **'Bars'**
  String get bars;

  /// lib/features/settings/screens/orbit_settings_screen.dart:80
  ///
  /// In en, this message translates to:
  /// **'Base album-art size for each song card'**
  String get baseAlbumArtSizeForEach;

  /// lib/features/settings/screens/equalizer_screen.dart:1665
  ///
  /// In en, this message translates to:
  /// **'Bass'**
  String get bass;

  /// lib/features/settings/screens/equalizer_screen.dart:1639
  ///
  /// In en, this message translates to:
  /// **'Bass, Mid & Treble'**
  String get bassMidTreble;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:156
  ///
  /// In en, this message translates to:
  /// **'Bass + Treble'**
  String get bassTreble;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:117
  ///
  /// In en, this message translates to:
  /// **'{battery}% battery'**
  String battery(Object battery);

  /// Optional visual script preference, shown only when the UI is Taglish.
  ///
  /// In en, this message translates to:
  /// **'Baybayin labels'**
  String get baybayinHeadings;

  /// Explains the limited, opt-in scope of Baybayin headings.
  ///
  /// In en, this message translates to:
  /// **'Experimental: curated headings, browse shortcuts and navigation labels. Accessibility labels stay in Latin script.'**
  String get baybayinHeadingsDescription;

  /// Language selector notice that the Taglish copy is a draft for review.
  ///
  /// In en, this message translates to:
  /// **'Tagalog + English mix. Draft copy for review.'**
  String get baybayinPilotDescription;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1722
  ///
  /// In en, this message translates to:
  /// **'BE-LSB — big-endian subslot, LSB first'**
  String get beLsbBigEndianSubslotLsb;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1718
  ///
  /// In en, this message translates to:
  /// **'BE-MSB — big-endian subslot, MSB first (default)'**
  String get beMsbBigEndianSubslotMsb;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1827
  ///
  /// In en, this message translates to:
  /// **'BE-MSB packing — the default wire convention'**
  String get beMsbPackingTheDefaultWire;

  /// lib/features/player/screens/lyrics_sync_screen.dart:499
  ///
  /// In en, this message translates to:
  /// **'Beside the song'**
  String get besideTheSong;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1832
  ///
  /// In en, this message translates to:
  /// **'Big-endian 32-bit subslot, MSB-first bits'**
  String get bigEndian32BitSubslotMsb;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1842
  ///
  /// In en, this message translates to:
  /// **'Big-endian subslot, LSB-first (bit-reversed) bits'**
  String get bigEndianSubslotLsbFirstBit;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1361
  ///
  /// In en, this message translates to:
  /// **'{depth}bit'**
  String bit(Object depth);

  /// lib/features/player/widgets/bit_perfect_indicator.dart:612
  ///
  /// In en, this message translates to:
  /// **'Bit depth'**
  String get bitDepth;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1350
  ///
  /// In en, this message translates to:
  /// **'Bit Depth'**
  String get bitDepth2;

  /// lib/features/settings/screens/uac2_settings_screen.dart:569
  ///
  /// In en, this message translates to:
  /// **'Bit Depths'**
  String get bitDepths;

  /// lib/features/player/widgets/bit_perfect_capsule.dart:144
  ///
  /// In en, this message translates to:
  /// **'BIT-PERFECT'**
  String get bitPerfect;

  /// Compact player playback status badge for verified bit-perfect output
  ///
  /// In en, this message translates to:
  /// **'Bit-Perfect'**
  String get bitPerfectBadge;

  /// Compact player playback status badge for active resampling or DSD-to-PCM conversion
  ///
  /// In en, this message translates to:
  /// **'Processed'**
  String get processedBadge;

  /// File info layout
  ///
  /// In en, this message translates to:
  /// **'File info layout'**
  String get fileInfoLayout;

  /// Stacked
  ///
  /// In en, this message translates to:
  /// **'Stacked'**
  String get fileInfoStacked;

  /// Stacked (flipped)
  ///
  /// In en, this message translates to:
  /// **'Stacked (flipped)'**
  String get fileInfoStackedFlipped;

  /// Inline
  ///
  /// In en, this message translates to:
  /// **'Inline'**
  String get fileInfoInline;

  /// Badge size
  ///
  /// In en, this message translates to:
  /// **'Badge size'**
  String get fileBadgeSize;

  /// Format badge
  ///
  /// In en, this message translates to:
  /// **'Format badge'**
  String get formatBadge;

  /// Rate badge
  ///
  /// In en, this message translates to:
  /// **'Rate badge'**
  String get rateBadge;

  /// Playback status
  ///
  /// In en, this message translates to:
  /// **'Playback status'**
  String get playbackStatusBadge;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:420
  ///
  /// In en, this message translates to:
  /// **'Bit-perfect mode'**
  String get bitPerfect2;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:366
  ///
  /// In en, this message translates to:
  /// **'Bit-Perfect Capsule'**
  String get bitPerfectCapsule;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:459
  ///
  /// In en, this message translates to:
  /// **'Bit-perfect (DAP Internal)'**
  String get bitPerfectDapInternal;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:474
  ///
  /// In en, this message translates to:
  /// **'Bit-perfect (DAP Internal) is off — Flick’s processing is active.'**
  String get bitPerfectDapInternalDisabledSoftware;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:473
  ///
  /// In en, this message translates to:
  /// **'Bit-perfect (DAP Internal) is on — supported processing is bypassed.'**
  String get bitPerfectDapInternalEnabledAll;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:437
  ///
  /// In en, this message translates to:
  /// **'Bit-perfect enabled — parametric EQ is bypassed on the direct USB path. Restart the app to apply playback changes.'**
  String get bitPerfectEnabledParametricEqIs;

  /// lib/features/menu/screens/menu_screen.dart:512
  ///
  /// In en, this message translates to:
  /// **'Bit-perfect (USB DAC)'**
  String get bitPerfectUsbDac;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:426
  ///
  /// In en, this message translates to:
  /// **'Bit-perfect (USB DAC) could not be enabled. Check the USB diagnostics for the failure reason.'**
  String get bitPerfectUsbDacCouldNot;

  /// lib/widgets/uac2/usb_bit_perfect_prompt.dart:274
  ///
  /// In en, this message translates to:
  /// **'Bit-perfect (USB DAC) could not be enabled for {arg1}. Check the USB diagnostics.'**
  String bitPerfectUsbDacCouldNot2(Object arg1);

  /// lib/widgets/uac2/usb_bit_perfect_prompt.dart:273
  ///
  /// In en, this message translates to:
  /// **'Bit-perfect (USB DAC) enabled for {arg1}.'**
  String bitPerfectUsbDacEnabledFor(Object arg1);

  /// lib/features/player/widgets/bit_perfect_indicator.dart:490
  ///
  /// In en, this message translates to:
  /// **'Playback checks passed'**
  String get bitPerfectVerified;

  /// No description provided for @verificationStage.
  ///
  /// In en, this message translates to:
  /// **'Verification stage'**
  String get verificationStage;

  /// No description provided for @evidenceScope.
  ///
  /// In en, this message translates to:
  /// **'Evidence scope'**
  String get evidenceScope;

  /// No description provided for @configurationPlusHealth.
  ///
  /// In en, this message translates to:
  /// **'Configuration + signal health'**
  String get configurationPlusHealth;

  /// No description provided for @configurationOnly.
  ///
  /// In en, this message translates to:
  /// **'Configuration only'**
  String get configurationOnly;

  /// No description provided for @sourceToWireIdentity.
  ///
  /// In en, this message translates to:
  /// **'Source-to-wire identity'**
  String get sourceToWireIdentity;

  /// No description provided for @notMeasured.
  ///
  /// In en, this message translates to:
  /// **'Not measured'**
  String get notMeasured;

  /// No description provided for @verificationStageIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get verificationStageIdle;

  /// No description provided for @verificationStageNotEligible.
  ///
  /// In en, this message translates to:
  /// **'Not eligible'**
  String get verificationStageNotEligible;

  /// No description provided for @verificationStageConfigured.
  ///
  /// In en, this message translates to:
  /// **'Configured'**
  String get verificationStageConfigured;

  /// No description provided for @verificationStageFormatClockLocked.
  ///
  /// In en, this message translates to:
  /// **'Format and clock locked'**
  String get verificationStageFormatClockLocked;

  /// No description provided for @verificationStagePayloadHealthy.
  ///
  /// In en, this message translates to:
  /// **'Payload healthy'**
  String get verificationStagePayloadHealthy;

  /// No description provided for @verificationStageTransportContinuous.
  ///
  /// In en, this message translates to:
  /// **'Transport continuous'**
  String get verificationStageTransportContinuous;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1768
  ///
  /// In en, this message translates to:
  /// **'16-bit subslots: LL|RR per frame'**
  String get bitSubslotsLlRrPer;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1763
  ///
  /// In en, this message translates to:
  /// **'32-bit subslots: LLLL|RRRR per frame (legacy)'**
  String get bitSubslotsLlllRrrrPer;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:503
  ///
  /// In en, this message translates to:
  /// **'Bitrate adjusts to signal quality'**
  String get bitrateAdjustsToSignalQuality;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:683
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get blocked;

  /// lib/features/settings/screens/widget_settings_screen.dart:283
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get blue;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:225
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get bluetooth;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:558
  ///
  /// In en, this message translates to:
  /// **'Bluetooth codec info'**
  String get bluetoothCodecInfo;

  /// lib/features/settings/screens/uac2_settings_screen.dart:929
  ///
  /// In en, this message translates to:
  /// **'Bluetooth output'**
  String get bluetoothOutput;

  /// lib/models/album_color_mode.dart:39
  ///
  /// In en, this message translates to:
  /// **'Bold, saturated colors from album art.'**
  String get boldSaturatedColorsFromAlbumArt;

  /// lib/features/settings/screens/audio_settings_screen.dart:121
  ///
  /// In en, this message translates to:
  /// **'Boost beyond 100% (up to 200%)'**
  String get boostBeyond100UpTo200;

  /// lib/features/settings/widgets/mini_player_customization.dart:208
  ///
  /// In en, this message translates to:
  /// **'Border'**
  String get border;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:873
  ///
  /// In en, this message translates to:
  /// **'Both bit-perfect options are off on this DAP, so Standard (just_audio) is unavailable. You can still use Flick\'s High Quality Engine or Flick\'s Bit-Perfect Engine.'**
  String get bothBitPerfectOptionsAreOff;

  /// lib/features/recap/screens/replay_studio_screen.dart:628
  ///
  /// In en, this message translates to:
  /// **'Bottom'**
  String get bottom;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:27
  ///
  /// In en, this message translates to:
  /// **'Bottom Bar'**
  String get bottomBar;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:142
  ///
  /// In en, this message translates to:
  /// **'Bottom Bar Always Visible'**
  String get bottomBarAlwaysVisible;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:225
  ///
  /// In en, this message translates to:
  /// **'Bottom Bar Width'**
  String get bottomBarWidth;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:169
  ///
  /// In en, this message translates to:
  /// **'Bouncy'**
  String get bouncy;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Browse all artists in your library. Tap an artist to see their albums and tracks.'**
  String get browseAllArtistsInYour;

  /// lib/features/albums/screens/albums_screen.dart:348
  ///
  /// In en, this message translates to:
  /// **'Browse by artwork, open any album, and jump straight into the tracklist.'**
  String get browseByArtworkOpenAnyAlbum;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Browse by folder'**
  String get browseByFolder;

  /// lib/features/menu/screens/menu_screen.dart:1033
  ///
  /// In en, this message translates to:
  /// **'Browse More'**
  String get browseMore;

  /// lib/features/settings/screens/settings_screen.dart:238
  ///
  /// In en, this message translates to:
  /// **'Browse the full controls guide'**
  String get browseTheFullControlsGuide;

  /// lib/features/menu/screens/menu_screen.dart:1438
  ///
  /// In en, this message translates to:
  /// **'Browse your artist library'**
  String get browseYourArtistLibrary;

  /// lib/features/artists/screens/artists_screen.dart:378
  ///
  /// In en, this message translates to:
  /// **'Browse your artists, explore their discographies, and play their tracks.'**
  String get browseYourArtistsExploreTheirDiscographies;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Browsing your library'**
  String get browsingYourLibrary;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1024
  ///
  /// In en, this message translates to:
  /// **'Buffer'**
  String get buffer;

  /// lib/core/constants/app_constants.dart:6
  ///
  /// In en, this message translates to:
  /// **'{kAppVersion} (build {kAppBuild})'**
  String build(Object kAppVersion, Object kAppBuild);

  /// lib/features/settings/screens/app_info_settings_screen.dart:655
  ///
  /// In en, this message translates to:
  /// **'Build Flavor'**
  String get buildFlavor;

  /// lib/features/settings/screens/app_info_settings_screen.dart:83
  ///
  /// In en, this message translates to:
  /// **'full — direct download build'**
  String get buildFlavorFull;

  /// lib/features/settings/screens/app_info_settings_screen.dart:84
  ///
  /// In en, this message translates to:
  /// **'play — Google Play build'**
  String get buildFlavorPlay;

  /// lib/features/menu/screens/menu_screen.dart:2252
  ///
  /// In en, this message translates to:
  /// **'Building your music home'**
  String get buildingYourMusicHome;

  /// lib/features/settings/screens/equalizer_screen.dart:766
  ///
  /// In en, this message translates to:
  /// **'Built-in'**
  String get builtIn;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:274
  ///
  /// In en, this message translates to:
  /// **'Button Spacing'**
  String get buttonSpacing;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:110
  ///
  /// In en, this message translates to:
  /// **'Buttons'**
  String get buttons;

  /// Buy Me a Coffee donation option label on the Support Flick screen.
  ///
  /// In en, this message translates to:
  /// **'Buy Me a Coffee'**
  String get buyMeACoffee;

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:726
  ///
  /// In en, this message translates to:
  /// **'\"{arg1}\" by {arg2}'**
  String by(Object arg1, Object arg2);

  /// lib/features/settings/screens/uac2_preferences_screen.dart:461
  ///
  /// In en, this message translates to:
  /// **'Send supported audio through the native DAP internal path without Flick’s EQ, dynamics, crossfade, or speed processing. Turn off to use those tools. Turning off Bit-perfect (USB DAC) also disables this.'**
  String get bypassAllDspEqDynamicsCrossfade;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1773
  ///
  /// In en, this message translates to:
  /// **'Byte-interleaved: LRLR stream'**
  String get byteInterleavedLrlrStream;

  /// lib/features/settings/screens/library_settings_screen.dart:2133
  ///
  /// In en, this message translates to:
  /// **'Cache waveforms and loudness for all songs'**
  String get cacheWaveformsAndLoudnessForAll;

  /// lib/features/settings/screens/library_settings_screen.dart:272
  ///
  /// In en, this message translates to:
  /// **'Cached album art ({arg1}) will be removed. Artwork reloads automatically as you browse.'**
  String cachedAlbumArtWillBeRemoved(Object arg1);

  /// lib/features/settings/screens/library_settings_screen.dart:402
  ///
  /// In en, this message translates to:
  /// **'Cached WAV conversions ({size}) will be removed. Files convert again on next playback.'**
  String cachedWavConversionsWillBeRemoved(Object size);

  /// lib/features/settings/screens/library_settings_screen.dart:250
  ///
  /// In en, this message translates to:
  /// **'Calculating size...'**
  String get calculatingSize;

  /// lib/models/song.dart:313
  ///
  /// In en, this message translates to:
  /// **'Calm Frequencies'**
  String get calmFrequencies;

  /// lib/features/recap/screens/replay_studio_screen.dart:404
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get camera;

  /// lib/features/recap/screens/replay_studio_screen.dart:146
  ///
  /// In en, this message translates to:
  /// **'Camera access is needed. You can enable it in Android settings.'**
  String get cameraAccessIsNeededYouCan;

  /// lib/features/settings/screens/privacy_policy_screen.dart:46
  ///
  /// In en, this message translates to:
  /// **'Camera and photo library access is used solely for the Flick Replay feature to create custom poster backgrounds for listening recap posters. Photos are only used at your explicit request and remain entirely on your device. No images are uploaded or transmitted.'**
  String get cameraAndPhotoLibraryAccessIs;

  /// lib/features/settings/screens/privacy_policy_screen.dart:44
  ///
  /// In en, this message translates to:
  /// **'Camera and Photos'**
  String get cameraAndPhotos;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:1150
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// lib/features/settings/screens/interface_settings_screen.dart:224
  ///
  /// In en, this message translates to:
  /// **'Cap at 60Hz — balanced smoothness and battery'**
  String get capAt60hzBalancedSmoothnessAnd;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1027
  ///
  /// In en, this message translates to:
  /// **'cap {arg1} ms'**
  String capMs(Object arg1);

  /// lib/features/settings/screens/uac2_settings_screen.dart:82
  ///
  /// In en, this message translates to:
  /// **'Capabilities'**
  String get capabilities;

  /// lib/features/settings/screens/uac2_settings_screen.dart:529
  ///
  /// In en, this message translates to:
  /// **'Capabilities not available'**
  String get capabilitiesNotAvailable;

  /// lib/features/settings/screens/uac2_settings_screen.dart:625
  ///
  /// In en, this message translates to:
  /// **'Capability State'**
  String get capabilityState;

  /// lib/features/settings/screens/orbit_settings_screen.dart:79
  ///
  /// In en, this message translates to:
  /// **'Card Size'**
  String get cardSize;

  /// lib/features/settings/screens/orbit_settings_screen.dart:91
  ///
  /// In en, this message translates to:
  /// **'Card Width'**
  String get cardWidth;

  /// lib/features/player/widgets/player_action_button_row.dart:843
  ///
  /// In en, this message translates to:
  /// **'Cast'**
  String get cast;

  /// lib/features/settings/screens/casting_settings_screen.dart:66
  ///
  /// In en, this message translates to:
  /// **'Casting'**
  String get casting;

  /// lib/features/player/widgets/player_action_button_row.dart:843
  ///
  /// In en, this message translates to:
  /// **'Casting — tap to manage'**
  String get castingTapToManage;

  /// Snack bar shown after starting a cast session.
  ///
  /// In en, this message translates to:
  /// **'Casting to {deviceName}'**
  String castingTo(Object deviceName);

  /// lib/features/settings/screens/casting_settings_screen.dart:54
  ///
  /// In en, this message translates to:
  /// **'Casting to {arg1}'**
  String castingTo2(Object arg1);

  /// lib/models/shuffle_mode.dart:14
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// lib/features/settings/screens/equalizer_screen.dart:3420
  ///
  /// In en, this message translates to:
  /// **'Ceiling'**
  String get ceiling;

  /// lib/features/settings/screens/lyrics_settings_screen.dart:68
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get center;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:193
  ///
  /// In en, this message translates to:
  /// **'Center the title and info in the detail header'**
  String get centerTheTitleAndInfoIn;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:192
  ///
  /// In en, this message translates to:
  /// **'Centered Header Title'**
  String get centeredHeaderTitle;

  /// lib/features/settings/widgets/mini_player_customization.dart:91
  ///
  /// In en, this message translates to:
  /// **'Centered; widens to fit your controls'**
  String get centeredWidensToFitYourControls;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Central transport controls. Previous restarts the track if you\\\'re past 3 seconds in.'**
  String get centralTransportControlsPreviousRestarts;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:621
  ///
  /// In en, this message translates to:
  /// **'{channels} ch'**
  String ch(Object channels);

  /// lib/features/player/widgets/bit_perfect_indicator.dart:932
  ///
  /// In en, this message translates to:
  /// **'{ch} ch'**
  String ch2(Object ch);

  /// lib/features/settings/screens/uac2_preferences_screen.dart:273
  ///
  /// In en, this message translates to:
  /// **'{arg1} / {arg2}ch'**
  String ch3(Object arg1, Object arg2);

  /// lib/features/playlists/screens/playlists_screen.dart:610
  ///
  /// In en, this message translates to:
  /// **'Change cover'**
  String get changeCover;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1234
  ///
  /// In en, this message translates to:
  /// **'Changing sample rate, bit depth, or channel handling can resample songs and may affect pitch, speed, or stability on some devices.'**
  String get changingSampleRateBitDepthOr;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:620
  ///
  /// In en, this message translates to:
  /// **'Channels'**
  String get channels;

  /// lib/features/settings/screens/uac2_settings_screen.dart:660
  ///
  /// In en, this message translates to:
  /// **'{arg1} channels'**
  String channels2(Object arg1);

  /// lib/widgets/uac2/uac2_stream_config.dart:185
  ///
  /// In en, this message translates to:
  /// **'{ch} channels'**
  String channels3(Object ch);

  /// lib/features/settings/screens/app_info_settings_screen.dart:609
  ///
  /// In en, this message translates to:
  /// **'Check Again'**
  String get checkAgain;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:1265
  ///
  /// In en, this message translates to:
  /// **'Check the versions you want to keep — unchecked ones will be removed from your library. At least one must stay.'**
  String get checkTheVersionsYouWantTo;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:321
  ///
  /// In en, this message translates to:
  /// **'Check versions to keep — unchecked will be removed'**
  String get checkVersionsToKeepUncheckedWill;

  /// lib/features/settings/screens/library_settings_screen.dart:1118
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get checking;

  /// lib/features/settings/screens/app_info_settings_screen.dart:133
  ///
  /// In en, this message translates to:
  /// **'Checking for Updates'**
  String get checkingForUpdates;

  /// lib/features/settings/screens/app_info_settings_screen.dart:608
  ///
  /// In en, this message translates to:
  /// **'Checking for Updates...'**
  String get checkingForUpdates2;

  /// lib/features/settings/screens/privacy_policy_screen.dart:79
  ///
  /// In en, this message translates to:
  /// **'Children\'s Privacy'**
  String get childrenSPrivacy;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:968
  ///
  /// In en, this message translates to:
  /// **'Choose Action'**
  String get chooseAction;

  /// lib/features/menu/screens/menu_screen.dart:464
  ///
  /// In en, this message translates to:
  /// **'Choose Audio Engine'**
  String get chooseAudioEngine;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Choose from built-in presets (Flat, Bass Boost, Treble Boost, Vocal, etc.) or save your own.'**
  String get chooseFromBuiltInPresets;

  /// lib/features/player/screens/lyrics_sync_screen.dart:494
  ///
  /// In en, this message translates to:
  /// **'Choose location…'**
  String get chooseLocationU2026;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:1178
  ///
  /// In en, this message translates to:
  /// **'Choose which to keep'**
  String get chooseWhichToKeep;

  /// lib/features/settings/screens/casting_settings_screen.dart:46
  ///
  /// In en, this message translates to:
  /// **'Chromecast'**
  String get chromecast;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:112
  ///
  /// In en, this message translates to:
  /// **'Circular dots — radius follows amplitude'**
  String get circularDotsRadiusFollowsAmplitude;

  /// lib/models/song.dart:331
  ///
  /// In en, this message translates to:
  /// **'City Beats'**
  String get cityBeats;

  /// lib/features/settings/screens/uac2_settings_screen.dart:703
  ///
  /// In en, this message translates to:
  /// **'Claimed by Flick'**
  String get claimedByFlick;

  /// lib/models/progress_bar_style.dart:27
  ///
  /// In en, this message translates to:
  /// **'Clean straight line with precision scrubbing.'**
  String get cleanStraightLineWithPrecisionScrubbing;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1214
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// lib/features/queue/screens/queue_screen.dart:434
  ///
  /// In en, this message translates to:
  /// **'Clear All'**
  String get clearAll;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:558
  ///
  /// In en, this message translates to:
  /// **'Clear all UAC2 settings'**
  String get clearAllUac2Settings;

  /// lib/features/settings/screens/library_settings_screen.dart:270
  ///
  /// In en, this message translates to:
  /// **'Clear Artwork Cache?'**
  String get clearArtworkCache;

  /// lib/features/settings/screens/library_settings_screen.dart:2162
  ///
  /// In en, this message translates to:
  /// **'Clear Artwork Cache'**
  String get clearArtworkCache2;

  /// lib/features/settings/screens/library_settings_screen.dart:2176
  ///
  /// In en, this message translates to:
  /// **'Clear Converted Audio'**
  String get clearConvertedAudio;

  /// lib/features/settings/screens/library_settings_screen.dart:400
  ///
  /// In en, this message translates to:
  /// **'Clear Converted Audio Cache?'**
  String get clearConvertedAudioCache;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:807
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// lib/features/recently_played/screens/recently_played_screen.dart:196
  ///
  /// In en, this message translates to:
  /// **'Clear History'**
  String get clearHistory;

  /// lib/features/settings/screens/logs_screen.dart:230
  ///
  /// In en, this message translates to:
  /// **'Clear logs?'**
  String get clearLogs;

  /// lib/features/settings/screens/interface_settings_screen.dart:174
  ///
  /// In en, this message translates to:
  /// **'Clear the counter and any unlocked streak milestones'**
  String get clearTheCounterAndAnyUnlocked;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1594
  ///
  /// In en, this message translates to:
  /// **'Clear Word'**
  String get clearWord;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1418
  ///
  /// In en, this message translates to:
  /// **'Clear Words'**
  String get clearWords;

  /// lib/features/settings/screens/library_settings_screen.dart:249
  ///
  /// In en, this message translates to:
  /// **'Clearing...'**
  String get clearing;

  /// lib/features/milestone/screens/milestones_screen.dart:224
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// lib/features/recap/screens/replay_studio_screen.dart:473
  ///
  /// In en, this message translates to:
  /// **'Close preview'**
  String get closePreview;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:144
  ///
  /// In en, this message translates to:
  /// **'Codec applied: {arg1}'**
  String codecApplied(Object arg1);

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:341
  ///
  /// In en, this message translates to:
  /// **'Codec Control'**
  String get codecControl;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:152
  ///
  /// In en, this message translates to:
  /// **'Codec forcing unavailable on this device — set it via Developer Options → Bluetooth Audio Codec.'**
  String get codecForcingUnavailableOnThisDevice;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:444
  ///
  /// In en, this message translates to:
  /// **'Codec Info'**
  String get codecInfo;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:336
  ///
  /// In en, this message translates to:
  /// **'Codec & Audio'**
  String get codecU0026Audio;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:91
  ///
  /// In en, this message translates to:
  /// **'Collapse After'**
  String get collapseAfter;

  /// lib/features/settings/widgets/mini_player_customization.dart:334
  ///
  /// In en, this message translates to:
  /// **'Collapsed'**
  String get collapsed;

  /// lib/features/albums/screens/albums_screen.dart:490
  ///
  /// In en, this message translates to:
  /// **'Collection'**
  String get collection;

  /// lib/features/player/widgets/share/share_template.dart:9
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get color;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1664
  ///
  /// In en, this message translates to:
  /// **'Coming Soon'**
  String get comingSoon;

  /// Metadata sheet row label for the file's read-only COMMENT tag.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get comment;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1213
  ///
  /// In en, this message translates to:
  /// **'Compatibility'**
  String get compatibility;

  /// lib/features/settings/screens/equalizer_screen.dart:668
  ///
  /// In en, this message translates to:
  /// **'Compatible with Poweramp EQ'**
  String get compatibleWithPowerampEq;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:393
  ///
  /// In en, this message translates to:
  /// **'Completely hidden from the bottom bar'**
  String get completelyHiddenFromTheBottomBar;

  /// lib/features/settings/screens/equalizer_screen.dart:3303
  ///
  /// In en, this message translates to:
  /// **'Compressor'**
  String get compressor;

  /// lib/features/settings/screens/equalizer_screen.dart:3263
  ///
  /// In en, this message translates to:
  /// **'Compressor off'**
  String get compressorOff;

  /// lib/features/settings/screens/equalizer_screen.dart:3263
  ///
  /// In en, this message translates to:
  /// **'Compressor on'**
  String get compressorOn;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Configure default style and sensitivity in Settings → Visualizer.'**
  String get configureDefaultStyleAndSensitivity;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Configure lyrics saving and fetching behavior.'**
  String get configureLyricsSavingAndFetching;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Configure swipe behavior in Settings → Player Layout → Mini Player Swipe.'**
  String get configureSwipeBehaviorInSettings;

  /// lib/features/settings/screens/audio_settings_screen.dart:50
  ///
  /// In en, this message translates to:
  /// **'Configure USB DAC/AMP devices'**
  String get configureUsbDacAmpDevices;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Configure widget appearance and shown controls in Settings → Widgets.'**
  String get configureWidgetAppearanceAndShown;

  /// lib/features/settings/screens/settings_screen.dart:312
  ///
  /// In en, this message translates to:
  /// **'Configure your music experience'**
  String get configureYourMusicExperience;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:785
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connect;

  /// lib/features/settings/screens/network_sources_screen.dart:155
  ///
  /// In en, this message translates to:
  /// **'Connect a music server'**
  String get connectAMusicServer;

  /// lib/features/settings/screens/network_sources_screen.dart:199
  ///
  /// In en, this message translates to:
  /// **'Connect a Subsonic, Jellyfin, WebDAV, or UPnP server to stream your remote library.'**
  String get connectASubsonicJellyfinWebdavUpnp;

  /// lib/features/settings/screens/uac2_settings_screen.dart:296
  ///
  /// In en, this message translates to:
  /// **'Connect a USB DAC or audio interface'**
  String get connectAUsbDacOrAudio;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:651
  ///
  /// In en, this message translates to:
  /// **'Connect ListenBrainz'**
  String get connectListenbrainz;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:979
  ///
  /// In en, this message translates to:
  /// **'Connect to scrobble your listening history'**
  String get connectToScrobbleYourListeningHistory;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:356
  ///
  /// In en, this message translates to:
  /// **'Connect to scrobble your music'**
  String get connectToScrobbleYourMusic;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:481
  ///
  /// In en, this message translates to:
  /// **'Connect to submit your listening history'**
  String get connectToSubmitYourListeningHistory;

  /// lib/features/settings/screens/app_info_settings_screen.dart:80
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to check for updates.'**
  String get connectToTheInternetToCheck;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:110
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connected;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:888
  ///
  /// In en, this message translates to:
  /// **'Connected Account'**
  String get connectedAccount;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:770
  ///
  /// In en, this message translates to:
  /// **'Connected as {username}'**
  String connectedAs(Object username);

  /// lib/features/settings/screens/uac2_settings_screen.dart:901
  ///
  /// In en, this message translates to:
  /// **'Connecting'**
  String get connecting;

  /// lib/features/settings/screens/network_server_edit_screen.dart:428
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get connection;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:244
  ///
  /// In en, this message translates to:
  /// **'Connection Behavior'**
  String get connectionBehavior;

  /// lib/features/settings/screens/network_server_edit_screen.dart:355
  ///
  /// In en, this message translates to:
  /// **'Connection Failed — Retry'**
  String get connectionFailedRetry;

  /// lib/widgets/uac2/uac2_connection_manager.dart:140
  ///
  /// In en, this message translates to:
  /// **'Connection Management'**
  String get connectionManagement;

  /// Connection notice visibility setting in Interface settings
  ///
  /// In en, this message translates to:
  /// **'Connection notices'**
  String get connectionNotices;

  /// Description of the connection notice visibility setting
  ///
  /// In en, this message translates to:
  /// **'Show offline and back-online notices'**
  String get connectionNoticesDescription;

  /// lib/features/settings/screens/network_server_edit_screen.dart:353
  ///
  /// In en, this message translates to:
  /// **'Connection OK'**
  String get connectionOk;

  /// lib/features/settings/screens/uac2_settings_screen.dart:607
  ///
  /// In en, this message translates to:
  /// **'Connection Status'**
  String get connectionStatus;

  /// lib/features/settings/screens/equalizer_screen.dart:585
  ///
  /// In en, this message translates to:
  /// **'\"{presetName}\" contains values outside the supported ranges; these were adjusted:'**
  String containsValuesOutsideTheSupportedRanges(Object presetName);

  /// lib/features/settings/screens/widget_settings_screen.dart:195
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get content;

  /// lib/features/settings/widgets/mini_player_customization.dart:148
  ///
  /// In en, this message translates to:
  /// **'Content & Controls'**
  String get contentControls;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:271
  ///
  /// In en, this message translates to:
  /// **'Content Placement'**
  String get contentPlacement2;

  /// lib/features/milestone/widgets/streak_popup.dart:265
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// lib/features/settings/screens/interface_settings_screen.dart:253
  ///
  /// In en, this message translates to:
  /// **'Continue through the search results'**
  String get continueThroughTheSearchResults;

  /// lib/features/settings/screens/interface_settings_screen.dart:265
  ///
  /// In en, this message translates to:
  /// **'Continue through your entire library'**
  String get continueThroughYourEntireLibrary;

  /// Settings → App Info section with the GitHub profile pictures of Flick's contributors.
  ///
  /// In en, this message translates to:
  /// **'Contributors'**
  String get contributors;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Controls'**
  String get controls;

  /// lib/widgets/alac_conversion_indicator.dart:249
  ///
  /// In en, this message translates to:
  /// **'Conversion failed: {error}'**
  String conversionFailed(Object error);

  /// lib/features/settings/screens/library_settings_screen.dart:416
  ///
  /// In en, this message translates to:
  /// **'Converted audio cache cleared'**
  String get convertedAudioCacheCleared;

  /// lib/widgets/alac_conversion_indicator.dart:233
  ///
  /// In en, this message translates to:
  /// **'{fileName} converted successfully'**
  String convertedSuccessfully(Object fileName);

  /// lib/widgets/alac_conversion_indicator.dart:39
  ///
  /// In en, this message translates to:
  /// **'Converting audio...'**
  String get convertingAudio;

  /// lib/widgets/alac_conversion_indicator.dart:218
  ///
  /// In en, this message translates to:
  /// **'Converting {fileName} to WAV...'**
  String convertingToWav(Object fileName);

  /// lib/features/settings/screens/equalizer_screen.dart:3747
  ///
  /// In en, this message translates to:
  /// **'Convolver / Impulse Response'**
  String get convolverImpulseResponse;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:1077
  ///
  /// In en, this message translates to:
  /// **'{arg1} • {arg2} copies'**
  String copies(Object arg1, Object arg2);

  /// lib/features/settings/screens/logs_screen.dart:180
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// lib/features/settings/screens/logs_screen.dart:299
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyLink;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:662
  ///
  /// In en, this message translates to:
  /// **'Copy your user token from ListenBrainz settings and paste it below.'**
  String get copyYourUserTokenFromListenbrainz;

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:698
  ///
  /// In en, this message translates to:
  /// **'Copyright'**
  String get copyright;

  /// lib/features/settings/widgets/mini_player_customization.dart:136
  ///
  /// In en, this message translates to:
  /// **'Corner Radius'**
  String get cornerRadius;

  /// lib/models/song.dart:322
  ///
  /// In en, this message translates to:
  /// **'Cosmic Orchestra'**
  String get cosmicOrchestra;

  /// lib/features/settings/screens/app_info_settings_screen.dart:151
  ///
  /// In en, this message translates to:
  /// **'Could Not Check for Updates'**
  String get couldNotCheckForUpdates;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:81
  ///
  /// In en, this message translates to:
  /// **'Could not connect to Last.fm. Check your API credentials and try again.'**
  String get couldNotConnectToLastFm;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:609
  ///
  /// In en, this message translates to:
  /// **'Could not connect to ListenBrainz. Check your token and try again.'**
  String get couldNotConnectToListenbrainzCheck;

  /// lib/features/player/widgets/player_navigation.dart:85
  ///
  /// In en, this message translates to:
  /// **'Could not load album songs'**
  String get couldNotLoadAlbumSongs;

  /// lib/features/recap/screens/replay_studio_screen.dart:228
  ///
  /// In en, this message translates to:
  /// **'Could not create the poster image.'**
  String get couldNotCreateThePosterImage;

  /// lib/features/player/widgets/player_navigation.dart:56
  ///
  /// In en, this message translates to:
  /// **'Could not load artist songs'**
  String get couldNotLoadArtistSongs;

  /// lib/features/settings/screens/equalizer_screen.dart:3723
  ///
  /// In en, this message translates to:
  /// **'Could not load IR: {e}'**
  String couldNotLoadIr(Object e);

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:755
  ///
  /// In en, this message translates to:
  /// **'Could not load session'**
  String get couldNotLoadSession;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:683
  ///
  /// In en, this message translates to:
  /// **'Could not open browser.'**
  String get couldNotOpenBrowser;

  /// lib/features/recap/screens/replay_studio_screen.dart:796
  ///
  /// In en, this message translates to:
  /// **'Could not open Ko-fi. Please try again.'**
  String get couldNotOpenKoFiPlease;

  /// lib/features/settings/screens/support_flick_screen.dart:110
  ///
  /// In en, this message translates to:
  /// **'Could not open link'**
  String get couldNotOpenLink;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:692
  ///
  /// In en, this message translates to:
  /// **'Could not open link: {e}'**
  String couldNotOpenLink2(Object e);

  /// lib/features/recap/screens/replay_studio_screen.dart:170
  ///
  /// In en, this message translates to:
  /// **'Could not open that photo. Try another image.'**
  String get couldNotOpenThatPhotoTry;

  /// lib/features/settings/screens/app_info_settings_screen.dart:584
  ///
  /// In en, this message translates to:
  /// **'Could not open the link'**
  String get couldNotOpenTheLink;

  /// lib/features/settings/screens/app_info_settings_screen.dart:588
  ///
  /// In en, this message translates to:
  /// **'Could not open the link: {e}'**
  String couldNotOpenTheLink2(Object e);

  /// lib/features/menu/screens/menu_screen.dart:229
  ///
  /// In en, this message translates to:
  /// **'Could not open the Play Store.'**
  String get couldNotOpenThePlayStore;

  /// lib/features/menu/screens/menu_screen.dart:237
  ///
  /// In en, this message translates to:
  /// **'Could not open the Play Store: {error}'**
  String couldNotOpenThePlayStore2(Object error);

  /// lib/features/settings/screens/app_info_settings_screen.dart:117
  ///
  /// In en, this message translates to:
  /// **'Could not open the Play Store'**
  String get couldNotOpenThePlayStore3;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Could not prepare the edited file: {error}'**
  String couldNotPrepareTheEditedFile(String error);

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check the URL and credentials, then try again.'**
  String get couldNotReachTheServer;

  /// lib/features/recap/screens/replay_studio_screen.dart:103
  ///
  /// In en, this message translates to:
  /// **'Could not read the cover colors. Signal is still available.'**
  String get couldNotReadTheCoverColors;

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:142
  ///
  /// In en, this message translates to:
  /// **'Could not read the selected image.'**
  String get couldNotReadTheSelectedImage;

  /// lib/features/player/widgets/inline_lyrics_panel.dart:129
  ///
  /// In en, this message translates to:
  /// **'Could not read the selected lyrics file.'**
  String get couldNotReadTheSelectedLyrics;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Could not resolve the album for this song.'**
  String get couldNotResolveTheAlbum;

  /// lib/features/playlists/playlist_rename_action.dart:31
  ///
  /// In en, this message translates to:
  /// **'Could not rename the playlist.'**
  String get couldNotRenamePlaylist;

  /// lib/features/player/screens/lyrics_sync_screen.dart:565
  ///
  /// In en, this message translates to:
  /// **'Could not save the lyrics file.'**
  String get couldNotSaveTheLyricsFile;

  /// lib/features/recap/screens/replay_studio_screen.dart:259
  ///
  /// In en, this message translates to:
  /// **'Could not save your recap. Please try again.'**
  String get couldNotSaveYourRecapPlease;

  /// lib/features/playlists/playlist_cover_actions.dart:57
  ///
  /// In en, this message translates to:
  /// **'Could not update the playlist cover. Try another image.'**
  String get couldNotUpdatePlaylistCover;

  /// lib/features/player/widgets/inline_lyrics_panel.dart:142
  ///
  /// In en, this message translates to:
  /// **'Could not use the selected lyrics file.'**
  String get couldNotUseTheSelectedLyrics;

  /// lib/features/settings/screens/library_settings_screen.dart:985
  ///
  /// In en, this message translates to:
  /// **'Counting files…'**
  String get countingFiles;

  /// lib/features/settings/screens/library_settings_screen.dart:979
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} covers'**
  String covers(Object done, Object total);

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Creating playlists'**
  String get creatingPlaylists;

  /// lib/features/playlists/screens/playlist_cover_editor_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Pinch to zoom, drag to reposition'**
  String get cropCoverHint;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Custom action buttons'**
  String get customActionButtons;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Customize the home screen widget appearance.'**
  String get customizeTheHomeScreenWidget;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Customizing'**
  String get customizing;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Dedicated Search tab'**
  String get dedicatedSearchTab;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Drag'**
  String get drag;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Drag anywhere on the waveform to scrub through the track. The waveform reflects the audio\\\'s loudness over time.'**
  String get dragAnywhereOnTheWaveform;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Drag each frequency band slider to shape the sound. The EQ applies system-wide to Flick\\\'s output.'**
  String get dragEachFrequencyBandSlider;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Drag scroll handle'**
  String get dragScrollHandle;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Drag the scroll handle on the right edge to jump through the alphabet. A bubble shows the current letter.'**
  String get dragTheScrollHandleOn;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Drag tracks by their handle to reorder. Changes apply immediately.'**
  String get dragTracksByTheirHandle;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Each browse tab has its own search bar at the top that filters that tab\\\'s content live as you type.'**
  String get eachBrowseTabHasIts;

  /// No description provided for @editCover.
  ///
  /// In en, this message translates to:
  /// **'Edit cover'**
  String get editCover;

  /// No description provided for @editArtwork.
  ///
  /// In en, this message translates to:
  /// **'Edit artwork'**
  String get editArtwork;

  /// No description provided for @crop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get crop;

  /// No description provided for @adjust.
  ///
  /// In en, this message translates to:
  /// **'Adjust'**
  String get adjust;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Editing'**
  String get editing;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Enable / Disable'**
  String get enableDisable;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Fast scroll'**
  String get fastScroll;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Fast-scroll through long lists (Songs tab).'**
  String get fastScrollThroughLongLists;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Favorites tab'**
  String get favoritesTab;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Fetching lyrics'**
  String get fetchingLyrics;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @brightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get brightness;

  /// No description provided for @contrast.
  ///
  /// In en, this message translates to:
  /// **'Contrast'**
  String get contrast;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Flick fetches lyrics automatically when available. You can also paste or edit them manually.'**
  String get flickFetchesLyricsAutomaticallyWhen;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Folder playback'**
  String get folderPlayback;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'From any song\\\'s long-press menu, choose Play Next to insert it right after the current track.'**
  String get fromAnySongsLong;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Gapless playback, crossfade, view modes, and theme appearance.'**
  String get gaplessPlaybackCrossfadeViewModes;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Generate a share card with the album art and track info, or share the file directly.'**
  String get generateAShareCardWith;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Gestures'**
  String get gestures;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Grid view'**
  String get gridView;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Home Screen Widget'**
  String get homeScreenWidget;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'If Search is in your nav bar, it searches across songs, albums, and artists simultaneously with grouped results.'**
  String get ifSearchIsInYour;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Immersive view'**
  String get immersiveView;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'In App Info → Interactive Tutorial, replay the spotlight tour. View Onboarding replays the welcome screens.'**
  String get inAppInfoU2192Interactive;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'In-tab search'**
  String get inTabSearch;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'In the full player, tap the visualizer icon to turn it on or off.'**
  String get inTheFullPlayerTap;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Interface'**
  String get interface;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Last.fm and ListenBrainz scrobbling setup.'**
  String get lastFmAndListenBrainzScrobbling;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Layout mode, sizing, mini player swipe action, and custom quick action buttons.'**
  String get layoutModeSizingMiniPlayer;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get library;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Long-press a song'**
  String get longPressASong;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Long-press or tap again to cycle through visualizer styles (bars, wave, radial, etc.).'**
  String get longPressOrTapAgain;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Long-press the nav bar, or open Settings → Bottom Bar, to choose which tabs appear and in what order.'**
  String get longPressTheNavBar;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Long-press your home screen → Add widget → Flick. Choose a size and drop it on the home screen.'**
  String get longPressYourHomeScreen;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Manage scan folders, trigger rescans, and run the duplicate cleaner.'**
  String get manageScanFoldersTriggerRescans;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Manual bands'**
  String get manualBands;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Bit-perfect capsule'**
  String get manualBitPerfectCapsule;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Bottom Bar'**
  String get manualBottomBar;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Long-press'**
  String get manualLongPress;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Lyrics & Sync Studio'**
  String get manualLyricsSyncStudio;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Play Next'**
  String get manualPlayNext;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Playback speed'**
  String get manualPlaybackSpeed;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get manualQueue2;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Removing'**
  String get manualRemoving;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get manualSongs;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Swipe left/right on the main page area to move between nav bar tabs.'**
  String get manualSwipeLeftRightOnThe;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Tap'**
  String get manualTap;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Next / previous track (or toggle visualizer, depending on settings).'**
  String get nextPreviousTrackOrToggle;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Open a playlist to reorder tracks (drag the handle), remove tracks (swipe or long-press), or rename/delete the playlist from its menu.'**
  String get openAPlaylistToReorder;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Open from the lyrics edit icon. Tap \"Set\" as each line plays to time-sync lyrics to the music. Save to persist the sync.'**
  String get openFromTheLyricsEdit;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Open the actions sheet for a song, or customize the nav bar.'**
  String get openTheActionsSheetFor;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Open the full player'**
  String get openTheFullPlayer;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Open the queue from the full player. The currently playing track is highlighted; upcoming tracks are listed below.'**
  String get openTheQueueFromThe;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Opening the full player'**
  String get openingTheFullPlayer;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Opens the actions sheet: Play Next, Add to Queue, Add to Playlist, Go to Album, Go to Artist, Share, View Info, or Delete.'**
  String get opensTheActionsSheetPlay;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Play a song, open an album, toggle a control.'**
  String get playASongOpenAn;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Play / Pause / Next / Previous'**
  String get playPauseNextPrevious;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Play the whole album, shuffle it, or pick individual tracks. Album art, year, and artist are shown at the top.'**
  String get playTheWholeAlbumShuffle;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get playing;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Playing a song'**
  String get playingASong;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Re-sync a line by tapping it again at the right moment.'**
  String get reSyncALineBy;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Remove it from the queue.'**
  String get removeItFromTheQueue;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Reordering'**
  String get reordering;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Replay tutorial'**
  String get replayTutorial;

  /// No description provided for @saturation.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get saturation;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Scrub the waveform seekbar, reorder queue items, reorder playlist tracks.'**
  String get scrubTheWaveformSeekbarReorder;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'See your music organized by the folder structure on disk. Useful if you organize files manually.'**
  String get seeYourMusicOrganizedBy;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Selection mode'**
  String get selectionMode;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Set a countdown after which playback stops. Options: 5, 10, 15, 30, 45, 60 minutes, or end of track.'**
  String get setACountdownAfterWhich;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Show or hide home screen sections and tabs.'**
  String get showOrHideHomeScreen;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Shows the artist\\\'s albums and a complete track list. Play all, shuffle, or pick a starting track.'**
  String get showsTheArtistsAlbums;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Shuffle from the header plays the whole library in random order.'**
  String get shuffleFromTheHeaderPlays;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Shuffle & Repeat'**
  String get shuffleRepeat;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sort;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Sort albums by title, artist, year, or date added from the sort icon.'**
  String get sortAlbumsByTitleArtist;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Sort persists across sessions.'**
  String get sortPersistsAcrossSessions;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Star-rate the current track. Ratings are stored and can be used for sorting.'**
  String get starRateTheCurrentTrack;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Styles'**
  String get styles;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Swipe a track left or right to remove it from the queue.'**
  String get swipeATrackLeftOr;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Swipe between tabs'**
  String get swipeBetweenTabs;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Swipe horizontally on mini player'**
  String get swipeHorizontallyOnMiniPlayer;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Swipe left/right on the mini player to go to next/previous track (if enabled in settings).'**
  String get swipeLeftRightOnThe;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Swipe on a queue item'**
  String get swipeOnAQueueItem;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Swipe to switch'**
  String get swipeToSwitch;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Sync Studio'**
  String get syncStudio;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Tap a folder to play all tracks inside it, including subfolders.'**
  String get tapAFolderToPlay;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Tap a playlist to play it in order, or use the shuffle button for random order.'**
  String get tapAPlaylistToPlay;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Tap any song to play it immediately. The queue is rebuilt starting from that song.'**
  String get tapAnySongToPlay;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Tap anywhere on the mini player to expand into the full player.'**
  String get tapAnywhereOnTheMini;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Tap shuffle to toggle random order. Tap repeat to cycle: off → all → one. Long-press either for advanced options.'**
  String get tapShuffleToToggleRandom;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'In Artwork Card view, double-tap the center of the cover to load a CD. Double-tap again to return to the cover. Tap the CD once to enable seeking, then turn it to move through the track. Tap once more to finish.'**
  String get tapTheAlbumArtTo;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Tap the + button to create a new playlist. Name it, then add songs via long-press on any song → Add to Playlist.'**
  String get tapTheButtonToCreate;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Tap the check icon in the header to enter selection mode. Select multiple songs to queue, add to a playlist, or delete in bulk.'**
  String get tapTheCheckIconIn;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Tap the EQ icon to open the equalizer with presets and manual band control.'**
  String get tapTheEQIconTo;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Tap the edit icon in lyrics to open the Lyrics Sync Studio.'**
  String get tapTheEditIconIn;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on a song (in the full player or long-press menu) to mark it as a favorite.'**
  String get tapTheHeartOnA;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Tap the lyrics icon in the full player. Synced lyrics scroll and highlight automatically; unsynced lyrics show as plain text.'**
  String get tapTheLyricsIconIn;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Tap the lyrics icon to open the lyrics view. If synced lyrics are available, they highlight in time with the music.'**
  String get tapTheLyricsIconTo;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Tap the mini player. The full player expands with album art, the waveform seekbar, and all playback controls.'**
  String get tapTheMiniPlayerThe;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Tap the queue icon to view and reorder upcoming tracks. Drag to reorder, swipe to remove.'**
  String get tapTheQueueIconTo;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Tap the sort icon (top-right of the header) to open the Sort & Filter sheet. Reorder by title, artist, album, date added, or last played. Filter by file type (FLAC, MP3, etc.).'**
  String get tapTheSortIconTop;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Tap to hide controls for a clean album-art-only view. Tap again to bring them back.'**
  String get tapToHideControlsFor;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'The left and right action buttons above the transport row can be customized in Settings → Player Layout → Quick Actions.'**
  String get theLeftAndRightAction;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'The mini player sits above the nav bar and shows the current track\\\'s art, title, and artist with a progress indicator.'**
  String get theMiniPlayerSitsAbove;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'The Songs tab lists every track Flick has scanned. Scroll to browse, or use the search bar to filter by title or artist.'**
  String get theSongsTabListsEvery;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'The widget shows current track art and title with play/pause and skip controls. Tapping art opens the app.'**
  String get theWidgetShowsCurrentTrack;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'This screen. Reopen anytime from Settings → Help & Manual.'**
  String get thisScreenReopenAnytimeFrom;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Toggle the audio visualizer on/off and cycle through visualizer styles from the visualizer icon.'**
  String get toggleTheAudioVisualizerOn;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Toggle the master switch at the top to bypass the EQ without losing your settings.'**
  String get toggleTheMasterSwitchAt;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Toggling'**
  String get toggling;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'UAC2 USB DAC preferences and equalizer settings.'**
  String get uac2USBDACPreferencesAnd;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Use the waveform scrubber to jump to a line you missed.'**
  String get useTheWaveformScrubberTo;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Viewing lyrics'**
  String get viewingLyrics;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Viewing the queue'**
  String get viewingTheQueue;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'CD player'**
  String get cdPlayer;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Visualizer toggle'**
  String get visualizerToggle;

  /// No description provided for @warmth.
  ///
  /// In en, this message translates to:
  /// **'Warmth'**
  String get warmth;

  /// No description provided for @vignette.
  ///
  /// In en, this message translates to:
  /// **'Vignette'**
  String get vignette;

  /// No description provided for @rotateLeft.
  ///
  /// In en, this message translates to:
  /// **'Rotate left'**
  String get rotateLeft;

  /// No description provided for @rotateRight.
  ///
  /// In en, this message translates to:
  /// **'Rotate right'**
  String get rotateRight;

  /// No description provided for @flipHorizontal.
  ///
  /// In en, this message translates to:
  /// **'Flip horizontal'**
  String get flipHorizontal;

  /// No description provided for @flipVertical.
  ///
  /// In en, this message translates to:
  /// **'Flip vertical'**
  String get flipVertical;

  /// No description provided for @filterOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get filterOriginal;

  /// No description provided for @filterMono.
  ///
  /// In en, this message translates to:
  /// **'Mono'**
  String get filterMono;

  /// No description provided for @filterWarm.
  ///
  /// In en, this message translates to:
  /// **'Warm'**
  String get filterWarm;

  /// No description provided for @filterCool.
  ///
  /// In en, this message translates to:
  /// **'Cool'**
  String get filterCool;

  /// No description provided for @filterFade.
  ///
  /// In en, this message translates to:
  /// **'Fade'**
  String get filterFade;

  /// No description provided for @filterPunch.
  ///
  /// In en, this message translates to:
  /// **'Punch'**
  String get filterPunch;

  /// No description provided for @filterNoir.
  ///
  /// In en, this message translates to:
  /// **'Noir'**
  String get filterNoir;

  /// lib/features/playlists/screens/playlists_screen.dart:403
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// lib/features/menu/screens/menu_screen.dart:1448
  ///
  /// In en, this message translates to:
  /// **'Create a collection'**
  String get createACollection;

  /// lib/features/settings/screens/equalizer_screen.dart:738
  ///
  /// In en, this message translates to:
  /// **'Create a custom preset'**
  String get createACustomPreset;

  /// lib/features/menu/screens/menu_screen.dart:991
  ///
  /// In en, this message translates to:
  /// **'Create a playlist, import an M3U, or let the mixes above carry the session.'**
  String get createAPlaylistImportAnM3u;

  /// lib/features/player/widgets/inline_lyrics_panel.dart:208
  ///
  /// In en, this message translates to:
  /// **'Create Lyrics'**
  String get createLyrics;

  /// lib/features/songs/screens/songs_screen.dart:1442
  ///
  /// In en, this message translates to:
  /// **'Create new playlist'**
  String get createNewPlaylist;

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:464
  ///
  /// In en, this message translates to:
  /// **'Create New Playlist'**
  String get createNewPlaylist2;

  /// lib/features/settings/screens/library_settings_screen.dart:1856
  ///
  /// In en, this message translates to:
  /// **'Create or refresh playlists found inside scanned folders'**
  String get createOrRefreshPlaylistsFoundInside;

  /// lib/features/playlists/screens/playlists_screen.dart:124
  ///
  /// In en, this message translates to:
  /// **'Create Playlist'**
  String get createPlaylist;

  /// lib/features/songs/screens/songs_screen.dart:1586
  ///
  /// In en, this message translates to:
  /// **'Create playlist from selected'**
  String get createPlaylistFromSelected;

  /// lib/features/menu/screens/menu_screen.dart:974
  ///
  /// In en, this message translates to:
  /// **'Create your first playlist or jump into your saved collections.'**
  String get createYourFirstPlaylistOrJump;

  /// lib/features/playlists/screens/playlists_screen.dart:242
  ///
  /// In en, this message translates to:
  /// **'Create your first playlist to organize\nyour favorite songs'**
  String get createYourFirstPlaylistToOrganize;

  /// lib/features/playlists/screens/playlist_detail_screen.dart:435
  ///
  /// In en, this message translates to:
  /// **'Created {arg1}'**
  String created(Object arg1);

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:546
  ///
  /// In en, this message translates to:
  /// **'Created {arg1} and added song'**
  String createdAndAddedSong(Object arg1);

  /// lib/features/songs/screens/songs_screen.dart:1523
  ///
  /// In en, this message translates to:
  /// **'Created {name} and added {arg1} songs'**
  String createdAndAddedSongs(Object name, Object arg1);

  /// lib/features/settings/screens/equalizer_screen.dart:3505
  ///
  /// In en, this message translates to:
  /// **'Creative FX'**
  String get creativeFx;

  /// lib/features/settings/screens/network_sources_screen.dart:110
  ///
  /// In en, this message translates to:
  /// **'Credentials rejected by {arg1}. Re-enter the password.'**
  String credentialsRejectedByReEnterThe(Object arg1);

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:622
  ///
  /// In en, this message translates to:
  /// **'Credentials saved successfully!'**
  String get credentialsSavedSuccessfully;

  /// lib/features/settings/screens/orbit_settings_screen.dart:167
  ///
  /// In en, this message translates to:
  /// **'Crispest — heavier during fast scrolling'**
  String get crispestHeavierDuringFastScrolling;

  /// lib/features/settings/screens/audio_settings_screen.dart:318
  ///
  /// In en, this message translates to:
  /// **'Crossfade'**
  String get crossfade;

  /// lib/features/settings/screens/audio_settings_screen.dart:372
  ///
  /// In en, this message translates to:
  /// **'Crossfade is most reliable on Standard (just_audio). On Flick\'s High Quality Engine it can be unstable — switch to Standard (just_audio) for consistent crossfades.'**
  String get crossfadeIsMostReliableOnThe;

  /// lib/features/settings/screens/audio_settings_screen.dart:395
  ///
  /// In en, this message translates to:
  /// **'Crossfeed'**
  String get crossfeed;

  /// lib/features/settings/screens/audio_settings_screen.dart:428
  ///
  /// In en, this message translates to:
  /// **'Crossfeed (BS2B)'**
  String get crossfeedBs2b;

  /// lib/features/settings/screens/audio_settings_screen.dart:396
  ///
  /// In en, this message translates to:
  /// **'Crossfeed easy'**
  String get crossfeedEasy;

  /// lib/features/settings/screens/audio_settings_screen.dart:453
  ///
  /// In en, this message translates to:
  /// **'Crossfeed runs on Flick\'s High Quality Engine only. Standard (just_audio) plays without it.'**
  String get crossfeedRunsOnTheHighQuality;

  /// lib/models/song.dart:348
  ///
  /// In en, this message translates to:
  /// **'Crystal Caverns'**
  String get crystalCaverns;

  /// lib/services/metadata_editor_service.dart:67
  ///
  /// In en, this message translates to:
  /// **'CUE sheet tracks cannot be edited.'**
  String get cueSheetTracksCannotBeEdited;

  /// lib/features/songs/screens/metadata_editor_screen.dart:319
  ///
  /// In en, this message translates to:
  /// **'CUE sheet tracks cannot be edited'**
  String get cueSheetTracksCannotBeEdited2;

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:327
  ///
  /// In en, this message translates to:
  /// **'Current artwork'**
  String get currentArtwork;

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:326
  ///
  /// In en, this message translates to:
  /// **'Current custom art'**
  String get currentCustomArt;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1080
  ///
  /// In en, this message translates to:
  /// **'Current Playback Mode'**
  String get currentPlaybackMode;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:528
  ///
  /// In en, this message translates to:
  /// **'Current route: {arg1}.'**
  String currentRoute(Object arg1);

  /// lib/features/settings/widgets/mini_player_customization.dart:389
  ///
  /// In en, this message translates to:
  /// **'Current song · preview only'**
  String get currentSongPreviewOnly;

  /// lib/features/milestone/screens/milestones_screen.dart:756
  ///
  /// In en, this message translates to:
  /// **'Current Streak'**
  String get currentStreak;

  /// lib/features/settings/screens/orbit_settings_screen.dart:26
  ///
  /// In en, this message translates to:
  /// **'Curvature'**
  String get curvature;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:129
  ///
  /// In en, this message translates to:
  /// **'Curvature, sizing, depth, and visuals'**
  String get curvatureSizingDepthAndVisuals;

  /// lib/features/settings/screens/audio_settings_screen.dart:571
  ///
  /// In en, this message translates to:
  /// **'Curve'**
  String get curve;

  /// lib/features/settings/screens/orbit_settings_screen.dart:27
  ///
  /// In en, this message translates to:
  /// **'Curve of the orbit arc — higher is gentler'**
  String get curveOfTheOrbitArcHigher;

  /// lib/features/settings/screens/equalizer_screen.dart:1778
  ///
  /// In en, this message translates to:
  /// **'Curve Preview'**
  String get curvePreview;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:94
  ///
  /// In en, this message translates to:
  /// **'Curved Wave'**
  String get curvedWave;

  /// lib/features/settings/screens/equalizer_screen.dart:782
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get custom;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:266
  ///
  /// In en, this message translates to:
  /// **'Custom Format'**
  String get customFormat;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1315
  ///
  /// In en, this message translates to:
  /// **'Custom format forces playback to the selected output format. If the chosen sample rate, bit depth, or channels do not suit the song or device, you may hear altered sound, pitch, speed, or instability.'**
  String get customFormatForcesPlaybackToThe;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:281
  ///
  /// In en, this message translates to:
  /// **'Custom format is disabled in Bit-perfect (USB DAC) mode because exact sample rate matching is required. Disable Bit-perfect (USB DAC) to set custom formats.'**
  String get customFormatIsDisabledInBit;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:286
  ///
  /// In en, this message translates to:
  /// **'Custom format is unavailable because Audio Format is disabled in Settings.'**
  String get customFormatIsUnavailableBecauseAudio;

  /// lib/features/settings/widgets/mini_player_customization.dart:90
  ///
  /// In en, this message translates to:
  /// **'Custom Width'**
  String get customWidth;

  /// lib/widgets/navigation/flick_nav_bar.dart:463
  ///
  /// In en, this message translates to:
  /// **'Customize Bottom Bar'**
  String get customizeBottomBar;

  /// lib/features/settings/screens/settings_screen.dart:223
  ///
  /// In en, this message translates to:
  /// **'Customize home screen widgets'**
  String get customizeHomeScreenWidgets;

  /// lib/features/settings/screens/orbit_settings_screen.dart:17
  ///
  /// In en, this message translates to:
  /// **'Customize Orbital'**
  String get customizeOrbital;

  /// lib/features/settings/screens/interface_settings_screen.dart:181
  ///
  /// In en, this message translates to:
  /// **'Customize which tabs appear and their size'**
  String get customizeWhichTabsAppearAndTheir;

  /// lib/features/recently_added/screens/recently_added_screen.dart:494
  ///
  /// In en, this message translates to:
  /// **'{arg1}d ago'**
  String dAgo(Object arg1);

  /// lib/features/recently_added/screens/recently_added_screen.dart:494
  ///
  /// In en, this message translates to:
  /// **'{arg1}d ago'**
  String dAgo2(Object arg1);

  /// lib/features/settings/screens/uac2_settings_screen.dart:700
  ///
  /// In en, this message translates to:
  /// **'DAC Claim'**
  String get dacClaim;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:514
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} DAC} other{{count} DACs}} will be offered again.'**
  String dacWillBeOfferedAgain(int count);

  /// lib/data/repositories/recently_played_repository.dart:14
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// lib/features/settings/screens/equalizer_screen.dart:3589
  ///
  /// In en, this message translates to:
  /// **'Damp'**
  String get damp;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1521
  ///
  /// In en, this message translates to:
  /// **'DAP Native Bit Order'**
  String get dapNativeBitOrder;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1532
  ///
  /// In en, this message translates to:
  /// **'DAP Native Byte Grouping'**
  String get dapNativeByteGrouping;

  /// lib/features/settings/screens/widget_settings_screen.dart:180
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// lib/features/settings/screens/privacy_policy_screen.dart:34
  ///
  /// In en, this message translates to:
  /// **'Data Collection'**
  String get dataCollection;

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:697
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// lib/features/folders/screens/folders_screen.dart:2596
  ///
  /// In en, this message translates to:
  /// **'Date Added'**
  String get dateAdded;

  /// lib/features/playlists/widgets/playlist_sort_bottom_sheet.dart:23
  ///
  /// In en, this message translates to:
  /// **'Date Added (Newest)'**
  String get dateAddedNewest;

  /// lib/features/playlists/widgets/playlist_sort_bottom_sheet.dart:25
  ///
  /// In en, this message translates to:
  /// **'Date Added (Oldest)'**
  String get dateAddedOldest;

  /// lib/features/milestone/widgets/streak_popup.dart:193
  ///
  /// In en, this message translates to:
  /// **'day streak'**
  String get dayStreak;

  /// lib/app/app.dart:423
  ///
  /// In en, this message translates to:
  /// **'Day streak'**
  String get dayStreak2;

  /// lib/features/milestone/screens/milestones_screen.dart:378
  ///
  /// In en, this message translates to:
  /// **'Day Streak'**
  String get dayStreak3;

  /// lib/features/settings/screens/interface_settings_screen.dart:161
  ///
  /// In en, this message translates to:
  /// **'Day Streaks'**
  String get dayStreaks;

  /// lib/features/milestone/screens/milestones_screen.dart:782
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{day} other{days}}'**
  String dayUnit(int count);

  /// lib/features/settings/screens/equalizer_screen.dart:3320
  ///
  /// In en, this message translates to:
  /// **'{arg1} dB'**
  String db10(Object arg1);

  /// lib/features/settings/screens/equalizer_screen.dart:3421
  ///
  /// In en, this message translates to:
  /// **'{arg1} dB'**
  String db13(Object arg1);

  /// lib/widgets/uac2/iso_volume_popup.dart:275
  ///
  /// In en, this message translates to:
  /// **'{arg1}%  {arg2} dB'**
  String db15(Object arg1, Object arg2);

  /// lib/features/settings/screens/equalizer_screen.dart:1549
  ///
  /// In en, this message translates to:
  /// **'{value} dB'**
  String db2(Object value);

  /// lib/features/settings/screens/equalizer_screen.dart:2645
  ///
  /// In en, this message translates to:
  /// **'{arg1} dB'**
  String db9(Object arg1);

  /// lib/features/settings/screens/equalizer_screen.dart:2377
  ///
  /// In en, this message translates to:
  /// **'{arg1} dB cut'**
  String dbCut(Object arg1);

  /// lib/features/settings/screens/equalizer_screen.dart:1787
  ///
  /// In en, this message translates to:
  /// **'{arg1} dB max'**
  String dbMax(Object arg1);

  /// lib/widgets/uac2/uac2_fallback_manager.dart:178
  ///
  /// In en, this message translates to:
  /// **'Deactivate Fallback'**
  String get deactivateFallback;

  /// lib/features/milestone/screens/milestones_screen.dart:513
  ///
  /// In en, this message translates to:
  /// **'Dec'**
  String get dec;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:917
  ///
  /// In en, this message translates to:
  /// **'Decode'**
  String get decode;

  /// lib/features/settings/screens/library_settings_screen.dart:1899
  ///
  /// In en, this message translates to:
  /// **'Decode songs after scanning to cache waveform peaks and loudness metrics'**
  String get decodeSongsAfterScanningToCache;

  /// lib/models/song.dart:353
  ///
  /// In en, this message translates to:
  /// **'Deep Earth'**
  String get deepEarth;

  /// lib/features/settings/screens/library_settings_screen.dart:1868
  ///
  /// In en, this message translates to:
  /// **'Deep Scan'**
  String get deepScan;

  /// lib/features/settings/screens/library_settings_screen.dart:1694
  ///
  /// In en, this message translates to:
  /// **'Deep scan off'**
  String get deepScanOff;

  /// lib/features/settings/screens/library_settings_screen.dart:1694
  ///
  /// In en, this message translates to:
  /// **'Deep scan on'**
  String get deepScanOn;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:761
  ///
  /// In en, this message translates to:
  /// **'Default Android playback engine used by Flick right now.'**
  String get defaultAndroidPlaybackEngineUsedBy;

  /// lib/features/menu/screens/menu_screen.dart:484
  ///
  /// In en, this message translates to:
  /// **'Default Android player — plays everything reliably. The safest choice for most listeners.'**
  String get defaultAndroidPlayerPlaysEverything;

  /// lib/features/recap/screens/listening_recap_screen.dart:859
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get defaultLabel;

  /// lib/features/settings/screens/library_settings_screen.dart:1019
  ///
  /// In en, this message translates to:
  /// **'Del'**
  String get del;

  /// lib/features/settings/screens/equalizer_screen.dart:3615
  ///
  /// In en, this message translates to:
  /// **'Delays'**
  String get delays;

  /// lib/features/playlists/screens/playlists_screen.dart:649
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// lib/features/settings/screens/network_server_edit_screen.dart:329
  ///
  /// In en, this message translates to:
  /// **'Delete \"{arg1}\" and remove its synced songs, playlists, cached audio, and saved sign-in? This cannot be undone.'**
  String deleteAndAllSongsAndPlaylists(Object arg1);

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:753
  ///
  /// In en, this message translates to:
  /// **'Delete File'**
  String get deleteFile;

  /// lib/features/songs/screens/songs_screen.dart:1644
  ///
  /// In en, this message translates to:
  /// **'Delete Files'**
  String get deleteFiles;

  /// lib/features/playlists/screens/playlists_screen.dart:328
  ///
  /// In en, this message translates to:
  /// **'Delete Playlist'**
  String get deletePlaylist;

  /// lib/features/settings/screens/equalizer_screen.dart:704
  ///
  /// In en, this message translates to:
  /// **'Delete Preset?'**
  String get deletePreset;

  /// lib/features/songs/screens/songs_screen.dart:1594
  ///
  /// In en, this message translates to:
  /// **'Delete selected'**
  String get deleteSelected;

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:197
  ///
  /// In en, this message translates to:
  /// **'Delete Song'**
  String get deleteSong;

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:718
  ///
  /// In en, this message translates to:
  /// **'Delete Song?'**
  String get deleteSong2;

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:716
  ///
  /// In en, this message translates to:
  /// **'Delete song'**
  String get deleteSong3;

  /// lib/features/songs/screens/songs_screen.dart:1624
  ///
  /// In en, this message translates to:
  /// **'Delete {arg1} songs?'**
  String deleteSongs(Object arg1);

  /// lib/features/songs/screens/songs_screen.dart:1622
  ///
  /// In en, this message translates to:
  /// **'Delete songs'**
  String get deleteSongs2;

  /// lib/features/settings/screens/equalizer_screen.dart:705
  ///
  /// In en, this message translates to:
  /// **'Delete \"{arg1}\"? This cannot be undone.'**
  String deleteThisCannotBeUndone(Object arg1);

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:829
  ///
  /// In en, this message translates to:
  /// **'Deleted \"{arg1}\"'**
  String deleted(Object arg1);

  /// lib/features/songs/screens/songs_screen.dart:1714
  ///
  /// In en, this message translates to:
  /// **'Deleted {arg1} songs'**
  String deletedSongs(Object arg1);

  /// lib/features/settings/screens/orbit_settings_screen.dart:125
  ///
  /// In en, this message translates to:
  /// **'Depth'**
  String get depth;

  /// lib/features/songs/screens/songs_screen.dart:1574
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get deselectAll;

  /// lib/features/recap/screens/replay_studio_screen.dart:593
  ///
  /// In en, this message translates to:
  /// **'Designed'**
  String get designed;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:137
  ///
  /// In en, this message translates to:
  /// **'Detail Screens'**
  String get detailScreens;

  /// lib/features/recap/screens/replay_studio_screen.dart:522
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:359
  ///
  /// In en, this message translates to:
  /// **'Developer Mode'**
  String get developerMode;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:173
  ///
  /// In en, this message translates to:
  /// **'Developer Options is disabled. Enable it via Settings → About phone (tap Build number 7 times), then retry.'**
  String get developerOptionsIsDisabledEnableIt;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:641
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get device;

  /// lib/widgets/uac2/uac2_device_capabilities.dart:38
  ///
  /// In en, this message translates to:
  /// **'Device Capabilities'**
  String get deviceCapabilities;

  /// lib/widgets/uac2/uac2_hotplug_monitor.dart:48
  ///
  /// In en, this message translates to:
  /// **'Device connected'**
  String get deviceConnected;

  /// lib/features/settings/screens/uac2_settings_screen.dart:923
  ///
  /// In en, this message translates to:
  /// **'Device DAC'**
  String get deviceDac;

  /// lib/widgets/uac2/uac2_volume_control.dart:163
  ///
  /// In en, this message translates to:
  /// **'Device DAC Volume'**
  String get deviceDacVolume;

  /// lib/widgets/uac2/uac2_hotplug_monitor.dart:49
  ///
  /// In en, this message translates to:
  /// **'Device disconnected'**
  String get deviceDisconnected;

  /// lib/features/settings/screens/uac2_settings_screen.dart:79
  ///
  /// In en, this message translates to:
  /// **'Device Information'**
  String get deviceInformation;

  /// lib/features/settings/screens/uac2_settings_screen.dart:553
  ///
  /// In en, this message translates to:
  /// **'Device Type'**
  String get deviceType;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:306
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get devices;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:657
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get direct;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1047
  ///
  /// In en, this message translates to:
  /// **'Direct ALSA output is active and bypassing the Android audio server.'**
  String get directAlsaOutputIsActiveAnd;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:830
  ///
  /// In en, this message translates to:
  /// **'Direct libusb isochronous USB path. Works with Bit-perfect (USB DAC) to send supported audio directly to an external DAC.'**
  String get directLibusbIsochronousUsbEngineBest;

  /// lib/widgets/uac2/uac2_player_status.dart:224
  ///
  /// In en, this message translates to:
  /// **'Direct USB'**
  String get directUsb;

  /// lib/features/settings/screens/uac2_settings_screen.dart:691
  ///
  /// In en, this message translates to:
  /// **'Direct USB device-managed'**
  String get directUsbDeviceManaged;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:500
  ///
  /// In en, this message translates to:
  /// **'Direct USB experimental'**
  String get directUsbExperimental;

  /// lib/features/settings/screens/library_settings_screen.dart:1972
  ///
  /// In en, this message translates to:
  /// **'Disable Battery Optimization'**
  String get disableBatteryOptimization;

  /// lib/features/settings/screens/library_settings_screen.dart:1971
  ///
  /// In en, this message translates to:
  /// **'Disable Battery Optimization (Recommended)'**
  String get disableBatteryOptimizationRecommended;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:185
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get disabled;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:274
  ///
  /// In en, this message translates to:
  /// **'Disabled in bit-perfect mode'**
  String get disabledInBitPerfectMode;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:235
  ///
  /// In en, this message translates to:
  /// **'Disabled in Bit-perfect (USB DAC) mode (exact rate required)'**
  String get disabledInBitPerfectUsbDac;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:760
  ///
  /// In en, this message translates to:
  /// **'Disabled while both bit-perfect options are off on this DAP.'**
  String get disabledWhileBothBitPerfectOptions;

  /// lib/features/player/widgets/song_metadata_sheet.dart:80
  ///
  /// In en, this message translates to:
  /// **'Disc'**
  String get disc;

  /// lib/features/songs/screens/metadata_editor_screen.dart:288
  ///
  /// In en, this message translates to:
  /// **'Disc #'**
  String get disc2;

  /// lib/features/player/screens/lyrics_sync_screen.dart:594
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// lib/features/player/screens/lyrics_sync_screen.dart:588
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardChanges;

  /// lib/features/songs/screens/metadata_editor_screen.dart:562
  ///
  /// In en, this message translates to:
  /// **'Discard Changes?'**
  String get discardChanges2;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:253
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get disconnect;

  /// lib/features/settings/screens/settings_screen.dart:148
  ///
  /// In en, this message translates to:
  /// **'Disconnect behavior and codec info'**
  String get disconnectBehaviorAndCodecInfo;

  /// lib/features/settings/screens/casting_settings_screen.dart:113
  ///
  /// In en, this message translates to:
  /// **'Disconnect from {arg1}'**
  String disconnectFrom(Object arg1);

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:156
  ///
  /// In en, this message translates to:
  /// **'Disconnect Last.fm?'**
  String get disconnectLastFm;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:95
  ///
  /// In en, this message translates to:
  /// **'Disconnect ListenBrainz?'**
  String get disconnectListenbrainz;

  /// lib/features/settings/screens/app_info_settings_screen.dart:501
  ///
  /// In en, this message translates to:
  /// **'Discord'**
  String get discord;

  /// lib/features/settings/screens/casting_settings_screen.dart:76
  ///
  /// In en, this message translates to:
  /// **'Discovers DLNA, UPnP and Chromecast receivers on your network'**
  String get discoversDlnaUpnpAndChromecastReceivers;

  /// lib/features/settings/screens/library_settings_screen.dart:2000
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// lib/features/settings/screens/lyrics_settings_screen.dart:38
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get display;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:307
  ///
  /// In en, this message translates to:
  /// **'Display text labels below icons'**
  String get displayTextLabelsBelowIcons;

  /// lib/features/settings/screens/orbit_settings_screen.dart:63
  ///
  /// In en, this message translates to:
  /// **'Distance between songs along the arc'**
  String get distanceBetweenSongsAlongTheArc;

  /// lib/features/settings/screens/casting_settings_screen.dart:300
  ///
  /// In en, this message translates to:
  /// **'DLNA and UPnP receivers are controlled directly in pure Dart — no extra dependencies. Chromecast support uses the native Cast SDK. Network sources (Subsonic, WebDAV, Jellyfin, UPnP), local files, and cached songs can all be cast — locals are served straight from this phone. While casting, volume keys and the system volume panel control the connected device.'**
  String get dlnaAndUpnpReceiversAreControlled;

  /// lib/features/settings/screens/casting_settings_screen.dart:45
  ///
  /// In en, this message translates to:
  /// **'DLNA / UPnP'**
  String get dlnaUpnp;

  /// lib/features/settings/screens/settings_screen.dart:160
  ///
  /// In en, this message translates to:
  /// **'DLNA, UPnP and Chromecast receivers'**
  String get dlnaUpnpAndChromecastReceivers;

  /// lib/features/milestone/widgets/streak_popup.dart:287
  ///
  /// In en, this message translates to:
  /// **'Don\'t show again today'**
  String get donTShowAgainToday;

  /// lib/features/settings/screens/support_flick_screen.dart:198
  ///
  /// In en, this message translates to:
  /// **'Donate'**
  String get donate;

  /// lib/features/settings/screens/app_info_settings_screen.dart:718
  ///
  /// In en, this message translates to:
  /// **'Donate, fund features, and keep the app alive'**
  String get donateFundFeaturesAndKeepThe;

  /// lib/features/player/screens/lyrics_sync_screen.dart:634
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:712
  ///
  /// In en, this message translates to:
  /// **'DoP'**
  String get dop;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:111
  ///
  /// In en, this message translates to:
  /// **'Dots'**
  String get dots;

  /// lib/features/settings/screens/equalizer_screen.dart:1753
  ///
  /// In en, this message translates to:
  /// **'Double-tap a band to reset'**
  String get doubleTapABandToReset;

  /// lib/features/settings/screens/equalizer_screen.dart:383
  ///
  /// In en, this message translates to:
  /// **'Double-tap to reset'**
  String get doubleTapToReset;

  /// lib/features/settings/screens/equalizer_screen.dart:1904
  ///
  /// In en, this message translates to:
  /// **'Double-tap to reset this band'**
  String get doubleTapToResetThisBand;

  /// lib/features/settings/screens/app_info_settings_screen.dart:145
  ///
  /// In en, this message translates to:
  /// **'Download the latest APK from flick-player.site'**
  String get downloadTheLatestApkFromFlick;

  /// lib/features/settings/screens/app_info_settings_screen.dart:638
  ///
  /// In en, this message translates to:
  /// **'Download Update'**
  String get downloadUpdate;

  /// lib/features/settings/widgets/mini_player_customization.dart:107
  ///
  /// In en, this message translates to:
  /// **'{arg1} dp'**
  String dp(Object arg1);

  /// lib/features/settings/widgets/mini_player_customization.dart:131
  ///
  /// In en, this message translates to:
  /// **'{arg1} dp'**
  String dp2(Object arg1);

  /// lib/features/settings/widgets/mini_player_customization.dart:142
  ///
  /// In en, this message translates to:
  /// **'{arg1} dp'**
  String dp3(Object arg1);

  /// lib/features/player/screens/lyrics_sync_screen.dart:1705
  ///
  /// In en, this message translates to:
  /// **'Drag a boundary to stretch or shrink the word before it. The last boundary moves the next line.'**
  String get dragABoundaryToStretchOr;

  /// lib/widgets/equalizer/interactive_eq_graph.dart:129
  ///
  /// In en, this message translates to:
  /// **'Drag bands up or down'**
  String get dragBandsUpOrDown;

  /// lib/widgets/equalizer/interactive_eq_graph.dart:161
  ///
  /// In en, this message translates to:
  /// **'Drag to change frequency & gain'**
  String get dragToChangeFrequencyGain;

  /// lib/widgets/equalizer/interactive_eq_graph.dart:130
  ///
  /// In en, this message translates to:
  /// **'Drag to move • Pinch to widen/narrow'**
  String get dragToMovePinchToWiden;

  /// lib/widgets/equalizer/interactive_eq_graph.dart:160
  ///
  /// In en, this message translates to:
  /// **'Drag vertically to change gain'**
  String get dragVerticallyToChangeGain;

  /// lib/features/settings/screens/orbit_settings_screen.dart:180
  ///
  /// In en, this message translates to:
  /// **'Draw the curved arc behind the songs'**
  String get drawTheCurvedArcBehindThe;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1040
  ///
  /// In en, this message translates to:
  /// **'Drift {arg1} ms'**
  String driftMs(Object arg1);

  /// lib/features/settings/screens/support_flick_screen.dart:180
  ///
  /// In en, this message translates to:
  /// **'DSD / DSF Playback'**
  String get dsdDsfPlayback;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:713
  ///
  /// In en, this message translates to:
  /// **'DSD mode'**
  String get dsdMode;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1508
  ///
  /// In en, this message translates to:
  /// **'DSD Output Mode'**
  String get dsdOutputMode;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:918
  ///
  /// In en, this message translates to:
  /// **'DSD stream'**
  String get dsdStream;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:243
  ///
  /// In en, this message translates to:
  /// **'Duck on Notifications'**
  String get duckOnNotifications;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:429
  ///
  /// In en, this message translates to:
  /// **'Duplicate Cleaner'**
  String get duplicateCleaner;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:947
  ///
  /// In en, this message translates to:
  /// **'Duplicates removed using recommended picks.'**
  String get duplicatesRemovedUsingRecommendedPicks;

  /// lib/features/settings/screens/audio_settings_screen.dart:330
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:874
  ///
  /// In en, this message translates to:
  /// **'Duration Match'**
  String get durationMatch;

  /// lib/features/settings/screens/equalizer_screen.dart:3255
  ///
  /// In en, this message translates to:
  /// **'Dynamics'**
  String get dynamics;

  /// lib/data/repositories/recently_played_repository.dart:296
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get earlier;

  /// lib/features/menu/screens/menu_screen.dart:1759
  ///
  /// In en, this message translates to:
  /// **'Earlier standouts pulled back into view from your listening history.'**
  String get earlierStandoutsPulledBackIntoView;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:921
  ///
  /// In en, this message translates to:
  /// **'Edit Credentials'**
  String get editCredentials;

  /// lib/features/albums/screens/album_detail_screen.dart:313
  ///
  /// In en, this message translates to:
  /// **'Edit Description'**
  String get editDescription;

  /// lib/features/albums/screens/album_detail_screen.dart:339
  ///
  /// In en, this message translates to:
  /// **'Edit description'**
  String get editDescription2;

  /// lib/features/player/widgets/song_actions_sheet.dart:268
  ///
  /// In en, this message translates to:
  /// **'Edit Metadata'**
  String get editMetadata;

  /// lib/features/settings/screens/network_server_edit_screen.dart:368
  ///
  /// In en, this message translates to:
  /// **'Edit Server'**
  String get editServer;

  /// lib/features/player/widgets/inline_lyrics_panel.dart:208
  ///
  /// In en, this message translates to:
  /// **'Edit & Sync'**
  String get editSync;

  /// lib/features/player/screens/lyrics_sync_screen.dart:770
  ///
  /// In en, this message translates to:
  /// **'Edit Text'**
  String get editText;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:348
  ///
  /// In en, this message translates to:
  /// **'Edit Token'**
  String get editToken;

  /// lib/models/song.dart:327
  ///
  /// In en, this message translates to:
  /// **'Electric Sunset'**
  String get electricSunset;

  /// lib/features/folders/screens/folders_screen.dart:2039
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get empty;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1143
  ///
  /// In en, this message translates to:
  /// **'(Empty line)'**
  String get emptyLine;

  /// lib/features/settings/screens/library_settings_screen.dart:2184
  ///
  /// In en, this message translates to:
  /// **'Empty the library; files on disk are kept'**
  String get emptyTheLibraryFilesOnDisk;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1589
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get enable;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1584
  ///
  /// In en, this message translates to:
  /// **'Enable 432 Hz Tuning?'**
  String get enable432HzTuning;

  /// lib/features/settings/screens/interface_settings_screen.dart:88
  ///
  /// In en, this message translates to:
  /// **'Enable animated transitions and effects'**
  String get enableAnimatedTransitionsAndEffects;

  /// lib/features/settings/screens/equalizer_screen.dart:384
  ///
  /// In en, this message translates to:
  /// **'Enable EQ to edit'**
  String get enableEqToEdit;

  /// lib/features/settings/screens/library_settings_screen.dart:2049
  ///
  /// In en, this message translates to:
  /// **'Enable Full Library Access'**
  String get enableFullLibraryAccess;

  /// lib/features/settings/screens/interface_settings_screen.dart:101
  ///
  /// In en, this message translates to:
  /// **'Enable vibration on interactions'**
  String get enableVibrationOnInteractions;

  /// lib/features/settings/screens/equalizer_screen.dart:1200
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get enabled;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:998
  ///
  /// In en, this message translates to:
  /// **'Endpoint'**
  String get endpoint;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:628
  ///
  /// In en, this message translates to:
  /// **'Engine'**
  String get engine;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:101
  ///
  /// In en, this message translates to:
  /// **'Engine Selector'**
  String get engineSelector;

  /// lib/features/settings/screens/interface_settings_screen.dart:68
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// Language name shown in the language picker subtitle.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get french;

  /// lib/features/songs/screens/metadata_editor_screen.dart:126
  ///
  /// In en, this message translates to:
  /// **'Enter a valid {label} number'**
  String enterAValidNumber(Object label);

  /// lib/features/settings/screens/widget_settings_screen.dart:743
  ///
  /// In en, this message translates to:
  /// **'Enter a value from {arg1}% to {arg2}%'**
  String enterAValueFromTo(Object arg1, Object arg2);

  /// lib/features/songs/screens/metadata_editor_screen.dart:115
  ///
  /// In en, this message translates to:
  /// **'Enter a year (1–9999)'**
  String get enterAYear19999;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:458
  ///
  /// In en, this message translates to:
  /// **'Enter your API key'**
  String get enterYourApiKey;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:512
  ///
  /// In en, this message translates to:
  /// **'Enter your shared secret'**
  String get enterYourSharedSecret;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1000
  ///
  /// In en, this message translates to:
  /// **'EP {arg1}'**
  String ep(Object arg1);

  /// lib/features/settings/screens/equalizer_screen.dart:88
  ///
  /// In en, this message translates to:
  /// **'EQ & Dynamics'**
  String get eqDynamics;

  /// lib/features/settings/screens/audio_settings_screen.dart:245
  ///
  /// In en, this message translates to:
  /// **'Equal Power'**
  String get equalPower;

  /// lib/features/player/widgets/player_action_button_row.dart:756
  ///
  /// In en, this message translates to:
  /// **'Equalizer'**
  String get equalizer;

  /// lib/features/settings/screens/uac2_settings_screen.dart:226
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String error(Object error);

  /// lib/widgets/uac2/uac2_device_selector.dart:90
  ///
  /// In en, this message translates to:
  /// **'Error: {arg1}'**
  String error2(Object arg1);

  /// lib/features/settings/screens/uac2_settings_screen.dart:909
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error3;

  /// lib/widgets/uac2/uac2_device_capabilities.dart:89
  ///
  /// In en, this message translates to:
  /// **'Error loading capabilities: {error}'**
  String errorLoadingCapabilities(Object error);

  /// lib/features/player/widgets/add_to_playlist_sheet.dart:70
  ///
  /// In en, this message translates to:
  /// **'Error loading playlists'**
  String get errorLoadingPlaylists;

  /// lib/features/songs/screens/songs_screen.dart:1435
  ///
  /// In en, this message translates to:
  /// **'Error loading playlists: {error}'**
  String errorLoadingPlaylists2(Object error);

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1198
  ///
  /// In en, this message translates to:
  /// **'Error loading preference'**
  String get errorLoadingPreference;

  /// lib/features/songs/screens/songs_screen.dart:1834
  ///
  /// In en, this message translates to:
  /// **'Error loading songs'**
  String get errorLoadingSongs;

  /// lib/models/song.dart:349
  ///
  /// In en, this message translates to:
  /// **'Ethereal Tones'**
  String get etherealTones;

  /// lib/features/settings/screens/missing_metadata_screen.dart:78
  ///
  /// In en, this message translates to:
  /// **'Every album has artist and album tags.'**
  String get everyAlbumHasArtistAndAlbum;

  /// lib/features/settings/screens/library_settings_screen.dart:430
  ///
  /// In en, this message translates to:
  /// **'Every song is removed from your library. Files on disk are kept; rescan your folders to add them again.'**
  String get everySongIsRemovedFromYour;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:363
  ///
  /// In en, this message translates to:
  /// **'Exact Match'**
  String get exactMatch;

  /// No description provided for @bestMatches.
  ///
  /// In en, this message translates to:
  /// **'Best matches'**
  String get bestMatches;

  /// No description provided for @otherEditions.
  ///
  /// In en, this message translates to:
  /// **'Other editions'**
  String get otherEditions;

  /// No description provided for @otherPossibleMatches.
  ///
  /// In en, this message translates to:
  /// **'Other possible matches'**
  String get otherPossibleMatches;

  /// No description provided for @showBroaderResults.
  ///
  /// In en, this message translates to:
  /// **'Show other results'**
  String get showBroaderResults;

  /// No description provided for @hideBroaderResults.
  ///
  /// In en, this message translates to:
  /// **'Hide other results'**
  String get hideBroaderResults;

  /// No description provided for @noConfidentMatch.
  ///
  /// In en, this message translates to:
  /// **'No exact match found'**
  String get noConfidentMatch;

  /// lib/features/settings/screens/library_settings_screen.dart:1830
  ///
  /// In en, this message translates to:
  /// **'Exclude tiny clips, previews, and accidental scraps'**
  String get excludeTinyClipsPreviewsAndAccidental;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1049
  ///
  /// In en, this message translates to:
  /// **'Exclusive direct PCM is active and bypassing the Android mixer at the track\'s native rate.'**
  String get exclusiveDirectPcmIsActiveAnd;

  /// lib/widgets/uac2/usb_bit_perfect_prompt.dart:254
  ///
  /// In en, this message translates to:
  /// **'Exclusive USB bit-perfect re-engaged.'**
  String get exclusiveUsbBitPerfectReEngaged;

  /// lib/widgets/uac2/usb_bit_perfect_prompt.dart:291
  ///
  /// In en, this message translates to:
  /// **'Exclusive USB dropped to the Android mixer. Bit-perfect is paused.'**
  String get exclusiveUsbDroppedToTheAndroid;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1045
  ///
  /// In en, this message translates to:
  /// **'Exclusive USB is active and bypassing the Android mixer.'**
  String get exclusiveUsbIsActiveAndBypassing;

  /// lib/widgets/uac2/usb_bit_perfect_prompt.dart:255
  ///
  /// In en, this message translates to:
  /// **'Exclusive USB is still unavailable. Check the USB diagnostics.'**
  String get exclusiveUsbIsStillUnavailableCheck;

  /// lib/features/settings/widgets/mini_player_customization.dart:329
  ///
  /// In en, this message translates to:
  /// **'Expanded'**
  String get expanded;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:179
  ///
  /// In en, this message translates to:
  /// **'Expanded Header Art'**
  String get expandedHeaderArt;

  /// lib/services/eq_preset_file_service.dart:90
  ///
  /// In en, this message translates to:
  /// **'Expected a JSON object.'**
  String get expectedAJsonObject;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:96
  ///
  /// In en, this message translates to:
  /// **'Experimental'**
  String get experimental;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1559
  ///
  /// In en, this message translates to:
  /// **'Experimental — down-tune playback by 432/440. This disables bit-perfect passthrough and runs the DSP path.'**
  String get experimentalDownTunePlaybackBy432;

  /// lib/features/playlists/screens/playlists_screen.dart:628
  ///
  /// In en, this message translates to:
  /// **'Export as .m3u'**
  String get exportAsM3u;

  /// lib/features/playlists/screens/playlists_screen.dart:638
  ///
  /// In en, this message translates to:
  /// **'Export as .m3u8'**
  String get exportAsM3u8;

  /// lib/features/recap/screens/replay_studio_screen.dart:771
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCsv;

  /// lib/features/settings/screens/equalizer_screen.dart:751
  ///
  /// In en, this message translates to:
  /// **'Export current preset'**
  String get exportCurrentPreset;

  /// lib/features/settings/screens/equalizer_screen.dart:626
  ///
  /// In en, this message translates to:
  /// **'Export equalizer preset'**
  String get exportEqualizerPreset;

  /// lib/features/playlists/screens/playlists_screen.dart:533
  ///
  /// In en, this message translates to:
  /// **'Export failed: {e}'**
  String exportFailed(Object e);

  /// lib/features/settings/screens/equalizer_screen.dart:652
  ///
  /// In en, this message translates to:
  /// **'Export format'**
  String get exportFormat;

  /// lib/features/recap/screens/replay_studio_screen.dart:772
  ///
  /// In en, this message translates to:
  /// **'Export TXT'**
  String get exportTxt;

  /// lib/features/settings/screens/equalizer_screen.dart:639
  ///
  /// In en, this message translates to:
  /// **'Exported preset to {savePath}'**
  String exportedPresetTo(Object savePath);

  /// lib/features/settings/screens/equalizer_screen.dart:645
  ///
  /// In en, this message translates to:
  /// **'Exported preset to {fallbackPath}'**
  String exportedPresetTo2(Object fallbackPath);

  /// lib/features/playlists/screens/playlists_screen.dart:525
  ///
  /// In en, this message translates to:
  /// **'Exported {arg1} songs to \"{arg2}\".'**
  String exportedSongsTo(Object arg1, Object arg2);

  /// lib/features/settings/screens/audio_settings_screen.dart:120
  ///
  /// In en, this message translates to:
  /// **'Extended Volume'**
  String get extendedVolume;

  /// lib/features/folders/screens/folders_screen.dart:782
  ///
  /// In en, this message translates to:
  /// **'External'**
  String get externalLabel;

  /// lib/services/metadata_editor_service.dart:73
  ///
  /// In en, this message translates to:
  /// **'External songs cannot be edited.'**
  String get externalSongsCannotBeEdited;

  /// lib/features/songs/screens/metadata_editor_screen.dart:318
  ///
  /// In en, this message translates to:
  /// **'External songs cannot be edited'**
  String get externalSongsCannotBeEdited2;

  /// lib/features/recap/screens/replay_studio_screen.dart:684
  ///
  /// In en, this message translates to:
  /// **'Extra covers'**
  String get extraCovers;

  /// lib/widgets/uac2/uac2_fallback_manager.dart:61
  ///
  /// In en, this message translates to:
  /// **'Failed to activate fallback'**
  String get failedToActivateFallback;

  /// lib/features/songs/screens/songs_screen.dart:1289
  ///
  /// In en, this message translates to:
  /// **'Failed to add \"{arg1}\" to favorites'**
  String failedToAddToFavorites(Object arg1);

  /// lib/features/settings/screens/library_settings_screen.dart:288
  ///
  /// In en, this message translates to:
  /// **'Failed to clear cache: {e}'**
  String failedToClearCache(Object e);

  /// lib/widgets/uac2/uac2_fallback_manager.dart:81
  ///
  /// In en, this message translates to:
  /// **'Failed to deactivate fallback'**
  String get failedToDeactivateFallback;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Failed to download album art (HTTP {status}).'**
  String failedToDownloadAlbumArt(int status);

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Failed to get persisted URIs: {error}'**
  String failedToGetPersistedUris(String? error);

  /// lib/features/settings/screens/equalizer_screen.dart:566
  ///
  /// In en, this message translates to:
  /// **'Failed to import preset file.'**
  String get failedToImportPresetFile;

  /// lib/features/settings/screens/library_settings_screen.dart:224
  ///
  /// In en, this message translates to:
  /// **'Failed to open All Files Access settings: {e}'**
  String failedToOpenAllFilesAccess(Object e);

  /// lib/features/settings/screens/library_settings_screen.dart:203
  ///
  /// In en, this message translates to:
  /// **'Failed to open battery optimization settings: {e}'**
  String failedToOpenBatteryOptimizationSettings(Object e);

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Failed to open folder picker: {error}'**
  String failedToOpenFolderPicker(String? error);

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Failed to persist folder access'**
  String get failedToPersistFolderAccess;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Failed to persist permission: {error}'**
  String failedToPersistPermission(String? error);

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Failed to read battery optimization status: {error}'**
  String failedToReadBatteryOptimizationStatus(String? error);

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Failed to release permission: {error}'**
  String failedToReleasePermission(String? error);

  /// lib/features/settings/screens/library_settings_screen.dart:501
  ///
  /// In en, this message translates to:
  /// **'Failed to remove folder: {e}'**
  String failedToRemoveFolder(Object e);

  /// lib/features/settings/screens/library_settings_screen.dart:445
  ///
  /// In en, this message translates to:
  /// **'Failed to remove songs: {e}'**
  String failedToRemoveSongs(Object e);

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Failed to request battery optimization bypass: {error}'**
  String failedToRequestBatteryOptimizationBypass(String? error);

  /// lib/features/player/widgets/share/share_bottom_sheet.dart:171
  ///
  /// In en, this message translates to:
  /// **'Failed to save'**
  String get failedToSave;

  /// lib/services/metadata_editor_service.dart:100
  ///
  /// In en, this message translates to:
  /// **'Failed to save metadata: {e}'**
  String failedToSaveMetadata(Object e);

  /// lib/features/songs/screens/metadata_editor_screen.dart:204
  ///
  /// In en, this message translates to:
  /// **'Failed to save metadata.'**
  String get failedToSaveMetadata2;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Failed to save the recap image to your gallery.'**
  String get failedToSaveTheRecapImage;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Failed to search album art online.'**
  String get failedToSearchAlbumArtOnline;

  /// lib/widgets/uac2/uac2_stream_config.dart:270
  ///
  /// In en, this message translates to:
  /// **'Failed to start streaming'**
  String get failedToStartStreaming;

  /// lib/widgets/uac2/uac2_stream_config.dart:283
  ///
  /// In en, this message translates to:
  /// **'Failed to stop streaming'**
  String get failedToStopStreaming;

  /// lib/services/playlist_service.dart:655
  ///
  /// In en, this message translates to:
  /// **'Failed to write playlist file'**
  String get failedToWritePlaylistFile;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Failed to write tags to the file.'**
  String get failedToWriteTagsToTheFile;

  /// lib/models/album_color_mode.dart:35
  ///
  /// In en, this message translates to:
  /// **'Faint hue shift from album art.'**
  String get faintHueShiftFromAlbumArt;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:706
  ///
  /// In en, this message translates to:
  /// **'Fallback'**
  String get fallback;

  /// lib/widgets/uac2/uac2_fallback_manager.dart:136
  ///
  /// In en, this message translates to:
  /// **'Fallback Audio'**
  String get fallbackAudio;

  /// lib/widgets/uac2/uac2_fallback_manager.dart:60
  ///
  /// In en, this message translates to:
  /// **'Fallback audio activated'**
  String get fallbackAudioActivated;

  /// lib/widgets/uac2/uac2_fallback_manager.dart:80
  ///
  /// In en, this message translates to:
  /// **'Fallback audio deactivated'**
  String get fallbackAudioDeactivated;

  /// lib/widgets/uac2/uac2_fallback_manager.dart:197
  ///
  /// In en, this message translates to:
  /// **'Fallback audio will be used if UAC2 device fails'**
  String get fallbackAudioWillBeUsedIf;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:186
  ///
  /// In en, this message translates to:
  /// **'Fast direct tracking — immediate response'**
  String get fastDirectTrackingImmediateResponse;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:192
  ///
  /// In en, this message translates to:
  /// **'Fast Index Scrolling'**
  String get fastIndexScrolling;

  /// lib/widgets/common/detail_header.dart:257
  ///
  /// In en, this message translates to:
  /// **'Favorite all'**
  String get favoriteAll;

  /// lib/features/settings/screens/interface_settings_screen.dart:289
  ///
  /// In en, this message translates to:
  /// **'Favorite Removal'**
  String get favoriteRemoval;

  /// lib/features/menu/screens/menu_screen.dart:1408
  ///
  /// In en, this message translates to:
  /// **'Favorite Songs'**
  String get favoriteSongs;

  /// lib/features/favorites/screens/favorites_screen.dart:301
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @serverIntegration.
  ///
  /// In en, this message translates to:
  /// **'Server integration'**
  String get serverIntegration;

  /// No description provided for @syncFavorites.
  ///
  /// In en, this message translates to:
  /// **'Sync favorites'**
  String get syncFavorites;

  /// No description provided for @syncFavoritesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep favorites in sync with this server. Off by default.'**
  String get syncFavoritesSubtitle;

  /// No description provided for @reportPlayback.
  ///
  /// In en, this message translates to:
  /// **'Report playback'**
  String get reportPlayback;

  /// No description provided for @reportPlaybackSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share now playing and listening activity with this server. Off by default.'**
  String get reportPlaybackSubtitle;

  /// No description provided for @fullRescan.
  ///
  /// In en, this message translates to:
  /// **'Full rescan'**
  String get fullRescan;

  /// No description provided for @fullRescanSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Rebuild this server\'s library inventory'**
  String get fullRescanSubtitle;

  /// No description provided for @metadataEnrichment.
  ///
  /// In en, this message translates to:
  /// **'Metadata enrichment'**
  String get metadataEnrichment;

  /// No description provided for @metadataEnrichmentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read bounded file prefixes after listing to fill tags and audio details. Off by default.'**
  String get metadataEnrichmentSubtitle;

  /// lib/features/menu/screens/menu_screen.dart:1757
  ///
  /// In en, this message translates to:
  /// **'Favorites you have not revisited lately'**
  String get favoritesYouHaveNotRevisitedLately;

  /// lib/features/milestone/screens/milestones_screen.dart:503
  ///
  /// In en, this message translates to:
  /// **'Feb'**
  String get feb;

  /// lib/features/settings/screens/equalizer_screen.dart:3654
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get feedback;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:909
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get file;

  /// lib/features/songs/screens/metadata_editor_screen.dart:444
  ///
  /// In en, this message translates to:
  /// **'File Information'**
  String get fileInformation;

  /// lib/services/metadata_editor_service.dart: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'This file is no longer available. It may have been moved or deleted. Rescan the library, then try again.'**
  String get fileIsNoLongerAvailable;

  /// lib/features/player/widgets/song_metadata_sheet.dart:82
  ///
  /// In en, this message translates to:
  /// **'File Path'**
  String get filePath;

  /// lib/features/settings/screens/library_settings_screen.dart:982
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} files'**
  String files(Object done, Object total);

  /// lib/features/settings/screens/missing_metadata_screen.dart:128
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} file} other{{count} files}}'**
  String files2(int count);

  /// lib/features/settings/screens/library_settings_screen.dart:984
  ///
  /// In en, this message translates to:
  /// **'{arg1} files checked…'**
  String filesChecked(Object arg1);

  /// lib/features/settings/screens/equalizer_screen.dart:3602
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// lib/features/songs/screens/songs_screen.dart:2894
  ///
  /// In en, this message translates to:
  /// **'FILTER BY FORMAT'**
  String get filterByFormat;

  /// lib/features/settings/screens/library_settings_screen.dart:1781
  ///
  /// In en, this message translates to:
  /// **'Filter files, size limits, and playlist import options'**
  String get filterFilesSizeLimitsAndPlaylist;

  /// lib/features/settings/screens/logs_screen.dart:355
  ///
  /// In en, this message translates to:
  /// **'Filter logs…'**
  String get filterLogs;

  /// lib/features/settings/screens/library_settings_screen.dart:1815
  ///
  /// In en, this message translates to:
  /// **'Filter Non-Music Files & Folders'**
  String get filterNonMusicFilesFolders;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:395
  ///
  /// In en, this message translates to:
  /// **'Find and clean up duplicate songs'**
  String get findAndCleanUpDuplicateSongs;

  /// lib/features/settings/screens/library_settings_screen.dart:2148
  ///
  /// In en, this message translates to:
  /// **'Find and remove duplicate songs'**
  String get findAndRemoveDuplicateSongs;

  /// lib/features/search/screens/search_screen.dart:249
  ///
  /// In en, this message translates to:
  /// **'Find songs, artists, albums, folders…'**
  String get findSongsArtistsAlbumsFolders;

  /// lib/features/settings/screens/audio_settings_screen.dart:214
  ///
  /// In en, this message translates to:
  /// **'Fine-tune the overall gain'**
  String get fineTuneTheOverallGain;

  /// lib/features/settings/screens/library_settings_screen.dart:1170
  ///
  /// In en, this message translates to:
  /// **'Finishing metadata enrichment…'**
  String get finishingMetadataEnrichment;

  /// lib/app/app.dart:504
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Finishing metadata for {count} song…} other{Finishing metadata for {count} songs…}}'**
  String finishingMetadataForSongs(int count);

  /// lib/features/menu/screens/restarting_screen.dart:13
  ///
  /// In en, this message translates to:
  /// **'Finishing up…'**
  String get finishingUp;

  /// lib/features/settings/screens/network_sources_screen.dart:116
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get fix;

  /// lib/features/settings/screens/library_settings_screen.dart:2213
  ///
  /// In en, this message translates to:
  /// **'Fix Missing Metadata'**
  String get fixMissingMetadata;

  /// lib/features/settings/screens/equalizer_screen.dart:1741
  ///
  /// In en, this message translates to:
  /// **'31 fixed bands'**
  String get fixedBands;

  /// lib/features/settings/screens/equalizer_screen.dart:1780
  ///
  /// In en, this message translates to:
  /// **'Fixed center frequencies with a {arg1} dB range. Tap to interact.'**
  String fixedCenterFrequenciesWithADb(Object arg1);

  /// lib/services/eq_preset_service.dart:280
  ///
  /// In en, this message translates to:
  /// **'Flat'**
  String get flat;

  /// lib/features/settings/screens/equalizer_screen.dart:1748
  ///
  /// In en, this message translates to:
  /// **'Flat response'**
  String get flatResponse;

  /// lib/features/settings/screens/app_info_settings_screen.dart:547
  ///
  /// In en, this message translates to:
  /// **'Flick'**
  String get flick;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:604
  ///
  /// In en, this message translates to:
  /// **'Flick can attempt to prefer a specific codec above, but success depends on your device, headset, and Android version. Codec forcing uses a hidden system API and may not work on non-rooted devices.'**
  String get flickCanAttemptToPreferA;

  /// lib/features/settings/screens/privacy_policy_screen.dart:71
  ///
  /// In en, this message translates to:
  /// **'Flick can receive playback handoffs from Latch (another Moss app). Playback intents contain only song file paths/metadata. No personal data is exchanged. The integration is entirely local.'**
  String get flickCanReceivePlaybackHandoffsFrom;

  /// lib/features/settings/screens/app_info_settings_screen.dart:176
  ///
  /// In en, this message translates to:
  /// **'Flick checks GitHub Releases for updates whenever you are online'**
  String get flickChecksFlickPlayerSiteFor;

  /// lib/features/settings/screens/support_flick_screen.dart:138
  ///
  /// In en, this message translates to:
  /// **'Flick is built and maintained by one person with zero budget. No team, no funding, no ads.'**
  String get flickIsBuiltAndMaintainedBy;

  /// lib/features/settings/screens/logs_screen.dart:110
  ///
  /// In en, this message translates to:
  /// **'Flick logs'**
  String get flickLogs;

  /// lib/services/metadata_editor_service.dart: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Flick no longer has permission to edit this file. Re-add its folder in Settings to grant edit access, then try again.'**
  String get flickNoLongerHasPermissionToEditThisFile;

  /// lib/features/settings/screens/app_info_settings_screen.dart:444
  ///
  /// In en, this message translates to:
  /// **'Flick Player'**
  String get flickPlayer;

  /// lib/features/settings/screens/privacy_policy_screen.dart:36
  ///
  /// In en, this message translates to:
  /// **'Flick Player does not require an account and does not collect personal information, usage analytics, crash reports, or advertising identifiers. We do not sell your data or send your library or listening history to our servers. Optional integrations send data directly to the services you enable; see the sections below.'**
  String get flickPlayerDoesNotCollectStore;

  /// lib/features/player/widgets/player_layout_sheet.dart:930
  ///
  /// In en, this message translates to:
  /// **'Flick Preview'**
  String get flickPreview;

  /// lib/features/menu/screens/menu_screen.dart:1089
  ///
  /// In en, this message translates to:
  /// **'Flick Replay'**
  String get flickReplay;

  /// lib/features/settings/screens/app_info_settings_screen.dart:175
  ///
  /// In en, this message translates to:
  /// **'Flick scans for Play Store updates whenever you are online'**
  String get flickScansForPlayStoreUpdates;

  /// lib/features/settings/screens/support_flick_screen.dart:145
  ///
  /// In en, this message translates to:
  /// **'Flick will always be free. Donations keep the project alive without paywalls or subscriptions.'**
  String get flickWillAlwaysBeFreeDonations;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:343
  ///
  /// In en, this message translates to:
  /// **'Flick will force your chosen codec on connect'**
  String get flickWillForceYourChosenCodec;

  /// lib/features/settings/screens/app_info_settings_screen.dart:230
  ///
  /// In en, this message translates to:
  /// **'FlickPlayer'**
  String get flickplayer;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:154
  ///
  /// In en, this message translates to:
  /// **'Floating Island'**
  String get floatingIsland;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:83
  ///
  /// In en, this message translates to:
  /// **'Floating Mini-Player'**
  String get floatingMiniPlayer;

  /// lib/models/playback_context.dart:13
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get folder;

  /// lib/services/library_scanner_service.dart:1576
  ///
  /// In en, this message translates to:
  /// **'Folder access was lost. Add the folder again to restore access.'**
  String get folderAccessLostReselect;

  /// lib/features/folders/screens/folders_screen.dart:2258
  ///
  /// In en, this message translates to:
  /// **'FOLDER LIMIT'**
  String get folderLimit;

  /// lib/features/folders/screens/folders_screen.dart:2588
  ///
  /// In en, this message translates to:
  /// **'Folder Name'**
  String get folderName;

  /// lib/features/settings/screens/library_settings_screen.dart:996
  ///
  /// In en, this message translates to:
  /// **'Folder {current} of {total}'**
  String folderOf(Object current, Object total);

  /// lib/widgets/common/floating_scan_progress.dart:403
  ///
  /// In en, this message translates to:
  /// **'Folder {current} of {total}'**
  String folderOf2(Object current, Object total);

  /// lib/features/folders/screens/folders_screen.dart:2590
  ///
  /// In en, this message translates to:
  /// **'Folder Song Count'**
  String get folderSongCount;

  /// lib/features/folders/screens/folders_screen.dart:320
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get folders;

  /// lib/features/settings/screens/library_settings_screen.dart:1474
  ///
  /// In en, this message translates to:
  /// **'{arg1} folders'**
  String folders2(Object arg1);

  /// lib/features/settings/screens/settings_screen.dart:84
  ///
  /// In en, this message translates to:
  /// **'Folders, scanning, and duplicates'**
  String get foldersScanningAndDuplicates;

  /// lib/features/folders/screens/folders_screen.dart:2267
  ///
  /// In en, this message translates to:
  /// **'Folders shown per page'**
  String get foldersShownPerPage;

  /// lib/features/settings/screens/widget_settings_screen.dart:235
  ///
  /// In en, this message translates to:
  /// **'Font Scale'**
  String get fontScale;

  /// lib/features/recap/screens/replay_studio_screen.dart:689
  ///
  /// In en, this message translates to:
  /// **'Footer line'**
  String get footerLine;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1681
  ///
  /// In en, this message translates to:
  /// **'Prefer DoP'**
  String get forceDop;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1641
  ///
  /// In en, this message translates to:
  /// **'Prefer DoP — Sends DSD over a PCM carrier to a USB DAC'**
  String get forceDopAlwaysUseDsdOver;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1672
  ///
  /// In en, this message translates to:
  /// **'Convert to PCM'**
  String get forcePcm;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1639
  ///
  /// In en, this message translates to:
  /// **'Convert to PCM — Always converts DSD to PCM for compatibility and DSP'**
  String get forcePcmAlwaysConvertDsdTo;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:551
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get format;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:218
  ///
  /// In en, this message translates to:
  /// **'Format controls are disabled. The engine uses its default format.'**
  String get formatControlsAreDisabledTheEngine;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:233
  ///
  /// In en, this message translates to:
  /// **'Format Strategy'**
  String get formatStrategy;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:217
  ///
  /// In en, this message translates to:
  /// **'Format strategy and custom format controls are active.'**
  String get formatStrategyAndCustomFormatControls;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:244
  ///
  /// In en, this message translates to:
  /// **'Format strategy is disabled in Bit-perfect (USB DAC) mode because exact sample rate matching is required. Disable Bit-perfect (USB DAC) to change format preferences.'**
  String get formatStrategyIsDisabledInBit;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:249
  ///
  /// In en, this message translates to:
  /// **'Format strategy is unavailable because Audio Format is disabled in Settings.'**
  String get formatStrategyIsUnavailableBecauseAudio;

  /// lib/features/settings/screens/widgets/autoeq_search_sheet.dart:121
  ///
  /// In en, this message translates to:
  /// **'Found \"{arg1}\" online.'**
  String foundOnline(Object arg1);

  /// Inline feedback when AutoEq online lookup returns multiple preset variants.
  ///
  /// In en, this message translates to:
  /// **'Found {arg1} online presets. Pick a variant.'**
  String foundOnlineVariants(Object arg1);

  /// lib/features/player/widgets/bit_perfect_indicator.dart:988
  ///
  /// In en, this message translates to:
  /// **'{arg1} fr/pkt'**
  String frPkt(Object arg1);

  /// lib/features/settings/screens/support_flick_screen.dart:143
  ///
  /// In en, this message translates to:
  /// **'Free & Open Source'**
  String get freeOpenSource;

  /// lib/features/settings/screens/equalizer_screen.dart:2623
  ///
  /// In en, this message translates to:
  /// **'Freq'**
  String get freq;

  /// lib/features/settings/screens/equalizer_screen.dart:2611
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get frequency;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:119
  ///
  /// In en, this message translates to:
  /// **'Frequency Focus'**
  String get frequencyFocus;

  /// lib/features/menu/screens/menu_screen.dart:1774
  ///
  /// In en, this message translates to:
  /// **'Fresh Additions'**
  String get freshAdditions;

  /// lib/widgets/common/fetched_description.dart:41
  ///
  /// In en, this message translates to:
  /// **'From {sourceLabel}'**
  String from(Object sourceLabel);

  /// lib/features/settings/widgets/mini_player_customization.dart:137
  ///
  /// In en, this message translates to:
  /// **'From square corners to a rounded bar'**
  String get fromSquareCornersToARounded;

  /// lib/models/player_screen_mode.dart:26
  ///
  /// In en, this message translates to:
  /// **'Full-bleed album art with the current cinematic look.'**
  String get fullBleedAlbumArtWithThe;

  /// lib/features/settings/screens/interface_settings_screen.dart:264
  ///
  /// In en, this message translates to:
  /// **'Full Library'**
  String get fullLibrary;

  /// lib/features/settings/screens/library_settings_screen.dart:1884
  ///
  /// In en, this message translates to:
  /// **'Full Library Access'**
  String get fullLibraryAccess;

  /// lib/providers/tutorial_provider.dart:48
  ///
  /// In en, this message translates to:
  /// **'Full Player'**
  String get fullPlayer;

  /// lib/features/settings/screens/library_settings_screen.dart:708
  ///
  /// In en, this message translates to:
  /// **'Full scan'**
  String get fullScan;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:124
  ///
  /// In en, this message translates to:
  /// **'Full Spectrum'**
  String get fullSpectrum;

  /// lib/features/player/widgets/player_layout_sheet.dart:304
  ///
  /// In en, this message translates to:
  /// **'Full-view card size'**
  String get fullViewCardSize;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:164
  ///
  /// In en, this message translates to:
  /// **'Full-view Card Size'**
  String get fullViewCardSize2;

  /// lib/features/player/widgets/player_layout_sheet.dart:152
  ///
  /// In en, this message translates to:
  /// **'Fullscreen'**
  String get fullscreen;

  /// lib/features/settings/screens/support_flick_screen.dart:182
  ///
  /// In en, this message translates to:
  /// **'Funding native DSD/DSF playback development — a highly requested feature for audiophiles.'**
  String get fundingNativeDsdDsfPlaybackDevelopment;

  /// lib/features/settings/screens/equalizer_screen.dart:3511
  ///
  /// In en, this message translates to:
  /// **'FX off'**
  String get fxOff;

  /// lib/features/settings/screens/equalizer_screen.dart:3511
  ///
  /// In en, this message translates to:
  /// **'FX on'**
  String get fxOn;

  /// lib/features/settings/screens/equalizer_screen.dart:2666
  ///
  /// In en, this message translates to:
  /// **'Gain'**
  String get gain;

  /// lib/features/recap/screens/replay_studio_screen.dart:610
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get gallery;

  /// lib/features/settings/widgets/mini_player_customization.dart:101
  ///
  /// In en, this message translates to:
  /// **'Gap Above Navigation'**
  String get gapAboveNavigation;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:272
  ///
  /// In en, this message translates to:
  /// **'Gapless Playback'**
  String get gaplessPlayback;

  /// lib/features/settings/screens/settings_screen.dart:104
  ///
  /// In en, this message translates to:
  /// **'Gapless, view mode, and appearance'**
  String get gaplessViewModeAndAppearance;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:26
  ///
  /// In en, this message translates to:
  /// **'{arg1} GB'**
  String gb(Object arg1);

  /// lib/features/menu/screens/menu_screen.dart:846
  ///
  /// In en, this message translates to:
  /// **'Generated from your listening habits, favorites, and newest additions.'**
  String get generatedFromYourListeningHabitsFavorites;

  /// lib/features/player/widgets/song_metadata_sheet.dart:70
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get genre;

  /// lib/features/settings/screens/orbit_settings_screen.dart:21
  ///
  /// In en, this message translates to:
  /// **'Geometry'**
  String get geometry;

  /// lib/features/settings/screens/app_info_settings_screen.dart:639
  ///
  /// In en, this message translates to:
  /// **'Get the latest APK from flick-player.site'**
  String get getTheLatestApkFromFlick;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:404
  ///
  /// In en, this message translates to:
  /// **'Get your API credentials'**
  String get getYourApiCredentials;

  /// lib/features/settings/screens/app_info_settings_screen.dart:489
  ///
  /// In en, this message translates to:
  /// **'GitHub'**
  String get github;

  /// lib/features/player/widgets/song_actions_sheet.dart:324
  ///
  /// In en, this message translates to:
  /// **'Go to Album'**
  String get goToAlbum;

  /// lib/features/player/widgets/song_actions_sheet.dart:315
  ///
  /// In en, this message translates to:
  /// **'Go to Artist'**
  String get goToArtist;

  /// lib/features/menu/screens/menu_screen.dart:275
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get goodAfternoon;

  /// lib/features/menu/screens/menu_screen.dart:276
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get goodEvening;

  /// lib/features/menu/screens/menu_screen.dart:274
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get goodMorning;

  /// lib/features/player/screens/lyrics_sync_screen.dart:721
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get gotIt;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:235
  ///
  /// In en, this message translates to:
  /// **'Grant Bluetooth access'**
  String get grantBluetoothAccess;

  /// lib/features/settings/screens/library_settings_screen.dart:1886
  ///
  /// In en, this message translates to:
  /// **'Granted — scans read every volume directly, including DSD/DSF/WavPack'**
  String get grantedScansReadEveryVolumeDirectly;

  /// lib/features/settings/screens/equalizer_screen.dart:4162
  ///
  /// In en, this message translates to:
  /// **'Graphic'**
  String get graphic;

  /// lib/features/settings/screens/equalizer_screen.dart:1735
  ///
  /// In en, this message translates to:
  /// **'Graphic EQ'**
  String get graphicEq;

  /// lib/features/settings/screens/widget_settings_screen.dart:291
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get green;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:152
  ///
  /// In en, this message translates to:
  /// **'Grouping by title & artist — this is usually quick.'**
  String get groupingByTitleArtistThisIs;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:626
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get groups;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:394
  ///
  /// In en, this message translates to:
  /// **'{arg1} groups • {arg2} to remove'**
  String groupsToRemove(Object arg1, Object arg2);

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:556
  ///
  /// In en, this message translates to:
  /// **'{arg1} groups • {toRemove} to remove'**
  String groupsToRemove2(Object arg1, Object toRemove);

  /// lib/features/settings/widgets/mini_player_customization.dart:126
  ///
  /// In en, this message translates to:
  /// **'Grows further if larger system text needs room'**
  String get growsFurtherIfLargerSystemText;

  /// lib/features/recently_added/screens/recently_added_screen.dart:493
  ///
  /// In en, this message translates to:
  /// **'{arg1}h ago'**
  String hAgo(Object arg1);

  /// lib/features/settings/screens/interface_settings_screen.dart:100
  ///
  /// In en, this message translates to:
  /// **'Haptic Feedback'**
  String get hapticFeedback;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1153
  ///
  /// In en, this message translates to:
  /// **'Hardware (USB DAC)'**
  String get hardwareUsbDac;

  /// lib/widgets/uac2/uac2_volume_control.dart:246
  ///
  /// In en, this message translates to:
  /// **'Hardware volume is detected, but writes stay blocked while live direct USB playback is active.'**
  String get hardwareVolumeIsDetectedButWrites;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:1579
  ///
  /// In en, this message translates to:
  /// **'Has artwork'**
  String get hasArtwork;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:241
  ///
  /// In en, this message translates to:
  /// **'Having more than 4 buttons may cause text labels to compress. Consider reducing the button spacing below.'**
  String get havingMoreThan4ButtonsMay;

  /// lib/features/menu/screens/menu_screen.dart:1765
  ///
  /// In en, this message translates to:
  /// **'Heavy Rotation'**
  String get heavyRotation;

  /// lib/features/settings/screens/uac2_settings_screen.dart:715
  ///
  /// In en, this message translates to:
  /// **'Held'**
  String get held;

  /// lib/features/settings/screens/settings_screen.dart:230
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get help;

  /// lib/features/settings/screens/settings_screen.dart:237
  ///
  /// In en, this message translates to:
  /// **'Help & Manual'**
  String get helpManual;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:417
  ///
  /// In en, this message translates to:
  /// **'Hi-Res Direct'**
  String get hiResDirect;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:202
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get hidden;

  /// lib/features/player/widgets/player_action_button_row.dart:440
  ///
  /// In en, this message translates to:
  /// **'Hide lyrics'**
  String get hideLyrics;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:79
  ///
  /// In en, this message translates to:
  /// **'Hide navigation buttons after being idle'**
  String get hideNavigationButtonsAfterBeingIdle;

  /// lib/features/settings/screens/network_server_edit_screen.dart:765
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// lib/features/settings/screens/library_settings_screen.dart:1843
  ///
  /// In en, this message translates to:
  /// **'Hide short stingers, ringtones, and voice fragments'**
  String get hideShortStingersRingtonesAndVoice;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:157
  ///
  /// In en, this message translates to:
  /// **'Hide the floating mini-player pill'**
  String get hideTheFloatingMiniPlayerPill;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:206
  ///
  /// In en, this message translates to:
  /// **'Hide the index rail after inactivity'**
  String get hideTheIndexRailAfterInactivity;

  /// lib/features/player/widgets/player_action_button_row.dart:551
  ///
  /// In en, this message translates to:
  /// **'Hide visualizer'**
  String get hideVisualizer;

  /// lib/features/player/widgets/song_actions_sheet.dart:305
  ///
  /// In en, this message translates to:
  /// **'Hide Visualizer'**
  String get hideVisualizer2;

  /// lib/features/settings/screens/orbit_settings_screen.dart:158
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get high;

  /// lib/features/settings/screens/interface_settings_screen.dart:235
  ///
  /// In en, this message translates to:
  /// **'High (120Hz)'**
  String get high120hz;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:149
  ///
  /// In en, this message translates to:
  /// **'High frequencies only'**
  String get highFrequenciesOnly;

  /// lib/providers/equalizer_provider.dart:35
  ///
  /// In en, this message translates to:
  /// **'High Pass'**
  String get highPass;

  /// lib/features/menu/screens/menu_screen.dart:497
  ///
  /// In en, this message translates to:
  /// **'Flick\'s High Quality Engine'**
  String get highQuality;

  /// lib/features/menu/screens/menu_screen.dart:390
  ///
  /// In en, this message translates to:
  /// **'Flick\'s High Quality Engine'**
  String get highQualityEngine;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:487
  ///
  /// In en, this message translates to:
  /// **'Efficient, widely supported'**
  String get highQualityWidelySupported;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:489
  ///
  /// In en, this message translates to:
  /// **'High-resolution aptX'**
  String get highResolutionAptx;

  /// lib/providers/equalizer_provider.dart:31
  ///
  /// In en, this message translates to:
  /// **'High Shelf'**
  String get highShelf;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:491
  ///
  /// In en, this message translates to:
  /// **'Highest bitrate (up to 990 kbps)'**
  String get highestBitrateUpTo990Kbps;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1211
  ///
  /// In en, this message translates to:
  /// **'Highest supported rate'**
  String get highestQuality;

  /// lib/features/recently_played/screens/recently_played_screen.dart:208
  ///
  /// In en, this message translates to:
  /// **'History cleared'**
  String get historyCleared;

  /// lib/features/settings/screens/interface_settings_screen.dart:307
  ///
  /// In en, this message translates to:
  /// **'Hold a song to unfavorite'**
  String get holdASongToUnfavorite;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:24
  ///
  /// In en, this message translates to:
  /// **'Home Screen Sections'**
  String get homeScreenSections;

  /// lib/features/settings/screens/orbit_settings_screen.dart:50
  ///
  /// In en, this message translates to:
  /// **'Horizontal Reach'**
  String get horizontalReach;

  /// lib/services/milestone_service.dart:226
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{hour} other{hours}}'**
  String hourUnit(int count);

  /// lib/features/settings/screens/orbit_settings_screen.dart:51
  ///
  /// In en, this message translates to:
  /// **'How far the arc opens from the left edge'**
  String get howFarTheArcOpensFrom;

  /// Horizontal Reach description for the right-side portrait Orbit.
  ///
  /// In en, this message translates to:
  /// **'How far the arc opens from the right edge'**
  String get howFarTheArcOpensFromRight;

  /// lib/features/settings/screens/orbit_settings_screen.dart:126
  ///
  /// In en, this message translates to:
  /// **'How much side cards shrink away from center'**
  String get howMuchSideCardsShrinkAway;

  /// lib/features/settings/screens/app_info_settings_screen.dart:667
  ///
  /// In en, this message translates to:
  /// **'How we handle your data'**
  String get howWeHandleYourData;

  /// lib/features/settings/screens/orbit_settings_screen.dart:92
  ///
  /// In en, this message translates to:
  /// **'How wide each card spans across the screen'**
  String get howWideEachCardSpansAcross;

  /// lib/features/settings/screens/network_server_edit_screen.dart:77
  ///
  /// In en, this message translates to:
  /// **'Encrypted on this device; used for HTTP Basic sign-in'**
  String get httpBasicNeedsItRecoverableStored;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1145
  ///
  /// In en, this message translates to:
  /// **'{rate} Hz'**
  String hz(Object rate);

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:657
  ///
  /// In en, this message translates to:
  /// **'{hz} Hz'**
  String hz3(Object hz);

  /// lib/features/settings/screens/equalizer_screen.dart:2629
  ///
  /// In en, this message translates to:
  /// **'Hz'**
  String get hz5;

  /// lib/widgets/alac_conversion_indicator.dart:137
  ///
  /// In en, this message translates to:
  /// **'{arg1} Hz'**
  String hz6(Object arg1);

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1557
  ///
  /// In en, this message translates to:
  /// **'432 Hz Tuning'**
  String get hzTuning;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:290
  ///
  /// In en, this message translates to:
  /// **'Icon Size'**
  String get iconSize;

  /// lib/features/albums/widgets/identify_album_sheet.dart:64
  ///
  /// In en, this message translates to:
  /// **'Identified {count, plural, =1{{count} song} other{{count} songs}}{note}.'**
  String identified(int count, Object note);

  /// lib/features/albums/screens/album_detail_screen.dart:349
  ///
  /// In en, this message translates to:
  /// **'Identify album'**
  String get identifyAlbum;

  /// lib/features/albums/widgets/identify_album_sheet.dart:215
  ///
  /// In en, this message translates to:
  /// **'Identify Album'**
  String get identifyAlbum2;

  /// lib/features/settings/screens/library_settings_screen.dart:2214
  ///
  /// In en, this message translates to:
  /// **'Identify albums with unknown artist or title tags'**
  String get identifyAlbumsWithUnknownArtistOr;

  /// lib/features/settings/screens/uac2_settings_screen.dart:899
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get idle;

  /// lib/features/settings/screens/privacy_policy_screen.dart:61
  ///
  /// In en, this message translates to:
  /// **'If you connect Last.fm, the app stores your username, API key, shared secret, session key, and any pending sign-in token in secure storage. Your Last.fm password is never stored. Play data is sent only to Last.fm; we do not receive or process it.'**
  String get ifYouConnectYourLastFm;

  /// lib/features/settings/screens/library_settings_screen.dart:1828
  ///
  /// In en, this message translates to:
  /// **'Ignore Tracks Under 500 KB'**
  String get ignoreTracksUnder500Kb;

  /// lib/features/settings/screens/library_settings_screen.dart:1841
  ///
  /// In en, this message translates to:
  /// **'Ignore Tracks Under 60 Seconds'**
  String get ignoreTracksUnder60Seconds;

  /// lib/features/player/widgets/player_layout_sheet.dart:278
  ///
  /// In en, this message translates to:
  /// **'Immersive'**
  String get immersive;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:168
  ///
  /// In en, this message translates to:
  /// **'Immersive Full View Timer'**
  String get immersiveFullViewTimer;

  /// lib/features/playlists/screens/playlists_screen.dart:506
  ///
  /// In en, this message translates to:
  /// **'Import failed: {e}'**
  String importFailed(Object e);

  /// lib/features/playlists/screens/playlists_screen.dart:134
  ///
  /// In en, this message translates to:
  /// **'Import M3U/M3U8'**
  String get importM3uM3u8;

  /// lib/features/settings/screens/library_settings_screen.dart:1854
  ///
  /// In en, this message translates to:
  /// **'Import M3U/M3U8 Playlists'**
  String get importM3uM3u8Playlists;

  /// lib/features/settings/screens/equalizer_screen.dart:744
  ///
  /// In en, this message translates to:
  /// **'Import preset file'**
  String get importPresetFile;

  /// lib/features/settings/screens/equalizer_screen.dart:561
  ///
  /// In en, this message translates to:
  /// **'Imported \"{arg1}\"'**
  String imported(Object arg1);

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:669
  ///
  /// In en, this message translates to:
  /// **'Imported art is saved inside the app and synced to every song in this album.'**
  String get importedArtIsSavedInsideThe;

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:670
  ///
  /// In en, this message translates to:
  /// **'Imported art is saved inside the app for this song only.'**
  String get importedArtIsSavedInsideThe2;

  /// lib/services/eq_preset_file_service.dart:191
  ///
  /// In en, this message translates to:
  /// **'Imported Preset'**
  String get importedPreset;

  /// lib/features/playlists/screens/playlists_screen.dart:498
  ///
  /// In en, this message translates to:
  /// **'Imported \"{arg1}\" with {arg2} songs.{unmatchedText}'**
  String importedWithSongs(Object arg1, Object arg2, Object unmatchedText);

  /// lib/features/settings/screens/equalizer_screen.dart:3762
  ///
  /// In en, this message translates to:
  /// **'Impulse response'**
  String get impulseResponse;

  /// lib/features/settings/screens/privacy_policy_screen.dart:74
  ///
  /// In en, this message translates to:
  /// **'In-App Updates'**
  String get inAppUpdates;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:1555
  ///
  /// In en, this message translates to:
  /// **'in {folder}'**
  String inLabel(Object folder);

  /// lib/features/recently_added/screens/recently_added_screen.dart:249
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} song} other{{count} songs}} in your library'**
  String inYourLibrary(int count);

  /// lib/features/player/widgets/bit_perfect_indicator.dart:670
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactive;

  /// lib/features/milestone/widgets/streak_popup.dart:96
  ///
  /// In en, this message translates to:
  /// **'Incredible — over a month of daily listening.'**
  String get incredibleOverAMonthOfDaily;

  /// lib/features/settings/screens/casting_settings_screen.dart:126
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get info2;

  /// lib/features/settings/screens/library_settings_screen.dart:1171
  ///
  /// In en, this message translates to:
  /// **'Initializing…'**
  String get initializing;

  /// lib/features/settings/screens/widget_settings_screen.dart:683
  ///
  /// In en, this message translates to:
  /// **'Ink card with the Replay signature accents'**
  String get inkCardWithTheReplaySignature;

  /// lib/features/settings/screens/equalizer_screen.dart:3406
  ///
  /// In en, this message translates to:
  /// **'Input Gain'**
  String get inputGain;

  /// lib/features/settings/screens/interface_settings_screen.dart:278
  ///
  /// In en, this message translates to:
  /// **'Insert into the current queue, fall back to results'**
  String get insertIntoTheCurrentQueueFallBackToResults;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:885
  ///
  /// In en, this message translates to:
  /// **'Inst'**
  String get inst;

  /// lib/features/player/screens/lyrics_sync_screen.dart:775
  ///
  /// In en, this message translates to:
  /// **'Instructions'**
  String get instructions;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:594
  ///
  /// In en, this message translates to:
  /// **'Instrumental'**
  String get instrumental;

  /// lib/features/settings/screens/integrations_settings_screen.dart:14
  ///
  /// In en, this message translates to:
  /// **'Integrations'**
  String get integrations;

  /// lib/widgets/equalizer/interactive_eq_graph.dart:121
  ///
  /// In en, this message translates to:
  /// **'Interactive EQ'**
  String get interactiveEq;

  /// lib/features/settings/screens/app_info_settings_screen.dart:693
  ///
  /// In en, this message translates to:
  /// **'Interactive Tutorial'**
  String get interactiveTutorial;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:693
  ///
  /// In en, this message translates to:
  /// **'Interface claimed'**
  String get interfaceClaimed;

  /// lib/features/settings/screens/interface_settings_screen.dart:36
  ///
  /// In en, this message translates to:
  /// **'Interface'**
  String get interfaceLabel;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Invalid token'**
  String get invalidToken;

  /// lib/features/settings/screens/library_settings_screen.dart:1254
  ///
  /// In en, this message translates to:
  /// **'{folder} is offline — retained songs still listed'**
  String isOfflineRetainedSongsStillListed(Object folder);

  /// lib/features/settings/screens/uac2_preferences_screen.dart:828
  ///
  /// In en, this message translates to:
  /// **'Flick\'s Bit-Perfect Engine'**
  String get isochronousUsb;

  /// lib/features/settings/screens/orbit_settings_screen.dart:62
  ///
  /// In en, this message translates to:
  /// **'Item Spacing'**
  String get itemSpacing;

  /// lib/features/folders/screens/folders_screen.dart:1185
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String items(Object count);

  /// lib/features/milestone/screens/milestones_screen.dart:502
  ///
  /// In en, this message translates to:
  /// **'Jan'**
  String get jan;

  /// lib/features/settings/screens/network_server_edit_screen.dart:65
  ///
  /// In en, this message translates to:
  /// **'Jellyfin'**
  String get jellyfin;

  /// lib/features/settings/screens/network_server_edit_screen.dart:66
  ///
  /// In en, this message translates to:
  /// **'Jellyfin · Emby'**
  String get jellyfinEmby;

  /// lib/features/milestone/screens/milestones_screen.dart:508
  ///
  /// In en, this message translates to:
  /// **'Jul'**
  String get jul;

  /// lib/features/menu/screens/menu_screen.dart:1310
  ///
  /// In en, this message translates to:
  /// **'Jump Back In'**
  String get jumpBackIn;

  /// lib/features/settings/screens/app_info_settings_screen.dart:632
  ///
  /// In en, this message translates to:
  /// **'Jump to the Flick listing and update from there'**
  String get jumpToTheFlickListingAnd;

  /// lib/features/milestone/screens/milestones_screen.dart:507
  ///
  /// In en, this message translates to:
  /// **'Jun'**
  String get jun;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:758
  ///
  /// In en, this message translates to:
  /// **'Standard (just_audio)'**
  String get justAudioExoplayer;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:629
  ///
  /// In en, this message translates to:
  /// **'Standard (just_audio)'**
  String get justAudioExoplayerDefault;

  /// lib/features/recently_added/screens/recently_added_screen.dart:491
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get justNow;

  /// lib/features/settings/screens/lyrics_settings_screen.dart:43
  ///
  /// In en, this message translates to:
  /// **'Karaoke effect'**
  String get karaokeEffect;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1623
  ///
  /// In en, this message translates to:
  /// **'Karaoke Preview'**
  String get karaokePreview;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:22
  ///
  /// In en, this message translates to:
  /// **'{arg1} KB'**
  String kb(Object arg1);

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:1251
  ///
  /// In en, this message translates to:
  /// **'Keep all'**
  String get keepAll;

  /// lib/features/player/screens/lyrics_sync_screen.dart:598
  ///
  /// In en, this message translates to:
  /// **'Keep Editing'**
  String get keepEditing;

  /// lib/features/milestone/widgets/streak_popup.dart:94
  ///
  /// In en, this message translates to:
  /// **'Keep it going. Open tomorrow to add another day.'**
  String get keepItGoingOpenTomorrowTo;

  /// lib/features/recap/widgets/replay_poster.dart:195
  ///
  /// In en, this message translates to:
  /// **'Keep listening with Flick'**
  String get keepListeningWithFlick;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:143
  ///
  /// In en, this message translates to:
  /// **'Keep mini player and nav visible'**
  String get keepMiniPlayerAndNavVisible;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:274
  ///
  /// In en, this message translates to:
  /// **'Keep playback paused when a device reconnects'**
  String get keepPlaybackPausedWhenADevice;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:35
  ///
  /// In en, this message translates to:
  /// **'Keep Playing on Quit'**
  String get keepPlayingOnQuit;

  /// lib/features/settings/screens/audio_settings_screen.dart:206
  ///
  /// In en, this message translates to:
  /// **'Keep an album’s relative loudness while reducing volume adjustments'**
  String get keepRelativeLevelsInsideEachAlbum;

  /// lib/features/menu/screens/menu_screen.dart:1313
  ///
  /// In en, this message translates to:
  /// **'Keep the session moving or head straight back to the player.'**
  String get keepTheSessionMovingOrHead;

  /// lib/features/recap/screens/listening_recap_screen.dart:465
  ///
  /// In en, this message translates to:
  /// **'Keep your Replay.'**
  String get keepYourReplay;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:1016
  ///
  /// In en, this message translates to:
  /// **'Keeping • {type} • {br}'**
  String keeping(Object type, Object br);

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:1019
  ///
  /// In en, this message translates to:
  /// **'Keeping {keptCount} of {arg1} • {removeCount} to remove'**
  String keepingOfToRemove(Object keptCount, Object arg1, Object removeCount);

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:1531
  ///
  /// In en, this message translates to:
  /// **'Keeping this version'**
  String get keepingThisVersion;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:51
  ///
  /// In en, this message translates to:
  /// **'Keeps bit-perfect audio alive in the background'**
  String get keepsBitPerfectAudioAliveIn;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:796
  ///
  /// In en, this message translates to:
  /// **'Keeps software volume and DSP active on the DAP shared path.'**
  String get keepsSoftwareVolumeAndDspActive;

  /// lib/features/settings/screens/network_server_edit_screen.dart:69
  ///
  /// In en, this message translates to:
  /// **'Kept in secure storage to re-sign in when the token expires'**
  String get keptInSecureStorageToRe;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:1277
  ///
  /// In en, this message translates to:
  /// **'{keptCount} kept • {removeCount} will be removed'**
  String keptWillBeRemoved(Object keptCount, Object removeCount);

  /// lib/widgets/uac2/uac2_player_status.dart:186
  ///
  /// In en, this message translates to:
  /// **'{arg1}kHz'**
  String khz(Object arg1);

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1143
  ///
  /// In en, this message translates to:
  /// **'{arg1} kHz'**
  String khz2(Object arg1);

  /// lib/widgets/uac2/uac2_player_status.dart:77
  ///
  /// In en, this message translates to:
  /// **'{arg1}kHz/{arg2}bit'**
  String khzBit(Object arg1, Object arg2);

  /// lib/widgets/uac2/uac2_status_indicator.dart:51
  ///
  /// In en, this message translates to:
  /// **'{arg1}kHz/{arg2}bit'**
  String khzBit2(Object arg1, Object arg2);

  /// lib/features/settings/screens/uac2_preferences_screen.dart:274
  ///
  /// In en, this message translates to:
  /// **'{arg1}kHz / {arg2}bit / {arg3}ch'**
  String khzBitCh(Object arg1, Object arg2, Object arg3);

  /// Ko-fi donation option label on the Support Flick screen.
  ///
  /// In en, this message translates to:
  /// **'Ko-fi'**
  String get koFi;

  /// lib/features/settings/screens/network_server_edit_screen.dart:434
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get label;

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:699
  ///
  /// In en, this message translates to:
  /// **'Label / Organization'**
  String get labelOrganization;

  /// Orbit settings profile for windows that are wider than they are tall.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get landscape;

  /// Confirmation shown after resetting the landscape orbit layout.
  ///
  /// In en, this message translates to:
  /// **'Landscape layout reset'**
  String get landscapeLayoutReset;

  /// Settings entry label and the title of the language picker.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Helper text under the language setting.
  ///
  /// In en, this message translates to:
  /// **'Choose the language used across the app.'**
  String get languageSectionDescription;

  /// Language option that follows the device locale.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystemDefault;

  /// Settings row that opens the language picker.
  ///
  /// In en, this message translates to:
  /// **'Choose a language'**
  String get languageChoose;

  /// Section header above the language list.
  ///
  /// In en, this message translates to:
  /// **'Available languages'**
  String get languageAvailable;

  /// Search field hint and button tooltip in the language picker.
  ///
  /// In en, this message translates to:
  /// **'Search languages'**
  String get languageSearchHint;

  /// Empty state when a language search has no matches.
  ///
  /// In en, this message translates to:
  /// **'No languages found'**
  String get languageNoMatches;

  /// Shown when saving the language choice fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your language choice. Try again.'**
  String get languageSaveFailed;

  /// Explains what the system default language preference currently resolves to.
  ///
  /// In en, this message translates to:
  /// **'Follows your device language: {language}'**
  String languageSystemDefaultDescription(String language);

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:730
  ///
  /// In en, this message translates to:
  /// **'Last.fm'**
  String get lastFm;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:347
  ///
  /// In en, this message translates to:
  /// **'Last.fm Configuration'**
  String get lastFmConfiguration;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:829
  ///
  /// In en, this message translates to:
  /// **'Last.fm Connected'**
  String get lastFmConnected;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:97
  ///
  /// In en, this message translates to:
  /// **'Last.fm connected!'**
  String get lastFmConnected2;

  /// lib/features/settings/screens/settings_screen.dart:211
  ///
  /// In en, this message translates to:
  /// **'Last.fm & ListenBrainz scrobbling'**
  String get lastFmListenbrainzScrobbling;

  /// lib/features/settings/screens/privacy_policy_screen.dart:59
  ///
  /// In en, this message translates to:
  /// **'Last.fm Scrobbling'**
  String get lastFmScrobbling;

  /// lib/features/menu/screens/menu_screen.dart:1361
  ///
  /// In en, this message translates to:
  /// **'Last pick'**
  String get lastPick;

  /// lib/features/settings/screens/privacy_policy_screen.dart:98
  ///
  /// In en, this message translates to:
  /// **'Last Updated'**
  String get lastUpdated;

  /// lib/data/repositories/recently_played_repository.dart:291
  ///
  /// In en, this message translates to:
  /// **'Last Week'**
  String get lastWeek;

  /// lib/models/song.dart:344
  ///
  /// In en, this message translates to:
  /// **'Late Night Sessions'**
  String get lateNightSessions;

  /// lib/features/menu/screens/menu_screen.dart:1775
  ///
  /// In en, this message translates to:
  /// **'Latest arrivals from your library'**
  String get latestArrivalsFromYourLibrary;

  /// lib/features/settings/screens/app_info_settings_screen.dart:250
  ///
  /// In en, this message translates to:
  /// **'Latest Update'**
  String get latestUpdate;

  /// lib/features/recap/screens/replay_studio_screen.dart:580
  ///
  /// In en, this message translates to:
  /// **'Layered'**
  String get layered;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:98
  ///
  /// In en, this message translates to:
  /// **'Layout Mode'**
  String get layoutMode;

  /// lib/features/settings/screens/settings_screen.dart:126
  ///
  /// In en, this message translates to:
  /// **'Layout mode, sizing, and quick actions'**
  String get layoutModeSizingAndQuickActions;

  /// Sample track title in the player layout preview.
  ///
  /// In en, this message translates to:
  /// **'Midnight City'**
  String get layoutPreviewSongTitle;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:497
  ///
  /// In en, this message translates to:
  /// **'LDAC 330 kbps'**
  String get ldac330Kbps;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:498
  ///
  /// In en, this message translates to:
  /// **'LDAC 660 kbps'**
  String get ldac660Kbps;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:499
  ///
  /// In en, this message translates to:
  /// **'LDAC 990 kbps'**
  String get ldac990Kbps;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:496
  ///
  /// In en, this message translates to:
  /// **'LDAC Adaptive'**
  String get ldacAdaptive;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:380
  ///
  /// In en, this message translates to:
  /// **'LDAC bits per sample'**
  String get ldacBitsPerSample;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1724
  ///
  /// In en, this message translates to:
  /// **'LE-LSB — little-endian subslot, LSB first'**
  String get leLsbLittleEndianSubslotLsb;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1720
  ///
  /// In en, this message translates to:
  /// **'LE-MSB — little-endian subslot, MSB first'**
  String get leMsbLittleEndianSubslotMsb;

  /// lib/features/settings/screens/network_server_edit_screen.dart:460
  ///
  /// In en, this message translates to:
  /// **'Leave empty to keep the current credentials'**
  String get leaveEmptyToKeepTheCurrent;

  /// lib/features/settings/screens/lyrics_settings_screen.dart:56
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get left;

  /// lib/features/player/widgets/player_layout_sheet.dart:349
  ///
  /// In en, this message translates to:
  /// **'Left (bottom)'**
  String get leftBottom;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:410
  ///
  /// In en, this message translates to:
  /// **'Left (Bottom) Button'**
  String get leftBottomButton;

  /// lib/features/player/widgets/player_layout_sheet.dart:337
  ///
  /// In en, this message translates to:
  /// **'Left (top)'**
  String get leftTop;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:385
  ///
  /// In en, this message translates to:
  /// **'Left (Top) Button'**
  String get leftTopButton;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1838
  ///
  /// In en, this message translates to:
  /// **'Length:'**
  String get length;

  /// lib/features/settings/screens/audio_settings_screen.dart:331
  ///
  /// In en, this message translates to:
  /// **'Length of the overlap'**
  String get lengthOfTheOverlap;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1799
  ///
  /// In en, this message translates to:
  /// **'Length {arg1}s'**
  String lengthS(Object arg1);

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:485
  ///
  /// In en, this message translates to:
  /// **'Let Android choose the best codec'**
  String get letAndroidChooseTheBestCodec;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:312
  ///
  /// In en, this message translates to:
  /// **'Let Android choose the output device'**
  String get letAndroidChooseTheOutputDevice;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:344
  ///
  /// In en, this message translates to:
  /// **'Let Android negotiate the codec automatically'**
  String get letAndroidNegotiateTheCodecAutomatically;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:662
  ///
  /// In en, this message translates to:
  /// **'Let Oboe pick the best API. AAudio first, then OpenSL ES fallback.'**
  String get letOboePickTheBestApi;

  /// lib/features/settings/screens/interface_settings_screen.dart:212
  ///
  /// In en, this message translates to:
  /// **'Let the system decide — best battery life'**
  String get letTheSystemDecideBestBattery;

  /// lib/features/settings/screens/library_settings_screen.dart:2057
  ///
  /// In en, this message translates to:
  /// **'Lets Flick scan your entire library directly, including DSD/DSF/WavPack files some devices hide from the system media index'**
  String get letsFlickScanYourEntireLibrary;

  /// lib/features/settings/screens/audio_settings_screen.dart:511
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get level;

  /// lib/features/settings/screens/library_settings_screen.dart:443
  ///
  /// In en, this message translates to:
  /// **'Library emptied'**
  String get libraryEmptied;

  /// lib/features/settings/screens/interface_settings_screen.dart:149
  ///
  /// In en, this message translates to:
  /// **'Library Glance Card'**
  String get libraryGlanceCard;

  /// lib/features/menu/screens/menu_screen.dart:1051
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get libraryLabel;

  /// lib/features/settings/screens/app_info_settings_screen.dart:659
  ///
  /// In en, this message translates to:
  /// **'Licenses'**
  String get licenses;

  /// lib/features/settings/screens/widget_settings_screen.dart:166
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// lib/features/favorites/screens/favorites_screen.dart:308
  ///
  /// In en, this message translates to:
  /// **'{arg1} liked songs'**
  String likedSongs(Object arg1);

  /// lib/features/menu/screens/menu_screen.dart:1410
  ///
  /// In en, this message translates to:
  /// **'Liked songs live here'**
  String get likedSongsLiveHere;

  /// lib/features/menu/screens/menu_screen.dart:1766
  ///
  /// In en, this message translates to:
  /// **'Likes and replays blended together'**
  String get likesAndReplaysBlendedTogether;

  /// lib/features/settings/screens/equalizer_screen.dart:3016
  ///
  /// In en, this message translates to:
  /// **'Limit'**
  String get limit;

  /// lib/features/settings/screens/audio_settings_screen.dart:230
  ///
  /// In en, this message translates to:
  /// **'Limit positive gain so the level never exceeds full scale'**
  String get limitPositiveGainSoTheLevel;

  /// lib/features/settings/screens/equalizer_screen.dart:3391
  ///
  /// In en, this message translates to:
  /// **'Limiter'**
  String get limiter;

  /// lib/features/settings/screens/equalizer_screen.dart:3269
  ///
  /// In en, this message translates to:
  /// **'Limiter off'**
  String get limiterOff;

  /// lib/features/settings/screens/equalizer_screen.dart:3269
  ///
  /// In en, this message translates to:
  /// **'Limiter on'**
  String get limiterOn;

  /// lib/models/progress_bar_style.dart:18
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get line;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1290
  ///
  /// In en, this message translates to:
  /// **'Line {arg1} of {arg2}'**
  String lineOf(Object arg1, Object arg2);

  /// lib/features/player/screens/lyrics_sync_screen.dart:1366
  ///
  /// In en, this message translates to:
  /// **'Line {arg1} of {arg2}  ·  {captured}/{segmentCount} words'**
  String lineOfWords(
    Object arg1,
    Object arg2,
    Object captured,
    Object segmentCount,
  );

  /// lib/features/settings/screens/ui_customization_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Line Thickness'**
  String get lineThickness;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Adjust how thick the progress line appears.'**
  String get lineThicknessDescription;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:919
  ///
  /// In en, this message translates to:
  /// **'Linear'**
  String get linear;

  /// lib/features/player/screens/lyrics_sync_screen.dart:865
  ///
  /// In en, this message translates to:
  /// **'Lines'**
  String get lines;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:952
  ///
  /// In en, this message translates to:
  /// **'{arg1} lines'**
  String lines2(Object arg1);

  /// lib/features/settings/screens/logs_screen.dart:170
  ///
  /// In en, this message translates to:
  /// **'Link ready'**
  String get linkReady;

  /// lib/features/player/widgets/inline_lyrics_panel.dart:140
  ///
  /// In en, this message translates to:
  /// **'Linked \"{arg1}\" to this song.'**
  String linkedToThisSong(Object arg1);

  /// lib/models/song_view_mode.dart:19
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get list;

  /// lib/features/settings/screens/casting_settings_screen.dart:258
  ///
  /// In en, this message translates to:
  /// **'List available local audio output devices'**
  String get listAvailableLocalAudioOutputDevices;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:426
  ///
  /// In en, this message translates to:
  /// **'ListenBrainz'**
  String get listenbrainz;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:259
  ///
  /// In en, this message translates to:
  /// **'ListenBrainz Connected'**
  String get listenbrainzConnected;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:599
  ///
  /// In en, this message translates to:
  /// **'ListenBrainz connected!'**
  String get listenbrainzConnected2;

  /// lib/features/milestone/screens/milestones_screen.dart:377
  ///
  /// In en, this message translates to:
  /// **'Listening Hours'**
  String get listeningHours;

  /// lib/features/player/widgets/share/share_bottom_sheet.dart:134
  ///
  /// In en, this message translates to:
  /// **'Listening to {arg1} by {arg2} on Flick'**
  String listeningToByOnFlick(Object arg1, Object arg2);

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1847
  ///
  /// In en, this message translates to:
  /// **'Little-endian subslot, LSB-first bits'**
  String get littleEndianSubslotLsbFirstBits;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1837
  ///
  /// In en, this message translates to:
  /// **'Little-endian subslot, MSB-first bits'**
  String get littleEndianSubslotMsbFirstBits;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:669
  ///
  /// In en, this message translates to:
  /// **'Live Preview'**
  String get livePreview;

  /// lib/features/recap/screens/replay_studio_screen.dart:669
  ///
  /// In en, this message translates to:
  /// **'Living ornament'**
  String get livingOrnament;

  /// lib/features/settings/screens/equalizer_screen.dart:745
  ///
  /// In en, this message translates to:
  /// **'Load a JSON or TXT preset'**
  String get loadAJsonOrTxtPreset;

  /// lib/features/settings/screens/equalizer_screen.dart:3749
  ///
  /// In en, this message translates to:
  /// **'Load an impulse response for room reverb, crossfeed, cabinet, or correction.'**
  String get loadAnImpulseResponseForRoom;

  /// lib/features/settings/screens/equalizer_screen.dart:3787
  ///
  /// In en, this message translates to:
  /// **'Load IR'**
  String get loadIr;

  /// lib/features/settings/screens/equalizer_screen.dart:3717
  ///
  /// In en, this message translates to:
  /// **'Loaded IR: {displayName}'**
  String loadedIr(Object displayName);

  /// lib/features/settings/screens/library_settings_screen.dart:629
  ///
  /// In en, this message translates to:
  /// **'Loading artwork'**
  String get loadingArtwork;

  /// lib/features/settings/screens/library_settings_screen.dart:961
  ///
  /// In en, this message translates to:
  /// **'Loading artwork…'**
  String get loadingArtwork2;

  /// lib/features/menu/screens/menu_screen.dart:2260
  ///
  /// In en, this message translates to:
  /// **'Loading favorites, recent sessions, generated mixes, and playlists.'**
  String get loadingFavoritesRecentSessionsGenerated;

  /// lib/features/settings/screens/app_info_settings_screen.dart:276
  ///
  /// In en, this message translates to:
  /// **'Loading patch notes...'**
  String get loadingPatchNotes;

  /// lib/features/recap/screens/listening_recap_screen.dart:235
  ///
  /// In en, this message translates to:
  /// **'Loading Replay'**
  String get loadingReplay;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:737
  ///
  /// In en, this message translates to:
  /// **'Loading session...'**
  String get loadingSession;

  /// lib/features/settings/screens/privacy_policy_screen.dart:39
  ///
  /// In en, this message translates to:
  /// **'Local Data'**
  String get localData;

  /// lib/features/milestone/screens/milestones_screen.dart:588
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get locked;

  /// lib/features/settings/screens/equalizer_screen.dart:2170
  ///
  /// In en, this message translates to:
  /// **'Log-frequency control'**
  String get logFrequencyControl;

  /// lib/features/settings/screens/logs_screen.dart:277
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get logs;

  /// lib/features/settings/screens/logs_screen.dart:91
  ///
  /// In en, this message translates to:
  /// **'Logs copied'**
  String get logsCopied;

  /// lib/features/settings/screens/interface_settings_screen.dart:306
  ///
  /// In en, this message translates to:
  /// **'Long Press'**
  String get longPress;

  /// lib/features/settings/widgets/mini_player_customization.dart:244
  ///
  /// In en, this message translates to:
  /// **'Long Song Titles'**
  String get longSongTitles;

  /// lib/features/recap/screens/replay_studio_screen.dart:520
  ///
  /// In en, this message translates to:
  /// **'Look'**
  String get look;

  /// lib/features/settings/screens/app_info_settings_screen.dart:136
  ///
  /// In en, this message translates to:
  /// **'Looking for the latest Flick release right now'**
  String get lookingForTheLatestFlickRelease;

  /// lib/features/settings/screens/app_info_settings_screen.dart:135
  ///
  /// In en, this message translates to:
  /// **'Looking for the latest Play Store update right now'**
  String get lookingForTheLatestPlayStore;

  /// lib/widgets/common/detail_header.dart:157
  ///
  /// In en, this message translates to:
  /// **' Lossless'**
  String get lossless;

  /// lib/widgets/alac_conversion_indicator.dart:158
  ///
  /// In en, this message translates to:
  /// **'Lossless data preserved during conversion'**
  String get losslessQualityPreservedDuringConversion;

  /// lib/features/settings/screens/orbit_settings_screen.dart:142
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get low;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:157
  ///
  /// In en, this message translates to:
  /// **'Low and high frequencies, scooped mids'**
  String get lowAndHighFrequenciesScoopedMids;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:133
  ///
  /// In en, this message translates to:
  /// **'Low frequencies only'**
  String get lowFrequenciesOnly;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:488
  ///
  /// In en, this message translates to:
  /// **'Low latency, efficient bitrate'**
  String get lowLatencyGoodQuality;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:432
  ///
  /// In en, this message translates to:
  /// **'Low-latency Mode'**
  String get lowLatencyMode;

  /// lib/providers/equalizer_provider.dart:33
  ///
  /// In en, this message translates to:
  /// **'Low Pass'**
  String get lowPass;

  /// lib/providers/equalizer_provider.dart:29
  ///
  /// In en, this message translates to:
  /// **'Low Shelf'**
  String get lowShelf;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:381
  ///
  /// In en, this message translates to:
  /// **'LRCLib'**
  String get lrclib;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'LyricsPlus'**
  String get lyricsPlus;

  /// Inline progress row shown while additional lyric providers are still loading.
  ///
  /// In en, this message translates to:
  /// **'Searching other sources…'**
  String get searchingOtherLyricsSources;

  /// lib/features/player/widgets/share/share_template.dart:5
  ///
  /// In en, this message translates to:
  /// **'Lyric'**
  String get lyric;

  /// lib/features/player/widgets/song_actions_sheet.dart:295
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get lyrics;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:1012
  ///
  /// In en, this message translates to:
  /// **'Lyrics Preview'**
  String get lyricsPreview;

  /// lib/features/player/widgets/inline_lyrics_panel.dart:164
  ///
  /// In en, this message translates to:
  /// **'Lyrics saved from {source}.'**
  String lyricsSavedFromSource(String source);

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Could not reach {source}. Try again or choose another source.'**
  String lyricsSourceUnavailable(String source);

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Rate limited by {source}. Try again later or choose another source.'**
  String lyricsSourceRateLimited(String source);

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Better Lyrics'**
  String get betterLyrics;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'KuGou'**
  String get kugou;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'QQ Music'**
  String get qqMusic;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'This track is not cached by Better Lyrics and needs an API key. Try another source.'**
  String get betterLyricsKeyRequired;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Lyrics saved.'**
  String get lyricsExported;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Lyrics embedded in the audio file.'**
  String get lyricsEmbedded;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Lyrics embedded, but they could not be verified.'**
  String get lyricsEmbeddedButCouldNotVerify;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Could not embed lyrics in this file.'**
  String get couldNotEmbedLyrics;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'This song cannot store embedded lyrics. Save a .lrc file instead.'**
  String get thisSongCannotStoreEmbeddedLyrics;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Embed Lyrics'**
  String get embedLyrics;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'This file format cannot preserve lyric timestamps. Embed plain lyrics without timings instead?'**
  String get embedTimingsWarning;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Embed without timings'**
  String get embedWithoutTimings;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Save Lyrics File'**
  String get saveLyricsFile;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Try another source'**
  String get tryAnotherSource;

  /// lib/features/settings/screens/lyrics_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Romanize Lyrics'**
  String get romanizeLyrics;

  /// lib/features/settings/screens/lyrics_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Show readings under Korean, Japanese, and Chinese lyrics.'**
  String get showRomanizationUnderKoreanAnd;

  /// lib/features/settings/screens/settings_screen.dart:172
  ///
  /// In en, this message translates to:
  /// **'Lyrics saving behavior'**
  String get lyricsSavingBehavior;

  /// lib/features/player/screens/lyrics_sync_screen.dart:647
  ///
  /// In en, this message translates to:
  /// **'Lyrics Sync Help'**
  String get lyricsSyncHelp;

  /// lib/features/player/screens/lyrics_sync_screen.dart:747
  ///
  /// In en, this message translates to:
  /// **'Lyrics Sync Studio'**
  String get lyricsSyncStudio;

  /// lib/features/player/screens/lyrics_sync_screen.dart:615
  ///
  /// In en, this message translates to:
  /// **'Lyrics Text'**
  String get lyricsText;

  /// lib/features/player/widgets/sleep_timer_bottom_sheet.dart:133
  ///
  /// In en, this message translates to:
  /// **'{arg1}m'**
  String m(Object arg1);

  /// lib/features/player/widgets/sleep_timer_bottom_sheet.dart:162
  ///
  /// In en, this message translates to:
  /// **'{arg1}m'**
  String m2(Object arg1);

  /// lib/features/recently_added/screens/recently_added_screen.dart:492
  ///
  /// In en, this message translates to:
  /// **'{arg1}m ago'**
  String mAgo(Object arg1);

  /// lib/features/menu/screens/menu_screen.dart:844
  ///
  /// In en, this message translates to:
  /// **'Made For You'**
  String get madeForYou;

  /// lib/features/settings/screens/equalizer_screen.dart:3372
  ///
  /// In en, this message translates to:
  /// **'Makeup'**
  String get makeup;

  /// lib/features/manual/screens/manual_screen.dart:133
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get manual;

  /// lib/features/playlists/widgets/playlist_sort_bottom_sheet.dart:21
  ///
  /// In en, this message translates to:
  /// **'Manual Order'**
  String get manualOrder;

  /// lib/features/queue/screens/queue_screen.dart:221
  ///
  /// In en, this message translates to:
  /// **'Manual queue'**
  String get manualQueue;

  /// lib/features/settings/screens/uac2_settings_screen.dart:468
  ///
  /// In en, this message translates to:
  /// **'Manufacturer'**
  String get manufacturer;

  /// lib/features/milestone/screens/milestones_screen.dart:504
  ///
  /// In en, this message translates to:
  /// **'Mar'**
  String get mar;

  /// lib/features/settings/screens/equalizer_screen.dart:3273
  ///
  /// In en, this message translates to:
  /// **'Master bypassed'**
  String get masterBypassed;

  /// lib/features/settings/screens/lyrics_settings_screen.dart:25
  ///
  /// In en, this message translates to:
  /// **'Match Audio Filename'**
  String get matchAudioFilename;

  /// lib/features/albums/widgets/identify_album_sheet.dart:225
  ///
  /// In en, this message translates to:
  /// **'Match {count, plural, =1{{count} file} other{{count} files}} by artist, album and track length'**
  String matchByArtistAlbumAndTrack(int count);

  /// lib/features/settings/screens/equalizer_screen.dart:759
  ///
  /// In en, this message translates to:
  /// **'Match EQ to your headphone model'**
  String get matchEqToYourHeadphoneModel;

  /// lib/features/settings/widgets/mini_player_customization.dart:82
  ///
  /// In en, this message translates to:
  /// **'Match navigation'**
  String get matchNavigation;

  /// lib/features/albums/widgets/identify_album_sheet.dart:354
  ///
  /// In en, this message translates to:
  /// **'Matches'**
  String get matches;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1012
  ///
  /// In en, this message translates to:
  /// **'Max {arg1} B'**
  String maxB(Object arg1);

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:506
  ///
  /// In en, this message translates to:
  /// **'Highest LDAC bitrate (990 kbps)'**
  String get maximumAudioQuality;

  /// lib/features/settings/screens/interface_settings_screen.dart:236
  ///
  /// In en, this message translates to:
  /// **'Maximum smoothness — uses more battery'**
  String get maximumSmoothnessUsesMoreBattery;

  /// lib/features/milestone/screens/milestones_screen.dart:506
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get may;

  /// lib/features/settings/screens/privacy_policy_screen.dart:108
  ///
  /// In en, this message translates to:
  /// **'December 4, 2026'**
  String get may42026;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:52
  ///
  /// In en, this message translates to:
  /// **'May stop in the background on some devices'**
  String get mayStopInTheBackgroundOn;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:24
  ///
  /// In en, this message translates to:
  /// **'{arg1} MB'**
  String mb(Object arg1);

  /// lib/features/settings/screens/settings_screen.dart:76
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get media;

  /// lib/features/settings/screens/orbit_settings_screen.dart:150
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get medium;

  /// lib/models/nav_bar_config.dart:5
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// lib/features/settings/screens/integrations_settings_screen.dart:23
  ///
  /// In en, this message translates to:
  /// **'Metadata'**
  String get metadata;

  /// No description provided for @multiArtistSupport.
  ///
  /// In en, this message translates to:
  /// **'Multi-Artist Support'**
  String get multiArtistSupport;

  /// No description provided for @artistGrouping.
  ///
  /// In en, this message translates to:
  /// **'Artist Grouping'**
  String get artistGrouping;

  /// No description provided for @recognizeMultipleArtists.
  ///
  /// In en, this message translates to:
  /// **'Recognize Multiple Artists'**
  String get recognizeMultipleArtists;

  /// No description provided for @recognizeMultipleArtistsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Group collaborations under each credited artist. Your files and tags stay unchanged.'**
  String get recognizeMultipleArtistsSubtitle;

  /// No description provided for @artistSeparators.
  ///
  /// In en, this message translates to:
  /// **'Artist Separators'**
  String get artistSeparators;

  /// No description provided for @artistSeparatorsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose which separators split one credit into several artists.'**
  String get artistSeparatorsSubtitle;

  /// No description provided for @separatorSemicolon.
  ///
  /// In en, this message translates to:
  /// **'Semicolon (;)'**
  String get separatorSemicolon;

  /// No description provided for @separatorComma.
  ///
  /// In en, this message translates to:
  /// **'Comma (,)'**
  String get separatorComma;

  /// No description provided for @separatorFeaturing.
  ///
  /// In en, this message translates to:
  /// **'Featuring (feat. / ft.)'**
  String get separatorFeaturing;

  /// No description provided for @separatorAmpersand.
  ///
  /// In en, this message translates to:
  /// **'Ampersand (&)'**
  String get separatorAmpersand;

  /// No description provided for @separatorSlash.
  ///
  /// In en, this message translates to:
  /// **'Slash (/)'**
  String get separatorSlash;

  /// No description provided for @separatorPlus.
  ///
  /// In en, this message translates to:
  /// **'Plus (+)'**
  String get separatorPlus;

  /// No description provided for @customSeparators.
  ///
  /// In en, this message translates to:
  /// **'Custom Separators'**
  String get customSeparators;

  /// No description provided for @customSeparatorsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Additional separators, one per entry.'**
  String get customSeparatorsSubtitle;

  /// No description provided for @addCustomSeparator.
  ///
  /// In en, this message translates to:
  /// **'Add Custom Separator'**
  String get addCustomSeparator;

  /// No description provided for @customSeparatorHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a separator'**
  String get customSeparatorHint;

  /// No description provided for @noCustomSeparators.
  ///
  /// In en, this message translates to:
  /// **'No custom separators'**
  String get noCustomSeparators;

  /// No description provided for @artistNameExceptions.
  ///
  /// In en, this message translates to:
  /// **'Artist Name Exceptions'**
  String get artistNameExceptions;

  /// No description provided for @artistNameExceptionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Names containing a separator that must stay whole.'**
  String get artistNameExceptionsSubtitle;

  /// No description provided for @addArtistNameException.
  ///
  /// In en, this message translates to:
  /// **'Add Artist Name'**
  String get addArtistNameException;

  /// No description provided for @artistNameExceptionHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Tyler, The Creator'**
  String get artistNameExceptionHint;

  /// No description provided for @noArtistNameExceptions.
  ///
  /// In en, this message translates to:
  /// **'No exceptions'**
  String get noArtistNameExceptions;

  /// No description provided for @multiArtistLibraryOnly.
  ///
  /// In en, this message translates to:
  /// **'These settings only change how Flick groups your library. Audio files are not modified.'**
  String get multiArtistLibraryOnly;

  /// No description provided for @resetMultiArtistSettings.
  ///
  /// In en, this message translates to:
  /// **'Reset to Defaults'**
  String get resetMultiArtistSettings;

  /// No description provided for @resetMultiArtistSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Restore semicolon grouping and clear custom separators and exceptions.'**
  String get resetMultiArtistSettingsSubtitle;

  /// No description provided for @resetMultiArtistSettingsMessage.
  ///
  /// In en, this message translates to:
  /// **'This only resets artist grouping preferences. Your library and audio files are not changed.'**
  String get resetMultiArtistSettingsMessage;

  /// lib/models/song.dart:335
  ///
  /// In en, this message translates to:
  /// **'Metropolitan'**
  String get metropolitan;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1141
  ///
  /// In en, this message translates to:
  /// **'{arg1} MHz'**
  String mhz(Object arg1);

  /// lib/features/settings/screens/equalizer_screen.dart:1680
  ///
  /// In en, this message translates to:
  /// **'Mid'**
  String get mid;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:141
  ///
  /// In en, this message translates to:
  /// **'Mid frequencies only'**
  String get midFrequenciesOnly;

  /// lib/features/settings/screens/widget_settings_screen.dart:866
  ///
  /// In en, this message translates to:
  /// **'Midnight City Dreams'**
  String get midnightCityDreams;

  /// lib/models/song.dart:318
  ///
  /// In en, this message translates to:
  /// **'Midnight Dreams'**
  String get midnightDreams;

  /// lib/app/app.dart:402
  ///
  /// In en, this message translates to:
  /// **'Milestone'**
  String get milestone;

  /// lib/features/milestone/screens/milestones_screen.dart:122
  ///
  /// In en, this message translates to:
  /// **'Milestones'**
  String get milestones;

  /// lib/features/player/widgets/sleep_timer_bottom_sheet.dart:174
  ///
  /// In en, this message translates to:
  /// **'{arg1} min'**
  String min(Object arg1);

  /// lib/providers/tutorial_provider.dart:38
  ///
  /// In en, this message translates to:
  /// **'Mini Player'**
  String get miniPlayer;

  /// lib/features/settings/widgets/mini_player_customization.dart:193
  ///
  /// In en, this message translates to:
  /// **'Mini Player Appearance'**
  String get miniPlayerAppearance;

  /// lib/features/settings/widgets/mini_player_customization.dart:292
  ///
  /// In en, this message translates to:
  /// **'Mini player defaults restored'**
  String get miniPlayerDefaultsRestored;

  /// lib/features/settings/widgets/mini_player_customization.dart:125
  ///
  /// In en, this message translates to:
  /// **'Mini Player Height'**
  String get miniPlayerHeight;

  /// lib/features/settings/widgets/mini_player_customization.dart:64
  ///
  /// In en, this message translates to:
  /// **'Mini Player Layout'**
  String get miniPlayerLayout;

  /// lib/features/player/widgets/share/share_template.dart:13
  ///
  /// In en, this message translates to:
  /// **'Minimal'**
  String get minimal;

  /// lib/features/settings/screens/library_settings_screen.dart:1058
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get minimize;

  /// lib/features/settings/screens/network_server_edit_screen.dart:82
  ///
  /// In en, this message translates to:
  /// **'MinimServer · Serviio · Kodi'**
  String get minimserverServiioKodi;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:103
  ///
  /// In en, this message translates to:
  /// **'Mirrored'**
  String get mirrored;

  /// lib/features/settings/screens/app_info_settings_screen.dart:516
  ///
  /// In en, this message translates to:
  /// **'\nMIT License\n\nCopyright (c) 2026 Flick Player Contributors\n\nPermission is hereby granted, free of charge, to any person obtaining a copy\nof this software and associated documentation files (the \"Software\"), to deal\nin the Software without restriction, including without limitation the rights\nto use, copy, modify, merge, publish, distribute, sublicense, and/or sell\ncopies of the Software, and to permit persons to whom the Software is\nfurnished to do so, subject to the following conditions:\n\nThe above copyright notice and this permission notice shall be included in all\ncopies or substantial portions of the Software.\n\nTHE SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR\nIMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,\nFITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE\nAUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER\nLIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,\nOUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE\nSOFTWARE.\n'**
  String get mitLicenseCopyrightC2026Flick;

  /// lib/features/settings/screens/equalizer_screen.dart:3641
  ///
  /// In en, this message translates to:
  /// **'Mix'**
  String get mix;

  /// lib/features/settings/screens/equalizer_screen.dart:3523
  ///
  /// In en, this message translates to:
  /// **'Mix {arg1}'**
  String mix2(Object arg1);

  /// lib/features/player/widgets/bit_perfect_indicator.dart:659
  ///
  /// In en, this message translates to:
  /// **'Mixer'**
  String get mixer;

  /// lib/features/settings/screens/uac2_settings_screen.dart:688
  ///
  /// In en, this message translates to:
  /// **'Mixer Management'**
  String get mixerManagement;

  /// lib/features/menu/screens/menu_screen.dart:3203
  ///
  /// In en, this message translates to:
  /// **'{arg1}mo ago'**
  String moAgo(Object arg1);

  /// lib/features/settings/screens/library_settings_screen.dart:1014
  ///
  /// In en, this message translates to:
  /// **'Mod'**
  String get mod;

  /// lib/models/album_color_mode.dart:24
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get moderate;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:621
  ///
  /// In en, this message translates to:
  /// **'Mono'**
  String get mono;

  /// lib/data/repositories/recently_played_repository.dart:16
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// lib/features/settings/screens/logs_screen.dart:322
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// lib/features/menu/screens/menu_screen.dart:1842
  ///
  /// In en, this message translates to:
  /// **'{arg1} + {arg2} more'**
  String more2(Object arg1, Object arg2);

  /// lib/features/songs/screens/songs_screen.dart:1556
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get moreActions;

  /// lib/features/artists/screens/artists_screen.dart:762
  ///
  /// In en, this message translates to:
  /// **'More artists'**
  String get moreArtists;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:154
  ///
  /// In en, this message translates to:
  /// **'More Artists'**
  String get moreArtists2;

  /// lib/features/recap/screens/replay_studio_screen.dart:762
  ///
  /// In en, this message translates to:
  /// **'More export options'**
  String get moreExportOptions;

  /// lib/features/albums/screens/album_detail_screen.dart:549
  ///
  /// In en, this message translates to:
  /// **'More from {arg1}'**
  String moreFrom(Object arg1);

  /// lib/features/artists/screens/artists_screen.dart:752
  ///
  /// In en, this message translates to:
  /// **'More from artist'**
  String get moreFromArtist;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:142
  ///
  /// In en, this message translates to:
  /// **'More from Artist'**
  String get moreFromArtist2;

  /// lib/features/milestone/screens/milestones_screen.dart:794
  ///
  /// In en, this message translates to:
  /// **'{arg1} more to {arg2}'**
  String moreTo(Object arg1, Object arg2);

  /// lib/features/milestone/screens/milestones_screen.dart:618
  ///
  /// In en, this message translates to:
  /// **'{remaining} more {unit} to unlock.'**
  String moreToUnlock(Object remaining, Object unit);

  /// lib/features/settings/screens/privacy_policy_screen.dart:69
  ///
  /// In en, this message translates to:
  /// **'Moss Ecosystem'**
  String get mossEcosystem;

  /// lib/features/settings/screens/network_server_edit_screen.dart:85
  ///
  /// In en, this message translates to:
  /// **'Most DLNA servers need no password'**
  String get mostDlnaServersNeedNoPassword;

  /// lib/features/artists/screens/artist_detail_screen.dart:701
  ///
  /// In en, this message translates to:
  /// **'Most Played'**
  String get mostPlayed;

  /// lib/features/recap/widgets/replay_sections.dart:91
  ///
  /// In en, this message translates to:
  /// **'Most replayed · {arg1}'**
  String mostReplayed(Object arg1);

  /// lib/features/settings/screens/playback_display_settings_screen.dart:64
  ///
  /// In en, this message translates to:
  /// **'Motion Art in Bit-Perfect'**
  String get motionArtInBitPerfect;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:67
  ///
  /// In en, this message translates to:
  /// **'Motion art is replaced while bit-perfect output is active'**
  String get motionArtIsReplacedWhileBit;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:66
  ///
  /// In en, this message translates to:
  /// **'Motion art plays during bit-perfect audio (may interrupt playback on some DAPs)'**
  String get motionArtPlaysDuringBitPerfect;

  /// lib/features/player/widgets/song_actions_sheet.dart:255
  ///
  /// In en, this message translates to:
  /// **'Motion art refreshed'**
  String get motionArtRefreshed;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1987
  ///
  /// In en, this message translates to:
  /// **'Move every stamped lyric forward or backward together.'**
  String get moveEveryStampedLyricForwardOr;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:164
  ///
  /// In en, this message translates to:
  /// **'Movement'**
  String get movement;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1025
  ///
  /// In en, this message translates to:
  /// **'{arg1} ms'**
  String ms(Object arg1);

  /// lib/features/settings/screens/equalizer_screen.dart:3346
  ///
  /// In en, this message translates to:
  /// **'{arg1} ms'**
  String ms2(Object arg1);

  /// lib/features/settings/screens/equalizer_screen.dart:3360
  ///
  /// In en, this message translates to:
  /// **'{arg1} ms'**
  String ms3(Object arg1);

  /// lib/features/settings/screens/equalizer_screen.dart:3434
  ///
  /// In en, this message translates to:
  /// **'{arg1} ms'**
  String ms4(Object arg1);

  /// lib/features/settings/screens/equalizer_screen.dart:3616
  ///
  /// In en, this message translates to:
  /// **'{arg1} ms'**
  String ms5(Object arg1);

  /// lib/features/settings/screens/equalizer_screen.dart:2174
  ///
  /// In en, this message translates to:
  /// **'Multi-filter bands'**
  String get multiFilterBands;

  /// lib/features/folders/screens/folders_screen.dart:327
  ///
  /// In en, this message translates to:
  /// **'{arg1} music folders'**
  String musicFolders(Object arg1);

  /// lib/widgets/uac2/iso_volume_popup.dart:260
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get mute;

  /// lib/features/settings/screens/network_server_edit_screen.dart:435
  ///
  /// In en, this message translates to:
  /// **'My {arg1}'**
  String my(Object arg1);

  /// lib/widgets/uac2/iso_volume_popup.dart:292
  ///
  /// In en, this message translates to:
  /// **'{arg1}%\n{arg2} dB'**
  String nDb(Object arg1, Object arg2);

  /// lib/features/folders/screens/folders_screen.dart:2421
  ///
  /// In en, this message translates to:
  /// **'Name (A-Z)'**
  String get nameAZ;

  /// lib/features/settings/screens/equalizer_screen.dart:3493
  ///
  /// In en, this message translates to:
  /// **'{amount}% narrow'**
  String narrow(Object amount);

  /// lib/features/player/widgets/bit_perfect_indicator.dart:712
  ///
  /// In en, this message translates to:
  /// **'Native DSD'**
  String get nativeDsd;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1690
  ///
  /// In en, this message translates to:
  /// **'Prefer Native DSD'**
  String get nativeDsdExperimental;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1643
  ///
  /// In en, this message translates to:
  /// **'Prefer Native DSD — Sends raw DSD to a compatible DAC; falls back to DoP or PCM if unavailable'**
  String get nativeDsdExperimentalMayBeBuggy;

  /// lib/features/settings/screens/equalizer_screen.dart:661
  ///
  /// In en, this message translates to:
  /// **'Native Flick preset format'**
  String get nativeFlickPresetFormat;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:178
  ///
  /// In en, this message translates to:
  /// **'Natural equalizer feel — responsive yet smooth'**
  String get naturalEqualizerFeelResponsiveYetSmooth;

  /// lib/models/song.dart:317
  ///
  /// In en, this message translates to:
  /// **'Nature Ambient'**
  String get natureAmbient;

  /// lib/features/settings/screens/network_server_edit_screen.dart:58
  ///
  /// In en, this message translates to:
  /// **'Navidrome · Airsonic · Gonic'**
  String get navidromeAirsonicGonic;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:216
  ///
  /// In en, this message translates to:
  /// **'Navigation Appearance'**
  String get navigationAppearance;

  /// lib/providers/tutorial_provider.dart:11
  ///
  /// In en, this message translates to:
  /// **'Navigation Bar'**
  String get navigationBar;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:298
  ///
  /// In en, this message translates to:
  /// **'Navigation defaults restored'**
  String get navigationDefaultsRestored;

  /// lib/features/settings/screens/missing_metadata_screen.dart:87
  ///
  /// In en, this message translates to:
  /// **'Needs metadata'**
  String get needsMetadata;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:519
  ///
  /// In en, this message translates to:
  /// **'Negotiated: {arg1}'**
  String negotiated(Object arg1);

  /// lib/features/settings/screens/widget_settings_screen.dart:674
  ///
  /// In en, this message translates to:
  /// **'Neon lime with signal-orange Replay accents'**
  String get neonLimeWithSignalOrangeReplay;

  /// lib/models/song.dart:357
  ///
  /// In en, this message translates to:
  /// **'Neon Nights'**
  String get neonNights;

  /// lib/models/song.dart:328
  ///
  /// In en, this message translates to:
  /// **'Neon Pulse'**
  String get neonPulse;

  /// lib/features/settings/screens/widget_settings_screen.dart:878
  ///
  /// In en, this message translates to:
  /// **'Neon Skyline'**
  String get neonSkyline;

  /// lib/models/playback_context.dart:16
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get network;

  /// lib/features/settings/screens/network_sources_screen.dart:136
  ///
  /// In en, this message translates to:
  /// **'Network Sources'**
  String get networkSources;

  /// lib/features/settings/screens/equalizer_screen.dart:3492
  ///
  /// In en, this message translates to:
  /// **'{amount}% neutral'**
  String neutral(Object amount);

  /// lib/features/settings/screens/network_sources_screen.dart:318
  ///
  /// In en, this message translates to:
  /// **'Never synced'**
  String get neverSynced;

  /// lib/features/settings/screens/library_settings_screen.dart:1009
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newLabel;

  /// lib/features/onboarding/screens/onboarding_screen.dart:269
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// lib/widgets/common/mini_player_bar.dart:266
  ///
  /// In en, this message translates to:
  /// **'Next song'**
  String get nextSong;

  /// lib/features/settings/widgets/mini_player_customization.dart:184
  ///
  /// In en, this message translates to:
  /// **'Next Song'**
  String get nextSong2;

  /// lib/features/milestone/widgets/milestone_card.dart:217
  ///
  /// In en, this message translates to:
  /// **'Next: {arg1} — {remaining} {unit} to go'**
  String nextToGo(Object arg1, Object remaining, Object unit);

  /// lib/features/settings/screens/network_server_edit_screen.dart:74
  ///
  /// In en, this message translates to:
  /// **'Nextcloud · ownCloud · SabreDAV'**
  String get nextcloudOwncloudSabredav;

  /// lib/features/recap/widgets/replay_card_options.dart:11
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get night;

  /// lib/features/settings/screens/logs_screen.dart:220
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// lib/features/settings/screens/settings_screen.dart:254
  ///
  /// In en, this message translates to:
  /// **'No achievements yet — keep listening'**
  String get noAchievementsYetKeepListening;

  /// lib/features/recap/widgets/replay_poster.dart:228
  ///
  /// In en, this message translates to:
  /// **'No album data yet'**
  String get noAlbumDataYet;

  /// lib/features/albums/screens/albums_screen.dart:442
  ///
  /// In en, this message translates to:
  /// **'No Albums Found'**
  String get noAlbumsFound;

  /// lib/features/albums/widgets/identify_album_sheet.dart:339
  ///
  /// In en, this message translates to:
  /// **'No Apple Music release found. Try editing the artist or album name and searching again.'**
  String get noAppleMusicReleaseFoundTry;

  /// lib/features/artists/screens/artists_screen.dart:477
  ///
  /// In en, this message translates to:
  /// **'No Artists Found'**
  String get noArtistsFound;

  /// lib/features/artists/screens/artists_screen.dart:533
  ///
  /// In en, this message translates to:
  /// **'No artists match \"{_searchQuery}\"'**
  String noArtistsMatch(Object _searchQuery);

  /// lib/features/settings/screens/library_settings_screen.dart:1427
  ///
  /// In en, this message translates to:
  /// **'No audio was found. If this folder contains music, a .nomedia file may be hiding it, or Android hasn\'t indexed it yet. Try enabling deep scan, or remove any .nomedia file and re-scan.'**
  String get noAudioWasFoundIfThis;

  /// lib/features/settings/screens/casting_settings_screen.dart:204
  ///
  /// In en, this message translates to:
  /// **'No casting devices found. Make sure your phone and the receiver are on the same network.'**
  String get noCastingDevicesFoundMakeSure;

  /// lib/features/search/screens/search_screen.dart:315
  ///
  /// In en, this message translates to:
  /// **'No categories selected'**
  String get noCategoriesSelected;

  /// lib/features/whats_new/widgets/whats_new_bottom_sheet.dart:56
  ///
  /// In en, this message translates to:
  /// **'No changelog notes for this version yet.'**
  String get noChangelogNotesForThisVersion;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'No custom album art is set yet.'**
  String get noCustomAlbumArtIsSet;

  /// lib/features/settings/screens/equalizer_screen.dart:788
  ///
  /// In en, this message translates to:
  /// **'No custom presets yet.'**
  String get noCustomPresetsYet;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:393
  ///
  /// In en, this message translates to:
  /// **'No duplicates found'**
  String get noDuplicatesFound;

  /// lib/features/favorites/screens/favorites_screen.dart:353
  ///
  /// In en, this message translates to:
  /// **'No Favorites Yet'**
  String get noFavoritesYet;

  /// lib/features/menu/screens/menu_screen.dart:2329
  ///
  /// In en, this message translates to:
  /// **'No featured track yet'**
  String get noFeaturedTrackYet;

  /// lib/services/eq_preset_file_service.dart:185
  ///
  /// In en, this message translates to:
  /// **'No filters found in preset file.'**
  String get noFiltersFoundInPresetFile;

  /// lib/features/folders/screens/folders_screen.dart:368
  ///
  /// In en, this message translates to:
  /// **'No Folders Added'**
  String get noFoldersAdded;

  /// lib/features/recently_played/screens/recently_played_screen.dart:346
  ///
  /// In en, this message translates to:
  /// **'No History Yet'**
  String get noHistoryYet;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:80
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Please check your network and try again.'**
  String get noInternetConnectionPleaseCheckYour;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'No library files were found for this album.'**
  String get noLibraryFilesForThisAlbum;

  /// lib/features/settings/screens/logs_screen.dart:441
  ///
  /// In en, this message translates to:
  /// **'No logs yet.'**
  String get noLogsYet;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:166
  ///
  /// In en, this message translates to:
  /// **'No lyrics found online for this song.'**
  String get noLyricsFoundOnlineForThis;

  /// lib/features/player/widgets/inline_lyrics_panel.dart:413
  ///
  /// In en, this message translates to:
  /// **'No lyrics yet'**
  String get noLyricsYet;

  /// lib/features/albums/widgets/identify_album_sheet.dart:524
  ///
  /// In en, this message translates to:
  /// **'No match found'**
  String get noMatchFound;

  /// lib/features/settings/screens/logs_screen.dart:441
  ///
  /// In en, this message translates to:
  /// **'No matches.'**
  String get noMatches;

  /// lib/features/manual/screens/manual_screen.dart:224
  ///
  /// In en, this message translates to:
  /// **'No matches for \"{_query}\"'**
  String noMatchesFor(Object _query);

  /// lib/features/songs/screens/songs_screen.dart:1854
  ///
  /// In en, this message translates to:
  /// **'No matches found'**
  String get noMatchesFound;

  /// lib/features/settings/screens/widgets/autoeq_search_sheet.dart:317
  ///
  /// In en, this message translates to:
  /// **'No matches. Try fewer words or search online.'**
  String get noMatchesTryFewerWordsOr;

  /// lib/features/songs/screens/songs_screen.dart:1846
  ///
  /// In en, this message translates to:
  /// **'No Music Yet'**
  String get noMusicYet;

  /// lib/features/recently_added/screens/recently_added_screen.dart:318
  ///
  /// In en, this message translates to:
  /// **'No New Additions Yet'**
  String get noNewAdditionsYet;

  /// lib/features/settings/screens/app_info_settings_screen.dart:95
  ///
  /// In en, this message translates to:
  /// **'No new update found.'**
  String get noNewUpdateFound;

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:489
  ///
  /// In en, this message translates to:
  /// **'No online artwork found'**
  String get noOnlineArtworkFound;

  /// lib/features/settings/screens/casting_settings_screen.dart:264
  ///
  /// In en, this message translates to:
  /// **'No output devices available.'**
  String get noOutputDevicesAvailable;

  /// lib/features/settings/screens/app_info_settings_screen.dart:251
  ///
  /// In en, this message translates to:
  /// **'No patch notes available yet.'**
  String get noPatchNotesAvailableYet;

  /// lib/features/menu/screens/menu_screen.dart:1362
  ///
  /// In en, this message translates to:
  /// **'No playback yet'**
  String get noPlaybackYet;

  /// lib/features/menu/screens/menu_screen.dart:989
  ///
  /// In en, this message translates to:
  /// **'No playlists yet'**
  String get noPlaylistsYet;

  /// lib/features/playlists/screens/playlists_screen.dart:234
  ///
  /// In en, this message translates to:
  /// **'No Playlists Yet'**
  String get noPlaylistsYet2;

  /// lib/features/player/widgets/add_to_playlist_sheet.dart:79
  ///
  /// In en, this message translates to:
  /// **'No playlists yet.\nCreate one in the Playlists tab.'**
  String get noPlaylistsYetNcreateOneIn;

  /// lib/features/recap/widgets/replay_poster.dart:323
  ///
  /// In en, this message translates to:
  /// **'No ranking data yet'**
  String get noRankingDataYet;

  /// lib/features/search/screens/search_screen.dart:282
  ///
  /// In en, this message translates to:
  /// **'No results for \"{query}\"'**
  String noResultsFor(Object query);

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:196
  ///
  /// In en, this message translates to:
  /// **'No results found for \"{query}\".'**
  String noResultsFoundFor(Object query);

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1063
  ///
  /// In en, this message translates to:
  /// **'No rip data'**
  String get noRipData;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:229
  ///
  /// In en, this message translates to:
  /// **'No scan results yet'**
  String get noScanResultsYet;

  /// lib/features/playlists/screens/playlists_screen.dart:472
  ///
  /// In en, this message translates to:
  /// **'No server playlists found'**
  String get noServerPlaylistsFound;

  /// lib/features/settings/screens/network_sources_screen.dart:190
  ///
  /// In en, this message translates to:
  /// **'No servers connected'**
  String get noServersConnected;

  /// lib/features/folders/screens/folders_screen.dart:1362
  ///
  /// In en, this message translates to:
  /// **'No Songs Found'**
  String get noSongsFound;

  /// lib/features/playlists/screens/playlist_detail_screen.dart:522
  ///
  /// In en, this message translates to:
  /// **'No songs in this playlist'**
  String get noSongsInThisPlaylist;

  /// lib/features/queue/screens/queue_screen.dart:507
  ///
  /// In en, this message translates to:
  /// **'No upcoming queue items yet.'**
  String get noUpcomingQueueItemsYet;

  /// lib/features/settings/screens/app_info_settings_screen.dart:165
  ///
  /// In en, this message translates to:
  /// **'No Update Available'**
  String get noUpdateAvailable;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:965
  ///
  /// In en, this message translates to:
  /// **'No URB data'**
  String get noUrbData;

  /// lib/features/settings/screens/uac2_settings_screen.dart:289
  ///
  /// In en, this message translates to:
  /// **'No USB audio devices found'**
  String get noUsbAudioDevicesFound;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1698
  ///
  /// In en, this message translates to:
  /// **'No word timing yet. Auto-fill spreads the words evenly as a starting point — or capture them in Word Sync mode.'**
  String get noWordTimingYetAutoFill;

  /// lib/models/song.dart:323
  ///
  /// In en, this message translates to:
  /// **'Nocturnal'**
  String get nocturnal;

  /// lib/features/settings/screens/equalizer_screen.dart:3769
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// lib/features/settings/screens/audio_settings_screen.dart:198
  ///
  /// In en, this message translates to:
  /// **'Keep songs at more consistent perceived loudness, reducing volume adjustments'**
  String get normalizeEachTrackToMatchLoudness;

  /// lib/widgets/alac_conversion_indicator.dart:112
  ///
  /// In en, this message translates to:
  /// **'Not an ALAC file'**
  String get notAnAlacFile;

  /// lib/features/settings/screens/audio_settings_screen.dart:308
  ///
  /// In en, this message translates to:
  /// **'Not available in bit-perfect mode'**
  String get notAvailableInBitPerfectMode;

  /// lib/features/settings/screens/library_settings_screen.dart:1888
  ///
  /// In en, this message translates to:
  /// **'Not granted — enable so scans cover DSD/DSF/WavPack files the system index may skip'**
  String get notGrantedEnableSoScansCover;

  /// lib/features/settings/screens/uac2_settings_screen.dart:715
  ///
  /// In en, this message translates to:
  /// **'Not held'**
  String get notHeld;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1620
  ///
  /// In en, this message translates to:
  /// **'Not recommended for normal usage. DSD playback is unstable and may cause audio glitches.'**
  String get notRecommendedForNormalUsageDsd;

  /// lib/features/settings/screens/uac2_settings_screen.dart:705
  ///
  /// In en, this message translates to:
  /// **'Not registered'**
  String get notRegistered;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:275
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1156
  ///
  /// In en, this message translates to:
  /// **'Not stamped yet'**
  String get notStampedYet;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1103
  ///
  /// In en, this message translates to:
  /// **'Not verified'**
  String get notVerified;

  /// lib/providers/equalizer_provider.dart:39
  ///
  /// In en, this message translates to:
  /// **'Notch'**
  String get notch;

  /// lib/features/settings/screens/equalizer_screen.dart:2642
  ///
  /// In en, this message translates to:
  /// **'Notch Depth'**
  String get notchDepth;

  /// lib/models/album_color_mode.dart:37
  ///
  /// In en, this message translates to:
  /// **'Noticeable tinting from album art.'**
  String get noticeableTintingFromAlbumArt;

  /// lib/features/milestone/screens/milestones_screen.dart:512
  ///
  /// In en, this message translates to:
  /// **'Nov'**
  String get nov;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1032
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get now;

  /// lib/features/player/screens/full_player_screen.dart:604
  ///
  /// In en, this message translates to:
  /// **'Now Playing'**
  String get nowPlaying;

  /// lib/features/queue/screens/queue_screen.dart:550
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get nowPlaying2;

  /// lib/models/song_tile_thumbnail_mode.dart:22
  ///
  /// In en, this message translates to:
  /// **'Number on Art'**
  String get numberOnArt;

  /// lib/models/song.dart:312
  ///
  /// In en, this message translates to:
  /// **'Ocean Waves'**
  String get oceanWaves;

  /// lib/features/milestone/screens/milestones_screen.dart:511
  ///
  /// In en, this message translates to:
  /// **'Oct'**
  String get oct;

  /// lib/features/settings/screens/audio_settings_screen.dart:189
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// lib/features/settings/screens/library_settings_screen.dart:2197
  ///
  /// In en, this message translates to:
  /// **'Off crops to fill the square; on stretches the artwork edge-to-edge'**
  String get offCropsToFillTheSquare;

  /// lib/features/settings/screens/app_info_settings_screen.dart:158
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// lib/features/settings/screens/equalizer_screen.dart:3911
  ///
  /// In en, this message translates to:
  /// **'On Android, Standard (just_audio) now applies native counterparts for EQ, dynamics, balance, and spatial FX on supported devices. Flick\'s High Quality Engine still delivers the most exact version of these controls, so some Android results are approximate.'**
  String get onAndroidTheStandardJustAudio;

  /// lib/features/menu/screens/menu_screen.dart:1748
  ///
  /// In en, this message translates to:
  /// **'On Repeat'**
  String get onRepeat;

  /// lib/features/onboarding/screens/onboarding_screen.dart:44
  ///
  /// In en, this message translates to:
  /// **'Swipe between tabs to explore\nSongs, Artists, Albums, and\nPlaylists. Sort and search\nyour entire collection.'**
  String get onboardingBrowseBody;

  /// lib/features/onboarding/screens/onboarding_screen.dart:43
  ///
  /// In en, this message translates to:
  /// **'Browse\nYour Music'**
  String get onboardingBrowseTitle;

  /// lib/features/onboarding/screens/onboarding_screen.dart:38
  ///
  /// In en, this message translates to:
  /// **'Find music automatically from your\ndevice library, or choose folders\nyou want Flick to scan.\nYou can change this later in Settings.'**
  String get onboardingLibraryBody;

  /// lib/features/onboarding/screens/onboarding_screen.dart:37
  ///
  /// In en, this message translates to:
  /// **'Build Your\nLibrary'**
  String get onboardingLibraryTitle;

  /// lib/features/onboarding/screens/onboarding_screen.dart:50
  ///
  /// In en, this message translates to:
  /// **'Tap any song for the full player\nwith waveform seek bar,\nequalizer, lyrics, and ambient\nalbum art visuals.'**
  String get onboardingPlaybackBody;

  /// lib/features/onboarding/screens/onboarding_screen.dart:49
  ///
  /// In en, this message translates to:
  /// **'Rich\nPlayback'**
  String get onboardingPlaybackTitle;

  /// lib/features/onboarding/screens/onboarding_screen.dart:56
  ///
  /// In en, this message translates to:
  /// **'Take a short tour of the controls,\nor explore at your own pace.\nNothing plays automatically.'**
  String get onboardingReadyBody;

  /// lib/features/onboarding/screens/onboarding_screen.dart:55
  ///
  /// In en, this message translates to:
  /// **'Ready When\nYou Are'**
  String get onboardingReadyTitle;

  /// lib/features/onboarding/screens/onboarding_screen.dart:31
  ///
  /// In en, this message translates to:
  /// **'A beautiful, fast music player\nbuilt for your local library.\nNo ads. No tracking. Just music.'**
  String get onboardingWelcomeBody;

  /// lib/features/onboarding/screens/onboarding_screen.dart:30
  ///
  /// In en, this message translates to:
  /// **'Welcome to\nFlick Player'**
  String get onboardingWelcomeTitle;

  /// lib/features/settings/widgets/apple_music_settings_tile.dart
  ///
  /// In en, this message translates to:
  /// **'Online artist & album information'**
  String get onlineArtistAlbumInformation;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:557
  ///
  /// In en, this message translates to:
  /// **'Only library entries are removed — your audio files stay on disk.'**
  String get onlyLibraryEntriesAreRemovedYour;

  /// lib/features/settings/screens/library_settings_screen.dart:702
  ///
  /// In en, this message translates to:
  /// **'Only re-read files that are new or changed.'**
  String get onlyReReadFilesThatAre;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:156
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// lib/features/recap/screens/replay_studio_screen.dart:407
  ///
  /// In en, this message translates to:
  /// **'Open Android settings'**
  String get openAndroidSettings;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:351
  ///
  /// In en, this message translates to:
  /// **'Open Bluetooth Codec Settings'**
  String get openBluetoothCodecSettings;

  /// lib/features/settings/screens/app_info_settings_screen.dart:401
  ///
  /// In en, this message translates to:
  /// **'Open Full Notes'**
  String get openFullNotes;

  /// lib/features/albums/screens/album_detail_screen.dart:360
  ///
  /// In en, this message translates to:
  /// **'Open in Apple Music'**
  String get openInAppleMusic;

  /// lib/features/settings/screens/app_info_settings_screen.dart:631
  ///
  /// In en, this message translates to:
  /// **'Open in Play Store'**
  String get openInPlayStore;

  /// lib/features/menu/screens/menu_screen.dart:1322
  ///
  /// In en, this message translates to:
  /// **'Open Library'**
  String get openLibrary;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:717
  ///
  /// In en, this message translates to:
  /// **'Open listenbrainz.org/settings'**
  String get openListenbrainzOrgSettings;

  /// lib/features/onboarding/widgets/tutorial_overlay.dart:345
  ///
  /// In en, this message translates to:
  /// **'Open Manual'**
  String get openManual;

  /// lib/features/menu/screens/menu_screen.dart:1319
  ///
  /// In en, this message translates to:
  /// **'Open Player'**
  String get openPlayer;

  /// lib/features/settings/screens/app_info_settings_screen.dart:312
  ///
  /// In en, this message translates to:
  /// **'Open Release Notes'**
  String get openReleaseNotes;

  /// lib/features/settings/screens/app_info_settings_screen.dart:660
  ///
  /// In en, this message translates to:
  /// **'Open source licenses'**
  String get openSourceLicenses;

  /// lib/features/settings/screens/app_info_settings_screen.dart:144
  ///
  /// In en, this message translates to:
  /// **'Open the Play Store to install the latest Flick build'**
  String get openThePlayStoreToInstall;

  /// lib/features/player/screens/full_player_screen.dart:616
  ///
  /// In en, this message translates to:
  /// **'Opened from Latch'**
  String get openedFromLocker;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:700
  ///
  /// In en, this message translates to:
  /// **'OpenSL ES'**
  String get openslEs;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:639
  ///
  /// In en, this message translates to:
  /// **'OpenSL ES (legacy)'**
  String get openslEsLegacy;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:851
  ///
  /// In en, this message translates to:
  /// **'Or remove all using recommended picks'**
  String get orRemoveAllUsingRecommendedPicks;

  /// lib/models/song_view_mode.dart:17
  ///
  /// In en, this message translates to:
  /// **'Orbital'**
  String get orbital;

  /// Explains that orbit cards and the path can pass behind the library header and search bar, but stay inside the Songs screen.
  ///
  /// In en, this message translates to:
  /// **'Orbit cards and the path can pass behind the Your Library heading and search bar. They stay inside the Songs screen and are clipped at its edges.'**
  String get orbitHeaderBoundaryBody;

  /// Title of the notice about the orbit passing behind the library header.
  ///
  /// In en, this message translates to:
  /// **'Orbit passes behind the library header'**
  String get orbitHeaderBoundaryTitle;

  /// Explains when the landscape orbit profile is applied.
  ///
  /// In en, this message translates to:
  /// **'Used when the app window is wider than it is tall.'**
  String get orbitLandscapeHint;

  /// Header for choosing the portrait or landscape orbit profile.
  ///
  /// In en, this message translates to:
  /// **'Layout Profile'**
  String get orbitLayoutProfile;

  /// Option to curve portrait Orbit toward the physical left edge.
  ///
  /// In en, this message translates to:
  /// **'Left side'**
  String get orbitLeftSide;

  /// Explains when the portrait orbit profile is applied.
  ///
  /// In en, this message translates to:
  /// **'Used when the app window is taller than it is wide.'**
  String get orbitPortraitHint;

  /// Tooltip for collapsing the orbit preview.
  ///
  /// In en, this message translates to:
  /// **'Hide preview'**
  String get orbitPreviewHide;

  /// Explains that the orbit preview is browse-only.
  ///
  /// In en, this message translates to:
  /// **'Swipe to browse. Nothing plays, queues, or changes your favorites.'**
  String get orbitPreviewHint;

  /// Tooltip for expanding the orbit preview.
  ///
  /// In en, this message translates to:
  /// **'Show preview'**
  String get orbitPreviewShow;

  /// Option to curve portrait Orbit toward the physical right edge.
  ///
  /// In en, this message translates to:
  /// **'Right side'**
  String get orbitRightSide;

  /// Header for orbit visuals shared by both orientation profiles.
  ///
  /// In en, this message translates to:
  /// **'Shared Visuals'**
  String get orbitSharedVisuals;

  /// Setting for which physical edge portrait Orbit curves toward.
  ///
  /// In en, this message translates to:
  /// **'Orbit Side'**
  String get orbitSide;

  /// Subtitle explaining the Orbit Side choice.
  ///
  /// In en, this message translates to:
  /// **'Which edge the orbit arc opens toward'**
  String get orbitSideHint;

  /// lib/features/playlists/screens/playlist_detail_screen.dart:604
  ///
  /// In en, this message translates to:
  /// **'Other Playlists'**
  String get otherPlaylists;

  /// lib/features/menu/screens/menu_screen.dart:499
  ///
  /// In en, this message translates to:
  /// **'Rust-powered engine with DSP and crossfade support. A good fit for daily listening with effects.'**
  String get ourRustPoweredEngineCleanerSound;

  /// lib/features/settings/widgets/mini_player_customization.dart:209
  ///
  /// In en, this message translates to:
  /// **'Outline the mini player'**
  String get outlineTheMiniPlayer;

  /// lib/features/settings/screens/casting_settings_screen.dart:281
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get output;

  /// lib/features/settings/screens/casting_settings_screen.dart:120
  ///
  /// In en, this message translates to:
  /// **'Output Device'**
  String get outputDevice;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:408
  ///
  /// In en, this message translates to:
  /// **'Output Mode'**
  String get outputMode;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:601
  ///
  /// In en, this message translates to:
  /// **'Output rate'**
  String get outputRate;

  /// lib/features/settings/screens/audio_settings_screen.dart:321
  ///
  /// In en, this message translates to:
  /// **'Overlap the end of a track with the next'**
  String get overlapTheEndOfATrack;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:299
  ///
  /// In en, this message translates to:
  /// **'Overlay permission is required to show the floating player'**
  String get overlayPermissionIsRequiredToShow;

  /// lib/features/recap/screens/replay_studio_screen.dart:643
  ///
  /// In en, this message translates to:
  /// **'Overview metrics · choose up to 3'**
  String get overviewMetricsChooseUpTo3;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:110
  ///
  /// In en, this message translates to:
  /// **'Paired'**
  String get paired;

  /// lib/features/settings/screens/equalizer_screen.dart:4169
  ///
  /// In en, this message translates to:
  /// **'Parametric'**
  String get parametric;

  /// lib/features/settings/screens/equalizer_screen.dart:2205
  ///
  /// In en, this message translates to:
  /// **'{arg1} parametric bands with independent frequency, gain, and Q shaping. Tap to interact.'**
  String parametricBandsWithIndependentFrequency(Object arg1);

  /// lib/features/settings/screens/equalizer_screen.dart:2160
  ///
  /// In en, this message translates to:
  /// **'Parametric EQ'**
  String get parametricEq;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:682
  ///
  /// In en, this message translates to:
  /// **'Passthrough'**
  String get passthrough;

  /// lib/features/settings/screens/network_server_edit_screen.dart:456
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// lib/features/player/screens/lyrics_sync_screen.dart:623
  ///
  /// In en, this message translates to:
  /// **'Paste or type the song lyrics here — one line per row'**
  String get pasteOrTypeTheSongLyrics;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:741
  ///
  /// In en, this message translates to:
  /// **'Paste your ListenBrainz token'**
  String get pasteYourListenbrainzToken;

  /// lib/features/settings/screens/app_info_settings_screen.dart:259
  ///
  /// In en, this message translates to:
  /// **'Patch Notes'**
  String get patchNotes;

  /// lib/widgets/common/mini_player_bar.dart:262
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:260
  ///
  /// In en, this message translates to:
  /// **'Pause on Bluetooth Connect'**
  String get pauseOnBluetoothConnect;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:249
  ///
  /// In en, this message translates to:
  /// **'Pause on Disconnect'**
  String get pauseOnDisconnect;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:282
  ///
  /// In en, this message translates to:
  /// **'Pause on USB DAC Attach'**
  String get pauseOnUsbDacAttach;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:293
  ///
  /// In en, this message translates to:
  /// **'Pause on USB DAC Detach'**
  String get pauseOnUsbDacDetach;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:987
  ///
  /// In en, this message translates to:
  /// **'PCM Frames'**
  String get pcmFrames;

  /// lib/features/recap/widgets/replay_card_options.dart:24
  ///
  /// In en, this message translates to:
  /// **'Peak hour'**
  String get peakHour;

  /// lib/providers/equalizer_provider.dart:27
  ///
  /// In en, this message translates to:
  /// **'Peaking'**
  String get peaking;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:230
  ///
  /// In en, this message translates to:
  /// **'Permission'**
  String get permission;

  /// lib/features/menu/screens/menu_screen.dart:1837
  ///
  /// In en, this message translates to:
  /// **'Personal playlist'**
  String get personalPlaylist;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:401
  ///
  /// In en, this message translates to:
  /// **'Phone and headset volume are independent'**
  String get phoneAndHeadsetVolumeAreIndependent;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:400
  ///
  /// In en, this message translates to:
  /// **'Phone and headset volume are linked'**
  String get phoneAndHeadsetVolumeAreLinked;

  /// lib/features/recap/screens/replay_studio_screen.dart:619
  ///
  /// In en, this message translates to:
  /// **'Photo framing'**
  String get photoFraming;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1390
  ///
  /// In en, this message translates to:
  /// **'Pick a line with lyrics'**
  String get pickALineWithLyrics;

  /// lib/features/player/screens/lyrics_sync_screen.dart:678
  ///
  /// In en, this message translates to:
  /// **'1. Pick a lyric line in Lines, then switch to Tools.\n2. Press play and tap the big \"Tap Word\" button as you hear each word — the first tap also stamps the line.\n3. Tap a word chip to nudge, re-time, or clear it.\n4. Lines with every word stamped save with per-word karaoke timing.'**
  String get pickALyricLineIn;

  /// lib/features/recap/screens/replay_studio_screen.dart:610
  ///
  /// In en, this message translates to:
  /// **'Pick again'**
  String get pickAgain;

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:341
  ///
  /// In en, this message translates to:
  /// **'Pick Image'**
  String get pickImage;

  /// lib/features/menu/screens/menu_screen.dart:933
  ///
  /// In en, this message translates to:
  /// **'Pick up exactly where your last sessions left off.'**
  String get pickUpExactlyWhereYourLast;

  /// lib/widgets/equalizer/interactive_eq_graph.dart:158
  ///
  /// In en, this message translates to:
  /// **'Pinch apart = narrower (higher Q)\nPinch together = wider (lower Q)'**
  String get pinchApartNarrowerHigherQNpinch;

  /// lib/features/player/widgets/pitch_bottom_sheet.dart:37
  ///
  /// In en, this message translates to:
  /// **'Pitch'**
  String get pitch;

  /// lib/features/player/widgets/pitch_bottom_sheet.dart:95
  ///
  /// In en, this message translates to:
  /// **'{semitones, plural, =1{{semitones} semitone} other{{semitones} semitones}}'**
  String pitchSemitones(int semitones);

  /// lib/features/settings/screens/orbit_settings_screen.dart:143
  ///
  /// In en, this message translates to:
  /// **'Pixelated — lightest on memory'**
  String get pixelatedLightestOnMemory;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:581
  ///
  /// In en, this message translates to:
  /// **'Plain'**
  String get plain;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:379
  ///
  /// In en, this message translates to:
  /// **'Plain Text'**
  String get plainText;

  /// lib/widgets/common/detail_header.dart:273
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// lib/features/menu/screens/menu_screen.dart:1316
  ///
  /// In en, this message translates to:
  /// **'Play a few songs and this page will start filling with mixes, artists, and shortcuts.'**
  String get playAFewSongsAndThis;

  /// lib/data/repositories/recently_played_repository.dart:33
  ///
  /// In en, this message translates to:
  /// **'Play a few tracks today to build your daily recap.'**
  String get playAFewTracksTodayTo;

  /// lib/features/settings/screens/queue_settings_screen.dart:75
  ///
  /// In en, this message translates to:
  /// **'Play a random library song when the queue ends'**
  String get playARandomLibrarySongWhen;

  /// lib/features/menu/screens/menu_screen.dart:1321
  ///
  /// In en, this message translates to:
  /// **'Play Again'**
  String get playAgain;

  /// lib/features/settings/screens/audio_settings_screen.dart:190
  ///
  /// In en, this message translates to:
  /// **'Keep the recorded loudness without adjustment'**
  String get playAtTheRecordedLevel;

  /// lib/features/recap/screens/replay_studio_screen.dart:679
  ///
  /// In en, this message translates to:
  /// **'Play badges'**
  String get playBadges;

  /// lib/models/shuffle_mode.dart:22
  ///
  /// In en, this message translates to:
  /// **'Play categories in random order, tracks in sequence'**
  String get playCategoriesInRandomOrderTracks;

  /// lib/models/shuffle_mode.dart:19
  ///
  /// In en, this message translates to:
  /// **'Play in order'**
  String get playInOrder;

  /// lib/features/queue/screens/queue_screen.dart:843
  ///
  /// In en, this message translates to:
  /// **'Play next'**
  String get playNext;

  /// lib/features/settings/screens/privacy_policy_screen.dart:76
  ///
  /// In en, this message translates to:
  /// **'Play Store updates use Google Play In-App Update API (governed by Google\'s privacy policies). Patch notes are fetched from GitHub Releases API without sending personal data.'**
  String get playStoreUpdatesUseGooglePlay;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:28
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get playback;

  /// lib/features/settings/screens/library_settings_screen.dart:336
  ///
  /// In en, this message translates to:
  /// **'Playback Cache Limit'**
  String get playbackCacheLimit;

  /// lib/features/settings/screens/library_settings_screen.dart:328
  ///
  /// In en, this message translates to:
  /// **'Playback cache limit: {arg1}'**
  String playbackCacheLimit2(Object arg1);

  /// lib/features/settings/screens/library_settings_screen.dart:327
  ///
  /// In en, this message translates to:
  /// **'Playback cache unlimited'**
  String get playbackCacheUnlimited;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:263
  ///
  /// In en, this message translates to:
  /// **'Playback continues when a Bluetooth device connects'**
  String get playbackContinuesWhenABluetoothDevice;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:285
  ///
  /// In en, this message translates to:
  /// **'Playback continues when a USB DAC is plugged in'**
  String get playbackContinuesWhenAUsbDac;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:296
  ///
  /// In en, this message translates to:
  /// **'Playback continues when a USB DAC is unplugged'**
  String get playbackContinuesWhenAUsbDac2;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:252
  ///
  /// In en, this message translates to:
  /// **'Playback continues when audio output disconnects'**
  String get playbackContinuesWhenAudioOutput;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:37
  ///
  /// In en, this message translates to:
  /// **'Playback continues when the app is swiped away'**
  String get playbackContinuesWhenTheAppIs;

  /// lib/app/app.dart:488
  ///
  /// In en, this message translates to:
  /// **'Playback desynced'**
  String get playbackDesynced;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:24
  ///
  /// In en, this message translates to:
  /// **'Playback & Display'**
  String get playbackDisplay;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:324
  ///
  /// In en, this message translates to:
  /// **'Playback Engine'**
  String get playbackEngine;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1051
  ///
  /// In en, this message translates to:
  /// **'Playback is using Android-managed output and may be resampled.'**
  String get playbackIsUsingAndroidManagedOutput;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1053
  ///
  /// In en, this message translates to:
  /// **'Playback is using the standard Android output path.'**
  String get playbackIsUsingTheStandardAndroid;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1055
  ///
  /// In en, this message translates to:
  /// **'Playback mode will update after the next route or playback refresh.'**
  String get playbackModeWillUpdateAfterThe;

  /// lib/features/settings/screens/uac2_settings_screen.dart:616
  ///
  /// In en, this message translates to:
  /// **'Playback Path'**
  String get playbackPath;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:262
  ///
  /// In en, this message translates to:
  /// **'Playback pauses when a Bluetooth audio device connects'**
  String get playbackPausesWhenABluetoothAudio;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:284
  ///
  /// In en, this message translates to:
  /// **'Playback pauses when a USB DAC is plugged in'**
  String get playbackPausesWhenAUsbDac;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:295
  ///
  /// In en, this message translates to:
  /// **'Playback pauses when a USB DAC is physically unplugged'**
  String get playbackPausesWhenAUsbDac2;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:251
  ///
  /// In en, this message translates to:
  /// **'Playback pauses when Bluetooth or headphones disconnect'**
  String get playbackPausesWhenBluetoothOrHeadphones;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:246
  ///
  /// In en, this message translates to:
  /// **'Playback pauses while notification sounds play'**
  String get playbackPausesWhileNotificationSoundsPlay;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:273
  ///
  /// In en, this message translates to:
  /// **'Playback resumes when a device reconnects within 30 seconds'**
  String get playbackResumesWhenADeviceReconnects;

  /// lib/features/player/widgets/song_actions_sheet.dart:342
  ///
  /// In en, this message translates to:
  /// **'Playback Speed'**
  String get playbackSpeed;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:38
  ///
  /// In en, this message translates to:
  /// **'Playback stops when the app is swiped away'**
  String get playbackStopsWhenTheAppIs;

  /// lib/features/recently_played/screens/recently_played_screen.dart:268
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} song} other{{count} songs}} played'**
  String played(int count);

  /// Selects which side of the landscape Now Playing screen displays the album artwork.
  ///
  /// In en, this message translates to:
  /// **'Artwork side'**
  String get artworkSide;

  /// Selects whether open lyrics replace the album artwork or the song information in landscape.
  ///
  /// In en, this message translates to:
  /// **'Lyrics replace'**
  String get lyricsPlacement;

  /// Lyrics replace the album artwork, leaving the song information and controls visible.
  ///
  /// In en, this message translates to:
  /// **'Album art'**
  String get lyricsOnAlbumArt;

  /// Lyrics replace the title, artist, album and badges while the album artwork stays visible.
  ///
  /// In en, this message translates to:
  /// **'Song info'**
  String get lyricsOnSongInfo;

  /// Physical left side of the screen.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get playerPaneLeft;

  /// Physical right side of the screen.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get playerPaneRight;

  /// lib/features/player/widgets/player_layout_sheet.dart:92
  ///
  /// In en, this message translates to:
  /// **'Player Layout'**
  String get playerLayout;

  /// Full-player song actions sheet; Taglish uses supplied wording.
  ///
  /// In en, this message translates to:
  /// **'Add to Playlist'**
  String get playerMenuAddToPlaylist;

  /// Full-player song actions sheet; Taglish uses supplied wording.
  ///
  /// In en, this message translates to:
  /// **'Add to Queue'**
  String get playerMenuAddToQueue;

  /// Full-player song actions sheet; Taglish uses supplied wording.
  ///
  /// In en, this message translates to:
  /// **'Edit Metadata'**
  String get playerMenuEditMetadata;

  /// Full-player song actions sheet; Taglish calls this album art.
  ///
  /// In en, this message translates to:
  /// **'Refresh Motion Art'**
  String get playerMenuRefreshAlbumArt;

  /// Full-player song actions sheet; Taglish uses supplied wording.
  ///
  /// In en, this message translates to:
  /// **'Set Album Art'**
  String get playerMenuSetAlbumArt;

  /// Full-player song actions sheet; Taglish uses supplied wording.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get playerMenuShare;

  /// Full-player song actions sheet; Taglish uses supplied wording.
  ///
  /// In en, this message translates to:
  /// **'Sleep Timer'**
  String get playerMenuSleepTimer;

  /// lib/features/playlists/screens/playlists_screen.dart:92
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} playlist} other{{count} playlists}}'**
  String playlist(int count);

  /// lib/models/playback_context.dart:14
  ///
  /// In en, this message translates to:
  /// **'Playlist'**
  String get playlist2;

  /// lib/features/playlists/playlist_cover_actions.dart:93
  ///
  /// In en, this message translates to:
  /// **'Playlist cover removed'**
  String get playlistCoverRemoved;

  /// lib/features/playlists/playlist_cover_actions.dart:58
  ///
  /// In en, this message translates to:
  /// **'Playlist cover updated'**
  String get playlistCoverUpdated;

  /// lib/features/playlists/screens/playlists_screen.dart:457
  ///
  /// In en, this message translates to:
  /// **'Playlist \"{arg1}\" created'**
  String playlistCreated(Object arg1);

  /// lib/services/playlist_service.dart:627
  ///
  /// In en, this message translates to:
  /// **'Playlist export is currently supported on Android only.'**
  String get playlistExportAndroidOnly;

  /// lib/services/playlist_service.dart:469
  ///
  /// In en, this message translates to:
  /// **'Playlist import is currently supported on Android only.'**
  String get playlistImportAndroidOnly;

  /// lib/features/playlists/screens/playlists_screen.dart:356
  ///
  /// In en, this message translates to:
  /// **'Playlist name'**
  String get playlistName;

  /// lib/services/playlist_service.dart:634
  ///
  /// In en, this message translates to:
  /// **'Playlist not found'**
  String get playlistNotFound;

  /// lib/features/playlists/playlist_rename_action.dart:34
  ///
  /// In en, this message translates to:
  /// **'Playlist renamed to \"{arg1}\"'**
  String playlistRenamed(Object arg1);

  /// lib/features/menu/screens/menu_screen.dart:1446
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get playlists;

  /// lib/features/menu/screens/menu_screen.dart:2699
  ///
  /// In en, this message translates to:
  /// **'{arg1} plays'**
  String plays(Object arg1);

  /// lib/features/recap/widgets/replay_style.dart:45
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 play} other{{count} plays}}'**
  String plays2(int count);

  /// lib/features/recap/widgets/replay_poster.dart:147
  ///
  /// In en, this message translates to:
  /// **'plays in rotation'**
  String get playsInRotation;

  /// lib/features/playlists/screens/playlists_screen.dart:430
  ///
  /// In en, this message translates to:
  /// **'Please enter a playlist name'**
  String get pleaseEnterAPlaylistName;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:584
  ///
  /// In en, this message translates to:
  /// **'Please enter your ListenBrainz user token.'**
  String get pleaseEnterYourListenbrainzUserToken;

  /// Orbit settings profile for windows that are taller than they are wide.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get portrait;

  /// Confirmation shown after resetting the portrait orbit layout.
  ///
  /// In en, this message translates to:
  /// **'Portrait layout reset'**
  String get portraitLayoutReset;

  /// lib/features/recap/screens/replay_studio_screen.dart:423
  ///
  /// In en, this message translates to:
  /// **'{arg1} poster preview. {arg2} plays.'**
  String posterPreviewPlays(Object arg1, Object arg2);

  /// lib/features/settings/screens/audio_settings_screen.dart:213
  ///
  /// In en, this message translates to:
  /// **'Pre-amp'**
  String get preAmp;

  /// lib/features/settings/screens/equalizer_screen.dart:1262
  ///
  /// In en, this message translates to:
  /// **'Preamp'**
  String get preamp;

  /// lib/features/settings/screens/uac2_settings_screen.dart:147
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferences;

  /// lib/features/settings/screens/library_settings_screen.dart:1897
  ///
  /// In en, this message translates to:
  /// **'Preload audio data'**
  String get preloadAudioData;

  /// lib/features/settings/screens/library_settings_screen.dart:2132
  ///
  /// In en, this message translates to:
  /// **'Preload Library Audio'**
  String get preloadLibraryAudio;

  /// lib/features/settings/screens/library_settings_screen.dart:785
  ///
  /// In en, this message translates to:
  /// **'Preloading Audio'**
  String get preloadingAudio;

  /// lib/features/settings/screens/library_settings_screen.dart:1376
  ///
  /// In en, this message translates to:
  /// **'Preloading audio {arg1}/{arg2}'**
  String preloadingAudio2(Object arg1, Object arg2);

  /// lib/widgets/common/floating_scan_progress.dart:379
  ///
  /// In en, this message translates to:
  /// **'Preloading audio'**
  String get preloadingAudio3;

  /// lib/features/recap/screens/replay_studio_screen.dart:753
  ///
  /// In en, this message translates to:
  /// **'Preparing…'**
  String get preparing;

  /// lib/features/settings/screens/equalizer_screen.dart:1890
  ///
  /// In en, this message translates to:
  /// **'Presence'**
  String get presence;

  /// lib/features/settings/screens/equalizer_screen.dart:90
  ///
  /// In en, this message translates to:
  /// **'Preset: {activePresetName}'**
  String preset(Object activePresetName);

  /// lib/services/eq_preset_file_service.dart:115
  ///
  /// In en, this message translates to:
  /// **'Preset file is empty.'**
  String get presetFileIsEmpty;

  /// lib/features/settings/screens/equalizer_screen.dart:578
  ///
  /// In en, this message translates to:
  /// **'Preset imported with adjustments'**
  String get presetImportedWithAdjustments;

  /// lib/features/settings/screens/equalizer_screen.dart:438
  ///
  /// In en, this message translates to:
  /// **'Preset name'**
  String get presetName;

  /// lib/features/settings/screens/equalizer_screen.dart:66
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get presets;

  /// lib/app/app.dart:739
  ///
  /// In en, this message translates to:
  /// **'Press back again to exit'**
  String get pressBackAgainToExit;

  /// lib/features/settings/screens/audio_settings_screen.dart:228
  ///
  /// In en, this message translates to:
  /// **'Prevent Clipping'**
  String get preventClipping;

  /// lib/features/settings/screens/audio_settings_screen.dart:686
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:457
  ///
  /// In en, this message translates to:
  /// **'Preview & Use'**
  String get previewUse;

  /// lib/widgets/common/mini_player_bar.dart:258
  ///
  /// In en, this message translates to:
  /// **'Previous song'**
  String get previousSong;

  /// lib/features/settings/widgets/mini_player_customization.dart:176
  ///
  /// In en, this message translates to:
  /// **'Previous Song'**
  String get previousSong2;

  /// lib/features/settings/screens/uac2_settings_screen.dart:905
  ///
  /// In en, this message translates to:
  /// **'Prewarming'**
  String get prewarming;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:504
  ///
  /// In en, this message translates to:
  /// **'Prioritise connection stability'**
  String get prioritiseConnectionStability;

  /// lib/features/settings/screens/app_info_settings_screen.dart:666
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// lib/features/settings/screens/equalizer_screen.dart:3273
  ///
  /// In en, this message translates to:
  /// **'Processing live'**
  String get processingLive;

  /// lib/features/settings/screens/uac2_settings_screen.dart:475
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get product;

  /// lib/features/settings/screens/uac2_settings_screen.dart:496
  ///
  /// In en, this message translates to:
  /// **'Product ID'**
  String get productId;

  /// lib/features/settings/widgets/mini_player_customization.dart:168
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:234
  ///
  /// In en, this message translates to:
  /// **'Progress Bar'**
  String get progressBar;

  /// lib/features/settings/screens/network_server_edit_screen.dart:372
  ///
  /// In en, this message translates to:
  /// **'Protocol'**
  String get protocol;

  /// lib/features/menu/screens/menu_screen.dart:1783
  ///
  /// In en, this message translates to:
  /// **'Pulled from your late-session plays'**
  String get pulledFromYourLateSessionPlays;

  /// lib/features/settings/screens/widget_settings_screen.dart:299
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get purple;

  /// lib/features/menu/screens/menu_screen.dart:1081
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get queue;

  /// lib/features/player/screens/full_player_screen.dart:777
  ///
  /// In en, this message translates to:
  /// **'Queue {count}'**
  String queue2(Object count);

  /// lib/features/queue/screens/queue_screen.dart:459
  ///
  /// In en, this message translates to:
  /// **'Queue is empty'**
  String get queueIsEmpty;

  /// lib/features/player/widgets/player_navigation.dart:25
  ///
  /// In en, this message translates to:
  /// **'Queued \"{arg1}\"'**
  String queued(Object arg1);

  /// lib/features/albums/screens/album_detail_screen.dart:263
  ///
  /// In en, this message translates to:
  /// **'Queued {arg1} songs'**
  String queuedSongs(Object arg1);

  /// lib/features/songs/screens/songs_screen.dart:1345
  ///
  /// In en, this message translates to:
  /// **'Queued {arg1} songs'**
  String queuedSongs3(Object arg1);

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:29
  ///
  /// In en, this message translates to:
  /// **'Quick Access'**
  String get quickAccess;

  /// lib/features/player/widgets/player_layout_sheet.dart:333
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get quickActions;

  /// lib/features/settings/screens/library_settings_screen.dart:2126
  ///
  /// In en, this message translates to:
  /// **'Quick or full re-index of all folders'**
  String get quickOrFullReIndexOf;

  /// lib/features/settings/screens/library_settings_screen.dart:701
  ///
  /// In en, this message translates to:
  /// **'Quick scan'**
  String get quickScan;

  /// lib/models/advance_list_order.dart:9
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get random;

  /// lib/features/settings/screens/library_settings_screen.dart:1035
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get rate;

  /// lib/features/manual/data/manual_data.dart:236
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get rating;

  /// lib/features/settings/screens/equalizer_screen.dart:3332
  ///
  /// In en, this message translates to:
  /// **'Ratio'**
  String get ratio;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1692
  ///
  /// In en, this message translates to:
  /// **'Raw DSD stream to DAC. Requires ENCODING_DSD hardware support; otherwise falls back to DoP or PCM automatically.'**
  String get rawDsdStreamToDacRequires;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:918
  ///
  /// In en, this message translates to:
  /// **'→ Raw PCM'**
  String get rawPcm;

  /// lib/features/settings/screens/library_settings_screen.dart:710
  ///
  /// In en, this message translates to:
  /// **'Re-read metadata for every file. Slower; use when tags look stale.'**
  String get reReadMetadataForEveryFile;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1086
  ///
  /// In en, this message translates to:
  /// **'Read Mode'**
  String get readMode;

  /// lib/features/recap/screens/replay_studio_screen.dart:562
  ///
  /// In en, this message translates to:
  /// **'Reading the cover colors…'**
  String get readingTheCoverColors;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:784
  ///
  /// In en, this message translates to:
  /// **'Ready to remove {count, plural, =1{{count} song} other{{count} songs}} — keeping {kept} in total.'**
  String readyToRemoveSongKeepingIn(int count, Object kept);

  /// lib/features/recap/screens/replay_studio_screen.dart:245
  ///
  /// In en, this message translates to:
  /// **'Recap saved as {format}'**
  String recapSavedAs(Object format);

  /// lib/features/menu/screens/menu_screen.dart:1421
  ///
  /// In en, this message translates to:
  /// **'{arg1} recent picks on hand'**
  String recentPicksOnHand(Object arg1);

  /// lib/features/menu/screens/menu_screen.dart:1428
  ///
  /// In en, this message translates to:
  /// **'Recently Added'**
  String get recentlyAdded;

  /// lib/features/menu/screens/menu_screen.dart:1776
  ///
  /// In en, this message translates to:
  /// **'Recently added tracks waiting for more play time.'**
  String get recentlyAddedTracksWaitingForMore;

  /// lib/features/menu/screens/menu_screen.dart:931
  ///
  /// In en, this message translates to:
  /// **'Recently Played'**
  String get recentlyPlayed;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:1515
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get recommended;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:1213
  ///
  /// In en, this message translates to:
  /// **'Recommended only'**
  String get recommendedOnly;

  /// lib/widgets/uac2/uac2_connection_manager.dart:160
  ///
  /// In en, this message translates to:
  /// **'Reconnect Attempts'**
  String get reconnectAttempts;

  /// lib/widgets/uac2/uac2_connection_manager.dart:205
  ///
  /// In en, this message translates to:
  /// **'Reconnect Now'**
  String get reconnectNow;

  /// lib/features/settings/screens/app_info_settings_screen.dart:614
  ///
  /// In en, this message translates to:
  /// **'Reconnect to the internet to scan for updates'**
  String get reconnectToTheInternetToScan;

  /// lib/features/settings/screens/app_info_settings_screen.dart:159
  ///
  /// In en, this message translates to:
  /// **'Reconnect to Wi-Fi or mobile data so Flick can scan again'**
  String get reconnectToWiFiOrMobile;

  /// lib/widgets/uac2/uac2_connection_manager.dart:72
  ///
  /// In en, this message translates to:
  /// **'Reconnection failed'**
  String get reconnectionFailed;

  /// lib/widgets/uac2/uac2_connection_manager.dart:72
  ///
  /// In en, this message translates to:
  /// **'Reconnection successful'**
  String get reconnectionSuccessful;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:869
  ///
  /// In en, this message translates to:
  /// **'Recorded'**
  String get recorded;

  /// lib/features/albums/screens/album_detail_screen.dart:365
  ///
  /// In en, this message translates to:
  /// **'Refresh Apple Music'**
  String get refreshAppleMusic;

  /// lib/features/settings/screens/uac2_settings_screen.dart:443
  ///
  /// In en, this message translates to:
  /// **'Refresh Devices'**
  String get refreshDevices;

  /// lib/widgets/uac2/uac2_device_selector.dart:179
  ///
  /// In en, this message translates to:
  /// **'Refresh devices'**
  String get refreshDevices2;

  /// lib/features/settings/screens/casting_settings_screen.dart:257
  ///
  /// In en, this message translates to:
  /// **'Refresh outputs'**
  String get refreshOutputs;

  /// lib/features/settings/screens/interface_settings_screen.dart:206
  ///
  /// In en, this message translates to:
  /// **'Refresh Rate'**
  String get refreshRate;

  /// lib/features/albums/screens/album_detail_screen.dart:402
  ///
  /// In en, this message translates to:
  /// **'Refreshing Apple Music data'**
  String get refreshingAppleMusicData;

  /// lib/features/settings/screens/uac2_settings_screen.dart:704
  ///
  /// In en, this message translates to:
  /// **'Registered, not claimed'**
  String get registeredNotClaimed;

  /// lib/features/menu/screens/restarting_screen.dart:12
  ///
  /// In en, this message translates to:
  /// **'Reinitializing playback…'**
  String get reinitializingPlayback;

  /// lib/features/settings/screens/equalizer_screen.dart:3358
  ///
  /// In en, this message translates to:
  /// **'Release'**
  String get release;

  /// lib/features/queue/screens/queue_screen.dart:847
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:927
  ///
  /// In en, this message translates to:
  /// **'Remove all'**
  String get removeAll;

  /// lib/features/settings/screens/library_settings_screen.dart:428
  ///
  /// In en, this message translates to:
  /// **'Remove All Songs?'**
  String get removeAllSongs;

  /// lib/features/settings/screens/library_settings_screen.dart:2183
  ///
  /// In en, this message translates to:
  /// **'Remove All Songs'**
  String get removeAllSongs2;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:924
  ///
  /// In en, this message translates to:
  /// **'Remove all with best picks?'**
  String get removeAllWithBestPicks;

  /// lib/features/settings/screens/library_settings_screen.dart:838
  ///
  /// In en, this message translates to:
  /// **'Remove \"{arg1}\" and all of its songs from your library? Files on disk are not deleted.'**
  String removeAndAllOfItsSongs(Object arg1);

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:357
  ///
  /// In en, this message translates to:
  /// **'Remove Custom Art'**
  String get removeCustomArt;

  /// lib/features/playlists/screens/playlists_screen.dart:651
  ///
  /// In en, this message translates to:
  /// **'Remove cover'**
  String get removeCover;

  /// lib/features/settings/screens/library_settings_screen.dart:2147
  ///
  /// In en, this message translates to:
  /// **'Remove Duplicates'**
  String get removeDuplicates;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:876
  ///
  /// In en, this message translates to:
  /// **'Remove {toRemove} duplicates?'**
  String removeDuplicates2(Object toRemove);

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:813
  ///
  /// In en, this message translates to:
  /// **'Remove {toRemove} duplicates'**
  String removeDuplicates3(Object toRemove);

  /// lib/features/settings/screens/library_settings_screen.dart:836
  ///
  /// In en, this message translates to:
  /// **'Remove Folder?'**
  String get removeFolder;

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:88
  ///
  /// In en, this message translates to:
  /// **'Remove from Favorites'**
  String get removeFromFavorites;

  /// lib/widgets/common/detail_header.dart:257
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFromFavorites2;

  /// lib/features/songs/screens/songs_screen.dart:1639
  ///
  /// In en, this message translates to:
  /// **'Remove from Library'**
  String get removeFromLibrary;

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:78
  ///
  /// In en, this message translates to:
  /// **'Remove from Playlist'**
  String get removeFromPlaylist;

  /// lib/features/queue/screens/queue_screen.dart:371
  ///
  /// In en, this message translates to:
  /// **'Remove selected'**
  String get removeSelected;

  /// lib/features/settings/screens/network_server_edit_screen.dart:327
  ///
  /// In en, this message translates to:
  /// **'Remove server?'**
  String get removeServer;

  /// lib/features/settings/screens/network_server_edit_screen.dart:520
  ///
  /// In en, this message translates to:
  /// **'Remove server'**
  String get removeServer2;

  /// lib/features/songs/screens/songs_screen.dart:1629
  ///
  /// In en, this message translates to:
  /// **'Remove the database entries or delete the files from your device. This cannot be undone.'**
  String get removeTheDatabaseEntriesOrDelete;

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:736
  ///
  /// In en, this message translates to:
  /// **'Remove the database entry or delete the file from your device. This cannot be undone.'**
  String get removeTheDatabaseEntryOrDelete;

  /// lib/features/songs/screens/songs_screen.dart:1630
  ///
  /// In en, this message translates to:
  /// **'Remove these songs from your library. The files on your device will not be affected.'**
  String get removeTheseSongsFromYourLibrary;

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:737
  ///
  /// In en, this message translates to:
  /// **'Remove this song from your library. The file on your device will not be affected.'**
  String get removeThisSongFromYourLibrary;

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:193
  ///
  /// In en, this message translates to:
  /// **'Removed custom album art for \"{arg1}\".'**
  String removedCustomAlbumArtFor(Object arg1);

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:194
  ///
  /// In en, this message translates to:
  /// **'Removed custom album art for \"{arg1}\".'**
  String removedCustomAlbumArtFor2(Object arg1);

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:901
  ///
  /// In en, this message translates to:
  /// **'Removed {arg1} duplicates — kept {arg2}.'**
  String removedDuplicatesKept(Object arg1, Object arg2);

  /// lib/features/favorites/screens/favorites_screen.dart:61
  ///
  /// In en, this message translates to:
  /// **'Removed \"{arg1}\" from favorites'**
  String removedFromFavorites(Object arg1);

  /// lib/features/favorites/screens/favorites_screen.dart:126
  ///
  /// In en, this message translates to:
  /// **'Removed {arg1} from favorites'**
  String removedFromFavorites2(Object arg1);

  /// lib/features/player/widgets/player_action_button_row.dart:487
  ///
  /// In en, this message translates to:
  /// **'Removed from favorites'**
  String get removedFromFavorites3;

  /// lib/features/songs/widgets/song_actions_bottom_sheet.dart:830
  ///
  /// In en, this message translates to:
  /// **'Removed \"{arg1}\" from library'**
  String removedFromLibrary(Object arg1);

  /// lib/features/albums/screens/album_detail_screen.dart:299
  ///
  /// In en, this message translates to:
  /// **'Removed {arg1} songs from favorites'**
  String removedSongsFromFavorites(Object arg1);

  /// lib/features/songs/screens/songs_screen.dart:1715
  ///
  /// In en, this message translates to:
  /// **'Removed {arg1} songs from library'**
  String removedSongsFromLibrary(Object arg1);

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:813
  ///
  /// In en, this message translates to:
  /// **'Removing…'**
  String get removing;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:783
  ///
  /// In en, this message translates to:
  /// **'Removing duplicates…'**
  String get removingDuplicates;

  /// lib/features/settings/screens/equalizer_screen.dart:1082
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// lib/features/settings/screens/equalizer_screen.dart:437
  ///
  /// In en, this message translates to:
  /// **'Rename Preset'**
  String get renamePreset;

  /// lib/features/player/widgets/player_controls.dart:218
  ///
  /// In en, this message translates to:
  /// **'Repeat: {arg1}'**
  String repeat(Object arg1);

  /// lib/features/player/widgets/loop_mode_sheet.dart:16
  ///
  /// In en, this message translates to:
  /// **'Repeat Mode'**
  String get repeatMode;

  /// lib/features/menu/screens/menu_screen.dart:1756
  ///
  /// In en, this message translates to:
  /// **'Repeat Rewind'**
  String get repeatRewind;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:368
  ///
  /// In en, this message translates to:
  /// **'Replace the album name with a bit-perfect capsule while bit-perfect output is active'**
  String get replaceAlbumNameWithAVerified;

  /// lib/features/recap/widgets/replay_poster.dart:15
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get replay;

  /// lib/features/recap/screens/listening_recap_screen.dart:248
  ///
  /// In en, this message translates to:
  /// **'Replay couldn’t load.'**
  String get replayCouldnTLoad;

  /// lib/features/recap/screens/replay_studio_screen.dart:304
  ///
  /// In en, this message translates to:
  /// **'Replay Studio'**
  String get replayStudio;

  /// lib/features/settings/screens/app_info_settings_screen.dart:680
  ///
  /// In en, this message translates to:
  /// **'Replay the tutorial and feature guide'**
  String get replayTheTutorialAndFeatureGuide;

  /// lib/features/settings/screens/audio_settings_screen.dart:184
  ///
  /// In en, this message translates to:
  /// **'ReplayGain'**
  String get replaygain;

  /// lib/features/settings/screens/library_settings_screen.dart:812
  ///
  /// In en, this message translates to:
  /// **'ReplayGain Scan'**
  String get replaygainScan;

  /// lib/features/settings/screens/uac2_settings_screen.dart:676
  ///
  /// In en, this message translates to:
  /// **'Reported Output Rate'**
  String get reportedOutputRate;

  /// lib/features/settings/screens/uac2_settings_screen.dart:667
  ///
  /// In en, this message translates to:
  /// **'Requested Output Rate'**
  String get requestedOutputRate;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:237
  ///
  /// In en, this message translates to:
  /// **'Required to detect devices, codecs, and battery levels'**
  String get requiredToDetectDevicesCodecsAnd;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:669
  ///
  /// In en, this message translates to:
  /// **'Resampler'**
  String get resampler;

  /// lib/features/settings/screens/library_settings_screen.dart:693
  ///
  /// In en, this message translates to:
  /// **'Rescan Library'**
  String get rescanLibrary;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:339
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:207
  ///
  /// In en, this message translates to:
  /// **'Reset artwork'**
  String get resetArtwork;

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:208
  ///
  /// In en, this message translates to:
  /// **'Re-detect artwork from this album\'s files? Auto-detected covers are replaced with artwork read from the files; custom artwork is kept.'**
  String get resetArtworkDescription;

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:231
  ///
  /// In en, this message translates to:
  /// **'Reset artwork for \"{arg1}\".'**
  String resetArtworkFor(Object arg1);

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:232
  ///
  /// In en, this message translates to:
  /// **'Reset artwork for \"{arg1}\".'**
  String resetArtworkFor2(Object arg1);

  /// lib/features/recap/screens/replay_studio_screen.dart:314
  ///
  /// In en, this message translates to:
  /// **'Reset card design'**
  String get resetCardDesign;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:512
  ///
  /// In en, this message translates to:
  /// **'Reset Declined USB DACs'**
  String get resetDeclinedUsbDacs;

  /// lib/features/settings/screens/equalizer_screen.dart:3285
  ///
  /// In en, this message translates to:
  /// **'Reset Dynamics'**
  String get resetDynamics;

  /// lib/features/settings/screens/equalizer_screen.dart:3534
  ///
  /// In en, this message translates to:
  /// **'Reset FX'**
  String get resetFx;

  /// lib/features/settings/widgets/mini_player_customization.dart:279
  ///
  /// In en, this message translates to:
  /// **'Reset Mini Player to Defaults'**
  String get resetMiniPlayerToDefaults;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:283
  ///
  /// In en, this message translates to:
  /// **'Reset Navigation to Defaults'**
  String get resetNavigationToDefaults;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:557
  ///
  /// In en, this message translates to:
  /// **'Reset Preferences'**
  String get resetPreferences;

  /// lib/features/settings/screens/interface_settings_screen.dart:20
  ///
  /// In en, this message translates to:
  /// **'Reset streak data?'**
  String get resetStreakData;

  /// lib/features/settings/screens/interface_settings_screen.dart:173
  ///
  /// In en, this message translates to:
  /// **'Reset Streak Data'**
  String get resetStreakData2;

  /// lib/features/settings/screens/equalizer_screen.dart:2746
  ///
  /// In en, this message translates to:
  /// **'Reset to 0 dB'**
  String get resetTo0Db;

  /// lib/features/settings/screens/orbit_settings_screen.dart:199
  ///
  /// In en, this message translates to:
  /// **'Reset to Defaults'**
  String get resetToDefaults;

  /// Explains what 100 percent means in the adaptive player layout editor.
  ///
  /// In en, this message translates to:
  /// **'100% is the recommended size for your screen.'**
  String get adaptivePlayerLayoutSizeHint;

  /// lib/features/player/widgets/player_layout_profile_editor.dart
  ///
  /// In en, this message translates to:
  /// **'Restore the recommended sizes and positions for your screen in both player modes and orientations. This removes your custom layout adjustments.'**
  String get resetAllPlayerLayoutsDescription;

  /// lib/features/settings/screens/player_layout_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Player layouts reset to defaults'**
  String get playerLayoutsReset;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:560
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get resolution;

  /// lib/providers/equalizer_provider.dart:70
  ///
  /// In en, this message translates to:
  /// **'Resonance'**
  String get resonance;

  /// lib/widgets/common/engine_restart_notice.dart:88
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get restart;

  /// lib/widgets/common/engine_restart_notice.dart:46
  ///
  /// In en, this message translates to:
  /// **'Restart required'**
  String get restartRequired;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:989
  ///
  /// In en, this message translates to:
  /// **'Restart the app to apply playback changes.'**
  String get restartTheAppToApplyPlayback;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1000
  ///
  /// In en, this message translates to:
  /// **'Restart your device to apply output format changes.'**
  String get restartYourDeviceToApplyOutput;

  /// lib/features/menu/screens/restarting_screen.dart:126
  ///
  /// In en, this message translates to:
  /// **'Restarting Flick'**
  String get restartingFlick;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Restore the selected progress bar style to its default size.'**
  String get restoreDefaultProgressBarSize;

  /// Subtitle for resetting only the selected orbit profile.
  ///
  /// In en, this message translates to:
  /// **'Restore this profile\'s original orbit layout'**
  String get restoreThisProfilesOrbitLayout;

  /// lib/features/artists/screens/artists_screen.dart:510
  ///
  /// In en, this message translates to:
  /// **'Results ({arg1})'**
  String results(Object arg1);

  /// lib/features/menu/screens/menu_screen.dart:1315
  ///
  /// In en, this message translates to:
  /// **'Resume a familiar favorite or shuffle one of the mixes made from your listening.'**
  String get resumeAFamiliarFavoriteOrShuffle;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:271
  ///
  /// In en, this message translates to:
  /// **'Resume on Reconnect'**
  String get resumeOnReconnect;

  /// lib/features/recap/screens/replay_studio_screen.dart:605
  ///
  /// In en, this message translates to:
  /// **'Retake photo'**
  String get retakePhoto;

  /// lib/models/song.dart:358
  ///
  /// In en, this message translates to:
  /// **'Retro Future'**
  String get retroFuture;

  /// lib/features/songs/screens/songs_screen.dart:1838
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:545
  ///
  /// In en, this message translates to:
  /// **'Review before you clean'**
  String get reviewBeforeYouClean;

  /// lib/features/settings/screens/lyrics_settings_screen.dart:80
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get right;

  /// lib/features/player/widgets/player_layout_sheet.dart:373
  ///
  /// In en, this message translates to:
  /// **'Right (bottom)'**
  String get rightBottom;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:460
  ///
  /// In en, this message translates to:
  /// **'Right (Bottom) Button'**
  String get rightBottomButton;

  /// lib/features/player/widgets/player_layout_sheet.dart:361
  ///
  /// In en, this message translates to:
  /// **'Right (top)'**
  String get rightTop;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:435
  ///
  /// In en, this message translates to:
  /// **'Right (Top) Button'**
  String get rightTopButton;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1078
  ///
  /// In en, this message translates to:
  /// **'Rip Source'**
  String get ripSource;

  /// lib/services/sources/upnp_service.dart:239
  ///
  /// In en, this message translates to:
  /// **'Root'**
  String get root;

  /// lib/features/player/widgets/album_art_box.dart:704
  ///
  /// In en, this message translates to:
  /// **'rotation seek'**
  String get rotationSeek;

  /// lib/models/player_screen_mode.dart:28
  ///
  /// In en, this message translates to:
  /// **'Rounded album art card with a blurred album-art background.'**
  String get roundedAlbumArtCardWithA;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:654
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get route;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:419
  ///
  /// In en, this message translates to:
  /// **'Routes Bluetooth through Flick\'s High Quality Engine (hi-res)'**
  String get routesBluetoothThroughTheHiRes;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:434
  ///
  /// In en, this message translates to:
  /// **'Routes Bluetooth through Flick\'s High Quality Engine'**
  String get routesBluetoothThroughTheRustEngine;

  /// lib/features/settings/screens/app_info_settings_screen.dart:612
  ///
  /// In en, this message translates to:
  /// **'Run another Play Store update scan right now'**
  String get runAnotherPlayStoreUpdateScan;

  /// lib/features/settings/screens/app_info_settings_screen.dart:613
  ///
  /// In en, this message translates to:
  /// **'Run another update scan right now'**
  String get runAnotherUpdateScanRightNow;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:794
  ///
  /// In en, this message translates to:
  /// **'Flick\'s High Quality Engine'**
  String get rustViaOboe;

  /// lib/models/audio_engine_type.dart:39
  ///
  /// In en, this message translates to:
  /// **'Flick\'s High Quality Engine (high-res)'**
  String get rustViaOboeHighRes;

  /// lib/features/player/widgets/lyrics_word_timeline.dart:192
  ///
  /// In en, this message translates to:
  /// **'{arg1}s'**
  String s(Object arg1);

  /// lib/features/settings/screens/audio_settings_screen.dart:734
  ///
  /// In en, this message translates to:
  /// **'{arg1} s'**
  String s2(Object arg1);

  /// lib/widgets/uac2/uac2_hotplug_monitor.dart:103
  ///
  /// In en, this message translates to:
  /// **'{arg1}s ago'**
  String sAgo(Object arg1);

  /// lib/features/settings/screens/audio_settings_screen.dart:248
  ///
  /// In en, this message translates to:
  /// **'S-Curve'**
  String get sCurve;

  /// lib/features/settings/screens/network_server_edit_screen.dart:90
  ///
  /// In en, this message translates to:
  /// **'Samba · Windows share'**
  String get sambaWindowsShareTransportPending;

  /// lib/features/settings/widgets/mini_player_customization.dart:370
  ///
  /// In en, this message translates to:
  /// **'Sample artist'**
  String get sampleArtist;

  /// lib/features/player/widgets/player_layout_sheet.dart:874
  ///
  /// In en, this message translates to:
  /// **'Sample preview'**
  String get samplePreview;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:370
  ///
  /// In en, this message translates to:
  /// **'Sample rate'**
  String get sampleRate;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1319
  ///
  /// In en, this message translates to:
  /// **'Sample Rate'**
  String get sampleRate2;

  /// lib/features/settings/screens/uac2_settings_screen.dart:560
  ///
  /// In en, this message translates to:
  /// **'Sample Rates'**
  String get sampleRates;

  /// lib/features/settings/widgets/mini_player_customization.dart:388
  ///
  /// In en, this message translates to:
  /// **'Sample song · preview only'**
  String get sampleSongPreviewOnly;

  /// lib/widgets/alac_conversion_indicator.dart:144
  ///
  /// In en, this message translates to:
  /// **'Samples'**
  String get samples;

  /// lib/features/player/widgets/share/share_bottom_sheet.dart:299
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// lib/features/settings/screens/logs_screen.dart:325
  ///
  /// In en, this message translates to:
  /// **'Save as text'**
  String get saveAsText;

  /// lib/features/songs/screens/metadata_editor_screen.dart:545
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:656
  ///
  /// In en, this message translates to:
  /// **'Save & Connect'**
  String get saveConnect;

  /// lib/features/player/screens/lyrics_sync_screen.dart:2040
  ///
  /// In en, this message translates to:
  /// **'Save creates an `.lrc` file. If some lines are not stamped yet, Flick fills their times automatically so the file stays usable. Lines with fully stamped words export with per-word karaoke timing.'**
  String get saveCreatesAnLrcFileIf;

  /// lib/features/settings/screens/equalizer_screen.dart:737
  ///
  /// In en, this message translates to:
  /// **'Save current as preset'**
  String get saveCurrentAsPreset;

  /// lib/features/recap/screens/listening_recap_screen.dart:221
  ///
  /// In en, this message translates to:
  /// **'Save / customize Replay'**
  String get saveCustomizeReplay;

  /// lib/features/player/screens/lyrics_sync_screen.dart:503
  ///
  /// In en, this message translates to:
  /// **'Save in Flick'**
  String get saveInFlick;

  /// lib/features/settings/screens/logs_screen.dart:207
  ///
  /// In en, this message translates to:
  /// **'Save logs'**
  String get saveLogs;

  /// lib/features/player/screens/lyrics_sync_screen.dart:490
  ///
  /// In en, this message translates to:
  /// **'Save LRC File'**
  String get saveLrcFile;

  /// lib/features/player/screens/lyrics_sync_screen.dart:525
  ///
  /// In en, this message translates to:
  /// **'Save LRC file'**
  String get saveLrcFile2;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:1184
  ///
  /// In en, this message translates to:
  /// **'Save Lyrics'**
  String get saveLyrics;

  /// lib/features/recap/screens/replay_studio_screen.dart:756
  ///
  /// In en, this message translates to:
  /// **'Save PNG'**
  String get savePng;

  /// lib/features/settings/screens/equalizer_screen.dart:437
  ///
  /// In en, this message translates to:
  /// **'Save Preset'**
  String get savePreset;

  /// lib/features/settings/screens/equalizer_screen.dart:752
  ///
  /// In en, this message translates to:
  /// **'Save the current EQ as JSON or TXT'**
  String get saveTheCurrentEqAsJson;

  /// lib/features/settings/screens/logs_screen.dart:217
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// lib/features/recap/screens/replay_studio_screen.dart:755
  ///
  /// In en, this message translates to:
  /// **'Saved · again'**
  String get savedAgain;

  /// lib/features/songs/screens/metadata_editor_screen.dart:187
  ///
  /// In en, this message translates to:
  /// **'Saved and verified'**
  String get savedAndVerified;

  /// lib/features/menu/screens/menu_screen.dart:1449
  ///
  /// In en, this message translates to:
  /// **'{playlistCount} saved collections'**
  String savedCollections(Object playlistCount);

  /// lib/features/player/screens/lyrics_sync_screen.dart:557
  ///
  /// In en, this message translates to:
  /// **'Saved lyrics and linked them to this song.'**
  String get savedLyricsAndLinkedThemTo;

  /// lib/features/player/screens/lyrics_sync_screen.dart:556
  ///
  /// In en, this message translates to:
  /// **'Saved lyrics beside the song as an `.lrc` file.'**
  String get savedLyricsBesideTheSongAs;

  /// lib/features/player/screens/lyrics_sync_screen.dart:554
  ///
  /// In en, this message translates to:
  /// **'Saved lyrics to the chosen location.'**
  String get savedLyricsToTheChosenLocation;

  /// lib/features/menu/screens/menu_screen.dart:975
  ///
  /// In en, this message translates to:
  /// **'Saved playlists and quick jumps into your library organization.'**
  String get savedPlaylistsAndQuickJumpsInto;

  /// lib/features/player/widgets/share/share_bottom_sheet.dart:163
  ///
  /// In en, this message translates to:
  /// **'Saved to gallery'**
  String get savedToGallery;

  /// lib/features/settings/screens/logs_screen.dart:218
  ///
  /// In en, this message translates to:
  /// **'Saved to:\n{path}\n\nShare it now?'**
  String savedToNNNshareIt(Object path);

  /// lib/features/recap/screens/replay_studio_screen.dart:244
  ///
  /// In en, this message translates to:
  /// **'{arg1} saved to your gallery'**
  String savedToYourGallery(Object arg1);

  /// lib/features/songs/screens/metadata_editor_screen.dart:195
  ///
  /// In en, this message translates to:
  /// **'Saved (verification pending)'**
  String get savedVerificationPending;

  /// lib/features/player/screens/lyrics_sync_screen.dart:791
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get saving;

  /// lib/features/settings/screens/lyrics_settings_screen.dart:20
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get saving2;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Saving recap images is currently supported on Android only.'**
  String get savingRecapAndroidOnly;

  /// lib/features/settings/screens/orbit_settings_screen.dart:114
  ///
  /// In en, this message translates to:
  /// **'Scale of the centered, focused song card'**
  String get scaleOfTheCenteredFocusedSong;

  /// lib/features/settings/screens/widget_settings_screen.dart:236
  ///
  /// In en, this message translates to:
  /// **'Scales with widget size automatically'**
  String get scalesWithWidgetSizeAutomatically;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:285
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get scanAgain;

  /// Actionable scan error when folder permission was lost
  ///
  /// In en, this message translates to:
  /// **'Flick lost access to this folder. Grant folder access again or reselect the folder, then retry.'**
  String get scanIssuePermission;

  /// Actionable scan error when storage is disconnected or out of space
  ///
  /// In en, this message translates to:
  /// **'Storage is unavailable or full. Reconnect the storage, check free space, then retry.'**
  String get scanIssueStorage;

  /// Actionable scan error when storage became unreadable mid-scan
  ///
  /// In en, this message translates to:
  /// **'The scan could not finish completely, so existing songs were kept. Retry when the storage is readable.'**
  String get scanIssueIncomplete;

  /// Progressive count of playable tracks found so far
  ///
  /// In en, this message translates to:
  /// **'{count} tracks available'**
  String scanTracksAvailable(int count);

  /// Progressive track count while optional artwork and metadata continue
  ///
  /// In en, this message translates to:
  /// **'{count} tracks available · finishing optional details'**
  String scanTracksAvailableEnriching(int count);

  /// Shown when foreground scanning finishes and optional enrichment continues
  ///
  /// In en, this message translates to:
  /// **'Tracks are ready to browse and play. Artwork and metadata continue in the background.'**
  String get scanReadyDetailsContinue;

  /// Recovery prompt shown after an interrupted library scan
  ///
  /// In en, this message translates to:
  /// **'An earlier scan was interrupted. Resume to continue safely; songs already found remain available.'**
  String get scanResumePrompt;

  /// No description provided for @scanProgressiveUpdates.
  ///
  /// In en, this message translates to:
  /// **'Progressive scan results'**
  String get scanProgressiveUpdates;

  /// No description provided for @scanProgressiveUpdatesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show tracks as soon as they are available and let artwork and metadata finish in the background. Turn off to wait for artwork before the scan finishes.'**
  String get scanProgressiveUpdatesSubtitle;

  /// Action label to resume an interrupted library scan
  ///
  /// In en, this message translates to:
  /// **'Resume scan'**
  String get scanResume;

  /// lib/features/settings/screens/library_settings_screen.dart:1299
  ///
  /// In en, this message translates to:
  /// **'Scan Complete'**
  String get scanComplete;

  /// lib/features/settings/screens/library_settings_screen.dart:556
  ///
  /// In en, this message translates to:
  /// **'Scan failed. Please try again.'**
  String get scanFailedPleaseTryAgain;

  /// lib/services/music_folder_service.dart:282
  ///
  /// In en, this message translates to:
  /// **'SAF scan session is closed'**
  String get safScanSessionClosed;

  /// lib/services/music_folder_service.dart:301
  ///
  /// In en, this message translates to:
  /// **'MediaStore scan session is closed'**
  String get mediaStoreScanSessionClosed;

  /// lib/services/music_folder_service.dart:797
  ///
  /// In en, this message translates to:
  /// **'Failed to start SAF scan: no session returned'**
  String get safScanStartNoSession;

  /// lib/services/music_folder_service.dart:850
  ///
  /// In en, this message translates to:
  /// **'Failed to start MediaStore scan: no session returned'**
  String get mediaStoreScanStartNoSession;

  /// lib/features/settings/screens/casting_settings_screen.dart:75
  ///
  /// In en, this message translates to:
  /// **'Scan for devices'**
  String get scanForDevices;

  /// lib/widgets/common/floating_scan_progress.dart:489
  ///
  /// In en, this message translates to:
  /// **'Scan progress'**
  String get scanProgress;

  /// lib/features/settings/screens/library_settings_screen.dart:2139
  ///
  /// In en, this message translates to:
  /// **'Scan ReplayGain'**
  String get scanReplaygain;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:142
  ///
  /// In en, this message translates to:
  /// **'Scanning for duplicates…'**
  String get scanningForDuplicates;

  /// lib/features/settings/screens/library_settings_screen.dart:1775
  ///
  /// In en, this message translates to:
  /// **'Scanning Settings'**
  String get scanningSettings;

  /// lib/features/settings/screens/library_settings_screen.dart:1640
  ///
  /// In en, this message translates to:
  /// **'Scanning... {count} songs found'**
  String scanningSongsFound(Object count);

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:390
  ///
  /// In en, this message translates to:
  /// **'Scanning your library…'**
  String get scanningYourLibrary;

  /// lib/features/settings/widgets/mini_player_customization.dart:248
  ///
  /// In en, this message translates to:
  /// **'Scroll'**
  String get scroll;

  /// lib/features/songs/screens/songs_screen.dart:3163
  ///
  /// In en, this message translates to:
  /// **'Scroll for more'**
  String get scrollForMore;

  /// lib/features/settings/widgets/mini_player_customization.dart:250
  ///
  /// In en, this message translates to:
  /// **'Scrolling pauses when reduced motion is enabled'**
  String get scrollingPausesWhenReducedMotionIs;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:275
  ///
  /// In en, this message translates to:
  /// **'Seamless transition between tracks'**
  String get seamlessTransitionBetweenTracks;

  /// lib/providers/tutorial_provider.dart:21
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// lib/features/albums/widgets/identify_album_sheet.dart:241
  ///
  /// In en, this message translates to:
  /// **'Search Again'**
  String get searchAgain;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:618
  ///
  /// In en, this message translates to:
  /// **'Search artist + title...'**
  String get searchArtistTitle;

  /// lib/features/artists/screens/artists_screen.dart:297
  ///
  /// In en, this message translates to:
  /// **'Search artists...'**
  String get searchArtists;

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:479
  ///
  /// In en, this message translates to:
  /// **'Search failed'**
  String get searchFailed;

  /// lib/features/search/screens/search_screen.dart:220
  ///
  /// In en, this message translates to:
  /// **'Search failed: {e}'**
  String searchFailed2(Object e);

  /// lib/features/settings/screens/widgets/autoeq_search_sheet.dart:233
  ///
  /// In en, this message translates to:
  /// **'Search headphones…'**
  String get searchHeadphones;

  /// lib/features/settings/screens/widgets/autoeq_search_sheet.dart:233
  ///
  /// In en, this message translates to:
  /// **'Search {count, plural, =1{{count} model} other{{count} models}}…'**
  String searchModelCount(int count);

  /// lib/features/player/widgets/inline_lyrics_panel.dart:219
  ///
  /// In en, this message translates to:
  /// **'Search Online'**
  String get searchOnline;

  /// lib/features/settings/screens/widgets/autoeq_search_sheet.dart:414
  ///
  /// In en, this message translates to:
  /// **'Search online'**
  String get searchOnline2;

  /// lib/features/player/widgets/inline_lyrics_panel.dart:424
  ///
  /// In en, this message translates to:
  /// **'Search online, create your own synced lyrics, or import an existing file.'**
  String get searchOnlineCreateYourOwnSynced;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:277
  ///
  /// In en, this message translates to:
  /// **'Search Online Lyrics'**
  String get searchOnlineLyrics;

  /// lib/features/settings/screens/interface_settings_screen.dart:247
  ///
  /// In en, this message translates to:
  /// **'Search Playback'**
  String get searchPlayback;

  /// lib/features/settings/screens/interface_settings_screen.dart:252
  ///
  /// In en, this message translates to:
  /// **'Search Results'**
  String get searchResults;

  /// lib/features/songs/screens/songs_screen.dart:206
  ///
  /// In en, this message translates to:
  /// **'Search songs, artists...'**
  String get searchSongsArtists;

  /// lib/features/search/screens/search_screen.dart:138
  ///
  /// In en, this message translates to:
  /// **'Search songs, artists, albums...'**
  String get searchSongsArtistsAlbums;

  /// lib/features/manual/screens/manual_screen.dart:198
  ///
  /// In en, this message translates to:
  /// **'Search the manual...'**
  String get searchTheManual;

  /// Search field on the main settings page
  ///
  /// In en, this message translates to:
  /// **'Search settings…'**
  String get searchSettings;

  /// lib/features/search/screens/search_screen.dart:240
  ///
  /// In en, this message translates to:
  /// **'Search your library'**
  String get searchYourLibrary;

  /// lib/features/settings/screens/casting_settings_screen.dart:75
  ///
  /// In en, this message translates to:
  /// **'Searching…'**
  String get searching;

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:469
  ///
  /// In en, this message translates to:
  /// **'Searching online'**
  String get searchingOnline;

  /// lib/features/settings/screens/casting_settings_screen.dart:205
  ///
  /// In en, this message translates to:
  /// **'Searching the local network…'**
  String get searchingTheLocalNetwork;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:93
  ///
  /// In en, this message translates to:
  /// **'Seconds of inactivity before collapsing'**
  String get secondsOfInactivityBeforeCollapsing;

  /// lib/features/menu/screens/menu_screen.dart:939
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// lib/features/search/screens/search_screen.dart:371
  ///
  /// In en, this message translates to:
  /// **'See all {count}'**
  String seeAll2(Object count);

  /// lib/features/settings/screens/app_info_settings_screen.dart:624
  ///
  /// In en, this message translates to:
  /// **'See what is new in this update'**
  String get seeWhatIsNewInThis;

  /// lib/features/favorites/screens/favorites_screen.dart:182
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get select;

  /// lib/features/settings/screens/library_settings_screen.dart:2118
  ///
  /// In en, this message translates to:
  /// **'Select a folder to scan'**
  String get selectAFolderToScan;

  /// lib/features/player/screens/lyrics_sync_screen.dart:694
  ///
  /// In en, this message translates to:
  /// **'1. Select a line and edit its timestamp directly, or use \"Use Current Time\".\n2. In the word timeline, drag a boundary to stretch or shrink the segment before it — edits snap to 10ms.\n3. Tap letters in the inspector to split a word into separately timed syllables (slow-then-fast pacing), then drag their boundaries.\n4. Drag the last boundary (or use Length ±) to retime the next line. Use Auto-fill to seed evenly spaced words.\n5. Use the shift controls to move all stamped lyrics together.\n6. Save to generate the final `.lrc` file.'**
  String get selectALineAndEdit;

  /// lib/features/albums/widgets/identify_album_sheet.dart:580
  ///
  /// In en, this message translates to:
  /// **'Select a release'**
  String get selectARelease;

  /// lib/features/favorites/screens/favorites_screen.dart:263
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get selectAll;

  /// lib/features/songs/screens/songs_screen.dart:1574
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll2;

  /// lib/widgets/uac2/uac2_device_selector.dart:58
  ///
  /// In en, this message translates to:
  /// **'Select Device'**
  String get selectDevice;

  /// lib/features/favorites/screens/favorites_screen.dart:252
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selected(Object count);

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Selected file is not a supported image.'**
  String get selectedFileIsNotASupported;

  /// lib/features/queue/screens/queue_screen.dart:349
  ///
  /// In en, this message translates to:
  /// **'{selected} selected of {count, plural, =1{{count} song} other{{count} songs}}'**
  String selectedOfSong(Object selected, int count);

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Selected playlist file is empty'**
  String get selectedPlaylistFileIsEmpty;

  /// lib/features/settings/screens/orbit_settings_screen.dart:113
  ///
  /// In en, this message translates to:
  /// **'Selected Size'**
  String get selectedSize;

  /// lib/features/milestone/screens/milestones_screen.dart:510
  ///
  /// In en, this message translates to:
  /// **'Sep'**
  String get sep;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:60
  ///
  /// In en, this message translates to:
  /// **'Separate from Nav Bar'**
  String get separateFromNavBar;

  /// lib/features/settings/widgets/mini_player_customization.dart:115
  ///
  /// In en, this message translates to:
  /// **'Separate the mini player to customize its width and gap. Your custom values are saved while joined.'**
  String get separateTheMiniPlayerToCustomize;

  /// lib/features/settings/screens/uac2_settings_screen.dart:482
  ///
  /// In en, this message translates to:
  /// **'Serial Number'**
  String get serialNumber;

  /// lib/features/playlists/screens/playlists_screen.dart:481
  ///
  /// In en, this message translates to:
  /// **'Server playlist sync failed: {e}'**
  String serverPlaylistSyncFailed(Object e);

  /// lib/features/settings/screens/network_server_edit_screen.dart:442
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get serverUrl;

  /// lib/features/settings/screens/network_server_edit_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Allow insecure HTTP'**
  String get allowInsecureHttp;

  /// lib/features/settings/screens/network_server_edit_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Credentials are sent unencrypted. Enable only for a trusted LAN server.'**
  String get allowInsecureHttpDescription;

  /// lib/features/settings/screens/network_server_edit_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Enter the password again for the new server URL or account.'**
  String get serverPasswordReentryRequired;

  /// lib/services/sources/network_endpoint_policy.dart
  ///
  /// In en, this message translates to:
  /// **'Remove the username or password from the server URL; use the username and password fields instead.'**
  String get serverUrlContainsCredentials;

  /// lib/services/sources/network_endpoint_policy.dart
  ///
  /// In en, this message translates to:
  /// **'Invalid server URL for {label}.'**
  String serverUrlInvalid(String label);

  /// lib/services/sources/network_endpoint_policy.dart
  ///
  /// In en, this message translates to:
  /// **'Unsupported URL scheme for {label}.'**
  String serverUrlUnsupportedScheme(String label);

  /// lib/services/sources/network_endpoint_policy.dart
  ///
  /// In en, this message translates to:
  /// **'This server uses unencrypted HTTP. Use an https:// URL, or enable \"Allow insecure HTTP\" for a trusted LAN server.'**
  String get serverRequiresHttps;

  /// lib/services/sources/network_credential_store.dart
  ///
  /// In en, this message translates to:
  /// **'Could not verify secure credential storage. Try again.'**
  String get credentialStorageVerifyFailed;

  /// lib/services/sources/network_credential_store.dart
  ///
  /// In en, this message translates to:
  /// **'Could not save credentials securely. Try again.'**
  String get credentialStorageSaveFailed;

  /// lib/services/sources/network_credential_store.dart
  ///
  /// In en, this message translates to:
  /// **'Stored credentials could not be decrypted on this device. Re-enter them in Settings > Network sources.'**
  String get credentialStorageDecryptFailed;

  /// lib/services/sources/network_credential_store.dart
  ///
  /// In en, this message translates to:
  /// **'Stored credentials are unreadable. Re-enter them in Settings > Network sources.'**
  String get credentialStorageUnreadable;

  /// lib/services/sources/network_credential_store.dart
  ///
  /// In en, this message translates to:
  /// **'The saved credentials belong to a different server or account. Re-enter the password for {label}.'**
  String credentialServerMismatch(String label);

  /// lib/services/sources/network_credential_store.dart
  ///
  /// In en, this message translates to:
  /// **'Credentials for {label} are missing. Re-enter them in Settings > Network sources.'**
  String credentialMissing(String label);

  /// lib/features/settings/screens/network_server_edit_screen.dart
  ///
  /// In en, this message translates to:
  /// **'This server changed while you were editing it. Reopen it and try again.'**
  String get credentialSaveConflict;

  /// lib/features/settings/screens/casting_settings_screen.dart:107
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get session;

  /// lib/features/player/widgets/song_actions_sheet.dart:220
  ///
  /// In en, this message translates to:
  /// **'Set Album Art'**
  String get setAlbumArt;

  /// lib/features/playlists/screens/playlists_screen.dart:608
  ///
  /// In en, this message translates to:
  /// **'Set cover'**
  String get setCover;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1589
  ///
  /// In en, this message translates to:
  /// **'Set to Now'**
  String get setToNow;

  /// lib/features/recap/screens/listening_recap_screen.dart:166
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// lib/features/settings/widgets/mini_player_customization.dart:216
  ///
  /// In en, this message translates to:
  /// **'Shadow'**
  String get shadow;

  /// lib/models/song.dart:340
  ///
  /// In en, this message translates to:
  /// **'Shadow Jazz'**
  String get shadowJazz;

  /// lib/features/player/widgets/player_action_button_row.dart:676
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// lib/features/player/widgets/share/share_bottom_sheet.dart:139
  ///
  /// In en, this message translates to:
  /// **'Share failed: {e}'**
  String shareFailed(Object e);

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:500
  ///
  /// In en, this message translates to:
  /// **'Shared Secret'**
  String get sharedSecret;

  /// lib/features/settings/screens/orbit_settings_screen.dart:159
  ///
  /// In en, this message translates to:
  /// **'Sharp (recommended)'**
  String get sharpRecommended;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:86
  ///
  /// In en, this message translates to:
  /// **'Show a system overlay mini-player over other apps'**
  String get showASystemOverlayMiniPlayer;

  /// lib/features/settings/widgets/mini_player_customization.dart:169
  ///
  /// In en, this message translates to:
  /// **'Show a thin playback progress line'**
  String get showAThinPlaybackProgressLine;

  /// lib/features/player/widgets/player_layout_sheet.dart:261
  ///
  /// In en, this message translates to:
  /// **'Show album'**
  String get showAlbum;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:329
  ///
  /// In en, this message translates to:
  /// **'Show Album'**
  String get showAlbum2;

  /// lib/models/song_tile_thumbnail_mode.dart:29
  ///
  /// In en, this message translates to:
  /// **'Show album artwork.'**
  String get showAlbumArtwork;

  /// lib/features/settings/screens/widget_settings_screen.dart:201
  ///
  /// In en, this message translates to:
  /// **'Show album artwork on the mini player'**
  String get showAlbumArtworkOnTheMini;

  /// lib/features/settings/widgets/apple_music_settings_tile.dart
  ///
  /// In en, this message translates to:
  /// **'Show Apple Music biographies, similar artists, top songs, album notes, and artist portraits.'**
  String get showAppleMusicBiographiesRecommendationsAnd;

  /// lib/features/player/widgets/player_layout_sheet.dart:256
  ///
  /// In en, this message translates to:
  /// **'Show artist'**
  String get showArtist;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:192
  ///
  /// In en, this message translates to:
  /// **'Show Artist'**
  String get showArtist2;

  /// lib/features/settings/screens/widget_settings_screen.dart:216
  ///
  /// In en, this message translates to:
  /// **'Show artist below song title'**
  String get showArtistBelowSongTitle;

  /// lib/features/player/widgets/player_layout_sheet.dart:266
  ///
  /// In en, this message translates to:
  /// **'Show file info'**
  String get showFileInfo;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:204
  ///
  /// In en, this message translates to:
  /// **'Show File Info'**
  String get showFileInfo2;

  /// lib/features/player/widgets/player_layout_sheet.dart:271
  ///
  /// In en, this message translates to:
  /// **'Show frame'**
  String get showFrame;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:354
  ///
  /// In en, this message translates to:
  /// **'Show Frame'**
  String get showFrame2;

  /// lib/features/settings/screens/orbit_settings_screen.dart:187
  ///
  /// In en, this message translates to:
  /// **'Show Glow'**
  String get showGlow;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:306
  ///
  /// In en, this message translates to:
  /// **'Show Labels'**
  String get showLabels;

  /// lib/features/search/screens/search_screen.dart:671
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get showLess;

  /// lib/features/player/widgets/player_action_button_row.dart:440
  ///
  /// In en, this message translates to:
  /// **'Show lyrics'**
  String get showLyrics;

  /// lib/features/songs/screens/songs_screen.dart:3180
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get showMore;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:181
  ///
  /// In en, this message translates to:
  /// **'Show more art by fading only the bottom of the header and lowering body content'**
  String get showMoreArtByFadingOnly;

  /// lib/features/settings/screens/settings_screen.dart:199
  ///
  /// In en, this message translates to:
  /// **'Show or hide home screen sections'**
  String get showOrHideHomeScreenSections;

  /// lib/features/settings/screens/orbit_settings_screen.dart:179
  ///
  /// In en, this message translates to:
  /// **'Show Orbit Path'**
  String get showOrbitPath;

  /// lib/features/artists/screens/artists_screen.dart:763
  ///
  /// In en, this message translates to:
  /// **'Show other artists on album pages'**
  String get showOtherArtistsOnAlbumPages;

  /// lib/features/settings/screens/network_server_edit_screen.dart:765
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:78
  ///
  /// In en, this message translates to:
  /// **'Show playlist previews on the home screen'**
  String get showPlaylistPreviewsOnTheHome;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:54
  ///
  /// In en, this message translates to:
  /// **'Show recently played artists on the home screen'**
  String get showRecentlyPlayedArtistsOnThe;

  /// lib/features/artists/screens/artists_screen.dart:753
  ///
  /// In en, this message translates to:
  /// **'Show related albums on album pages'**
  String get showRelatedAlbumsOnAlbumPages;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:42
  ///
  /// In en, this message translates to:
  /// **'Show smart mixes generated from your listening habits'**
  String get showSmartMixesGeneratedFromYour;

  /// lib/features/settings/widgets/mini_player_customization.dart:161
  ///
  /// In en, this message translates to:
  /// **'Show the artist below the song title'**
  String get showTheArtistBelowTheSong;

  /// lib/features/settings/screens/interface_settings_screen.dart:150
  ///
  /// In en, this message translates to:
  /// **'Show the \"at a glance\" summary on Artists/Albums'**
  String get showTheAtAGlanceSummary;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:102
  ///
  /// In en, this message translates to:
  /// **'Show the audio engine picker card on the home screen'**
  String get showTheAudioEnginePickerCard;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:29
  ///
  /// In en, this message translates to:
  /// **'Show the audio visualizer (off saves battery)'**
  String get showTheAudioVisualizerOffSaves;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:90
  ///
  /// In en, this message translates to:
  /// **'Show the browse chips for library sections on the home screen'**
  String get showTheBrowseChipsForLibrary;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:156
  ///
  /// In en, this message translates to:
  /// **'Show the floating mini-player pill on screens'**
  String get showTheFloatingMiniPlayerPill;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:30
  ///
  /// In en, this message translates to:
  /// **'Show the grid of shortcut cards on the home screen'**
  String get showTheGridOfShortcutCards;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:61
  ///
  /// In en, this message translates to:
  /// **'Show the mini player as its own bar above the buttons'**
  String get showTheMiniPlayerAsIts;

  /// lib/models/song_tile_thumbnail_mode.dart:33
  ///
  /// In en, this message translates to:
  /// **'Show the number over blurred art.'**
  String get showTheNumberOverBlurredArt;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:165
  ///
  /// In en, this message translates to:
  /// **'Show the {arg1} tab in the bottom bar'**
  String showTheTabInTheBottom(Object arg1);

  /// lib/models/song_tile_thumbnail_mode.dart:31
  ///
  /// In en, this message translates to:
  /// **'Show the track number.'**
  String get showTheTrackNumber;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:114
  ///
  /// In en, this message translates to:
  /// **'Show the USB volume bar on the home screen'**
  String get showTheUsbVolumeBarOn;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:126
  ///
  /// In en, this message translates to:
  /// **'Show the USB volume bar on the UAC2 settings screen'**
  String get showTheUsbVolumeBarOn2;

  /// lib/features/player/widgets/player_layout_sheet.dart:251
  ///
  /// In en, this message translates to:
  /// **'Show title'**
  String get showTitle;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:180
  ///
  /// In en, this message translates to:
  /// **'Show Title'**
  String get showTitle2;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:361
  ///
  /// In en, this message translates to:
  /// **'Show verbose audio diagnostics and engine/session trace logs.'**
  String get showVerboseAudioDiagnosticsAndEngine;

  /// lib/features/player/widgets/player_action_button_row.dart:551
  ///
  /// In en, this message translates to:
  /// **'Show visualizer'**
  String get showVisualizer;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:66
  ///
  /// In en, this message translates to:
  /// **'Show your recent listening history on the home screen'**
  String get showYourRecentListeningHistoryOn;

  /// lib/features/songs/screens/songs_screen.dart:3122
  ///
  /// In en, this message translates to:
  /// **'Showing all {totalCount} albums'**
  String showingAllAlbums(Object totalCount);

  /// lib/features/songs/screens/songs_screen.dart:3123
  ///
  /// In en, this message translates to:
  /// **'Showing {visibleCount} of {totalCount} albums'**
  String showingOfAlbums(Object visibleCount, Object totalCount);

  /// lib/features/recap/screens/listening_recap_screen.dart:386
  ///
  /// In en, this message translates to:
  /// **'Showing your last loaded Replay.'**
  String get showingYourLastLoadedReplay;

  /// lib/features/settings/widgets/mini_player_customization.dart:153
  ///
  /// In en, this message translates to:
  /// **'Shown when there is room beside the controls'**
  String get shownWhenThereIsRoomBeside;

  /// lib/widgets/common/detail_header.dart:267
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get shuffle;

  /// lib/features/player/widgets/player_controls.dart:113
  ///
  /// In en, this message translates to:
  /// **'Shuffle: {arg1}'**
  String shuffle2(Object arg1);

  /// lib/features/menu/screens/menu_screen.dart:1325
  ///
  /// In en, this message translates to:
  /// **'Shuffle Favorites'**
  String get shuffleFavorites;

  /// lib/features/player/widgets/shuffle_mode_sheet.dart:18
  ///
  /// In en, this message translates to:
  /// **'Shuffle Mode'**
  String get shuffleMode;

  /// lib/models/shuffle_mode.dart:21
  ///
  /// In en, this message translates to:
  /// **'Shuffle songs and jump between categories'**
  String get shuffleSongsAndJumpBetweenCategories;

  /// lib/models/shuffle_mode.dart:20
  ///
  /// In en, this message translates to:
  /// **'Shuffle songs in current list'**
  String get shuffleSongsInCurrentList;

  /// lib/features/recap/widgets/replay_card_options.dart:10
  ///
  /// In en, this message translates to:
  /// **'Signal'**
  String get signal;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'AccurateRip not verified'**
  String get signalAccurateUnverified;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'AccurateRip verified in log'**
  String get signalAccurateVerified;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Alt setting'**
  String get signalAltSetting;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Buffer capacity'**
  String get signalBufferCapacity;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Buffer fill'**
  String get signalBufferFill;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Buffer occupancy at open'**
  String get signalBufferOccupancy;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Buffer target'**
  String get signalBufferTarget;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Copy CRC'**
  String get signalCopyCrc;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Cannot compare'**
  String get signalCrcCannotCompare;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'CRC comparison'**
  String get signalCrcComparison;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Match'**
  String get signalCrcMatch;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Mismatch'**
  String get signalCrcMismatch;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Drift from target'**
  String get signalDriftFromTarget;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'DSD bit rate'**
  String get signalDsdBitRate;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'File format'**
  String get signalFileFormat;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Frames / packet'**
  String get signalFramesPerPacket;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Max packet'**
  String get signalMaxPacket;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'No ripping or verification information was found for this track.'**
  String get signalNoRipDescription;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Not reported'**
  String get signalNotReported;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Not verified'**
  String get signalNotVerified;

  /// lib/features/settings/screens/widget_settings_screen.dart:692
  ///
  /// In en, this message translates to:
  /// **'Signal orange surface from the Replay cover'**
  String get signalOrangeSurfaceFromTheReplay;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Rip history unavailable'**
  String get signalRecordingUnavailable;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Information from the rip log, not a stage of the current playback path.'**
  String get signalRipDescription;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Rip provenance'**
  String get signalRipProvenance;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Ripper'**
  String get signalRipper;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Service interval'**
  String get signalServiceInterval;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Snapshot'**
  String get signalSnapshot;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Snapshot at open'**
  String get signalSnapshotAtOpen;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Properties of the source file, not the output sent to the device.'**
  String get signalSourceDescription;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Source format details'**
  String get signalSourceDetails;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Subslot'**
  String get signalSubslot;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Sync type'**
  String get signalSyncType;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'target'**
  String get signalTarget;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Test CRC'**
  String get signalTestCrc;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get signalTransportFormat;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Underruns'**
  String get signalUnderruns;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Usage type'**
  String get signalUsageType;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Transport values available when this sheet opened. This is not a live packet trace.'**
  String get signalUsbDescription;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'URB details are only reported for the direct USB path. No transfer activity is inferred.'**
  String get signalUsbMissingDescription;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'USB transport'**
  String get signalUsbTransport;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'USB transport details unavailable'**
  String get signalUsbUnavailable;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Verification not reported'**
  String get signalVerificationMissing;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Verified in log'**
  String get signalVerifiedInLog;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:95
  ///
  /// In en, this message translates to:
  /// **'Silky smooth Bézier curves — fluid and organic'**
  String get silkySmoothBZierCurvesFluid;

  /// lib/features/artists/screens/artist_detail_screen.dart:730
  ///
  /// In en, this message translates to:
  /// **'Similar Artists'**
  String get similarArtists;

  /// lib/features/player/screens/lyrics_sync_screen.dart:901
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get simple;

  /// lib/features/player/screens/lyrics_sync_screen.dart:653
  ///
  /// In en, this message translates to:
  /// **'Simple mode'**
  String get simpleMode;

  /// lib/features/settings/screens/interface_settings_screen.dart:59
  ///
  /// In en, this message translates to:
  /// **'Simplified Chinese'**
  String get simplifiedChinese;

  /// lib/features/recap/screens/replay_studio_screen.dart:575
  ///
  /// In en, this message translates to:
  /// **'Single'**
  String get single;

  /// lib/features/settings/screens/equalizer_screen.dart:3628
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get size;

  /// lib/features/settings/screens/orbit_settings_screen.dart:74
  ///
  /// In en, this message translates to:
  /// **'Sizing'**
  String get sizing;

  /// lib/features/onboarding/screens/onboarding_screen.dart:167
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// lib/features/settings/screens/library_settings_screen.dart:1817
  ///
  /// In en, this message translates to:
  /// **'Skip unsupported files and hidden .nomedia directories'**
  String get skipUnsupportedFilesAndHiddenNomedia;

  /// lib/features/playlists/screens/playlists_screen.dart:493
  ///
  /// In en, this message translates to:
  /// **' Skipped {count, plural, =1{{count} unmatched entry} other{{count} unmatched entries}}.'**
  String skippedUnmatchedEntr(int count);

  /// lib/features/albums/screens/album_detail_screen.dart:370
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get sleepTimer;

  /// lib/features/player/widgets/sleep_timer_bottom_sheet.dart:55
  ///
  /// In en, this message translates to:
  /// **'Sleep Timer'**
  String get sleepTimer2;

  /// lib/features/recap/screens/replay_studio_screen.dart:567
  ///
  /// In en, this message translates to:
  /// **'Sleeves'**
  String get sleeves;

  /// lib/providers/equalizer_provider.dart:64
  ///
  /// In en, this message translates to:
  /// **'Slope'**
  String get slope;

  /// No description provided for @smbInvalidServerUrl.
  ///
  /// In en, this message translates to:
  /// **'Use smb://server/share or smb://server/share/folder. Enter credentials in the username and password fields, not in the URL.'**
  String get smbInvalidServerUrl;

  /// No description provided for @smbSigningRequired.
  ///
  /// In en, this message translates to:
  /// **'The server requires SMB signing. Use an account permitted by the server\'s security policy; guest access may not be allowed.'**
  String get smbSigningRequired;

  /// No description provided for @smbCacheWriteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the SMB download. Check free storage on the phone, then retry.'**
  String get smbCacheWriteFailed;

  /// No description provided for @smbDownloadIncomplete.
  ///
  /// In en, this message translates to:
  /// **'The SMB download did not finish. Check the connection and retry; no partial file will be played.'**
  String get smbDownloadIncomplete;

  /// No description provided for @smbPathNotFound.
  ///
  /// In en, this message translates to:
  /// **'The SMB folder or file was not found. Check the folder in the server URL or sync the library again.'**
  String get smbPathNotFound;

  /// No description provided for @smbDecodeFailed.
  ///
  /// In en, this message translates to:
  /// **'The SMB file was downloaded, but playback could not start. Try the same file locally in Flick and check the selected audio output.'**
  String get smbDecodeFailed;

  /// No description provided for @smbOperationFailed.
  ///
  /// In en, this message translates to:
  /// **'The SMB operation failed. Run Test Connection and check the SMB stage/code in the log before retrying.'**
  String get smbOperationFailed;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Access denied. Check that the account can read this share.'**
  String get smbAccessDenied;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'The server rejected the username or password. Check the account — Samba may map unknown users to guest.'**
  String get smbAuthFailed;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Connection refused. Check that file sharing is enabled and port 445 is reachable.'**
  String get smbConnectionRefused;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check the IP address, then that the phone is on the same network.'**
  String get smbCouldNotReach;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Could not resolve the server name. Try the IP address instead — Android cannot resolve NetBIOS/.local names.'**
  String get smbHostNotResolved;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Missing server address — use smb://host/share (e.g. smb://nas/music).'**
  String get smbMissingServerAddress;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Missing share name — use smb://host/share (e.g. smb://nas/music).'**
  String get smbMissingShareName;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'The server stopped answering. Check the server, then retry.'**
  String get smbServerUnresponsive;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'The server answered but the share was not found. Check the share name in the URL.'**
  String get smbShareNotFound;

  /// lib/features/settings/screens/network_server_edit_screen.dart:405
  ///
  /// In en, this message translates to:
  /// **'SMB2/3 shares connect through the built-in client. Enter the share URL (smb://host/share) and sign in if the server asks for it.'**
  String get smbSharesCanBeAddedNow;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Timed out. Use the server IP (not a NetBIOS/.local name), check port 445, and that the phone is on the same network.'**
  String get smbTimedOut;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:177
  ///
  /// In en, this message translates to:
  /// **'Smooth'**
  String get smooth;

  /// lib/features/settings/screens/equalizer_screen.dart:3305
  ///
  /// In en, this message translates to:
  /// **'Smooths peaks and raises body before the limiter catches transients.'**
  String get smoothsPeaksAndRaisesBodyBefore;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:185
  ///
  /// In en, this message translates to:
  /// **'Snappy'**
  String get snappy;

  /// lib/features/settings/screens/orbit_settings_screen.dart:151
  ///
  /// In en, this message translates to:
  /// **'Soft detail, balanced'**
  String get softDetailBalanced;

  /// lib/features/settings/screens/orbit_settings_screen.dart:188
  ///
  /// In en, this message translates to:
  /// **'Soft highlight behind the selected song'**
  String get softHighlightBehindTheSelectedSong;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1155
  ///
  /// In en, this message translates to:
  /// **'Software (App-controlled)'**
  String get softwareAppControlled;

  /// lib/features/settings/screens/widget_settings_screen.dart:187
  ///
  /// In en, this message translates to:
  /// **'Solid'**
  String get solid;

  /// lib/features/settings/screens/support_flick_screen.dart:136
  ///
  /// In en, this message translates to:
  /// **'Solo Developer'**
  String get soloDeveloper;

  /// lib/widgets/common/offline_notice.dart:185
  ///
  /// In en, this message translates to:
  /// **'  ·  Some online features may not work'**
  String get someOnlineFeaturesMayNotWork;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1702
  ///
  /// In en, this message translates to:
  /// **'Some words are still untimed. Finish capturing in Word Sync mode.'**
  String get someWordsAreStillUntimedFinish;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:190
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get somethingWentWrong;

  /// lib/features/playlists/screens/playlists_screen.dart:592
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} song} other{{count} songs}}'**
  String song2(int count);

  /// lib/features/playlists/screens/playlists_screen.dart:593
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} song} other{{count} songs}} · {server}'**
  String song3(int count, Object server);

  /// lib/features/songs/widgets/song_actions_button.dart:29
  ///
  /// In en, this message translates to:
  /// **'Song actions'**
  String get songActions;

  /// lib/features/folders/screens/folders_screen.dart:2594
  ///
  /// In en, this message translates to:
  /// **'Song Artist'**
  String get songArtist;

  /// lib/features/artists/screens/artists_screen.dart:876
  ///
  /// In en, this message translates to:
  /// **'Song Count'**
  String get songCount;

  /// lib/providers/tutorial_provider.dart:33
  ///
  /// In en, this message translates to:
  /// **'Song Gestures'**
  String get songGestures;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Song has no file path.'**
  String get songHasNoFilePath;

  /// lib/features/player/widgets/song_metadata_sheet.dart:42
  ///
  /// In en, this message translates to:
  /// **'Song Metadata'**
  String get songMetadata;

  /// lib/features/folders/screens/folders_screen.dart:2592
  ///
  /// In en, this message translates to:
  /// **'Song Title'**
  String get songTitle;

  /// lib/services/milestone_service.dart:226
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{song} other{songs}}'**
  String songUnit(int count);

  /// lib/features/settings/screens/playback_display_settings_screen.dart:115
  ///
  /// In en, this message translates to:
  /// **'Song View: List'**
  String get songViewList;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:103
  ///
  /// In en, this message translates to:
  /// **'Song View: Orbital'**
  String get songViewOrbital;

  /// lib/features/albums/screens/album_detail_screen.dart:666
  ///
  /// In en, this message translates to:
  /// **'{arg1} • {arg2} songs'**
  String songs(Object arg1, Object arg2);

  /// lib/features/search/screens/search_screen.dart:967
  ///
  /// In en, this message translates to:
  /// **'{arg1} songs'**
  String songs12(Object arg1);

  /// lib/features/search/screens/search_screen.dart:1080
  ///
  /// In en, this message translates to:
  /// **'{count} songs'**
  String songs13(Object count);

  /// lib/features/manual/data/manual_data.dart:29
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get songs14;

  /// lib/features/folders/screens/folders_screen.dart:776
  ///
  /// In en, this message translates to:
  /// **'{arg1} songs'**
  String songs15(Object arg1);

  /// lib/features/albums/screens/album_detail_screen.dart:889
  ///
  /// In en, this message translates to:
  /// **'{songCount} songs'**
  String songs2(Object songCount);

  /// lib/features/artists/screens/artist_detail_screen.dart:1058
  ///
  /// In en, this message translates to:
  /// **'{arg1} songs'**
  String songs3(Object arg1);

  /// lib/features/artists/screens/artists_screen.dart:396
  ///
  /// In en, this message translates to:
  /// **'{_totalSongs} songs'**
  String songs4(Object _totalSongs);

  /// lib/features/folders/screens/folders_screen.dart:1617
  ///
  /// In en, this message translates to:
  /// **'{arg1} songs'**
  String songs5(Object arg1);

  /// lib/features/player/widgets/add_to_playlist_sheet.dart:124
  ///
  /// In en, this message translates to:
  /// **'{arg1} songs'**
  String songs9(Object arg1);

  /// lib/features/albums/screens/album_detail_screen.dart:1010
  ///
  /// In en, this message translates to:
  /// **'{arg1} songs • {uniqueAlbums} albums'**
  String songsAlbums(Object arg1, Object uniqueAlbums);

  /// lib/features/search/screens/search_screen.dart:850
  ///
  /// In en, this message translates to:
  /// **'{arg1} songs · {albumCount} albums'**
  String songsAlbums2(Object arg1, Object albumCount);

  /// lib/features/settings/screens/queue_settings_screen.dart:50
  ///
  /// In en, this message translates to:
  /// **'Songs before the tapped track queue at the end'**
  String get songsBeforeTheTappedTrackQueue;

  /// lib/models/shuffle_mode.dart:13
  ///
  /// In en, this message translates to:
  /// **'Songs & Categories'**
  String get songsCategories;

  /// lib/features/recap/widgets/replay_poster.dart:280
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} song} other{{count} songs}}'**
  String songsCount(int count);

  /// lib/features/settings/screens/network_sources_screen.dart:406
  ///
  /// In en, this message translates to:
  /// **'{arg1} songs found'**
  String songsFound(Object arg1);

  /// lib/features/settings/screens/library_settings_screen.dart:1600
  ///
  /// In en, this message translates to:
  /// **'{songs, plural, =1{{songs} song} other{{songs} songs}} in {folders, plural, =1{{folders} folder} other{{folders} folders}}'**
  String songsIn(int songs, int folders);

  /// lib/features/recap/widgets/replay_sections.dart:466
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} song in your rotation} other{{count} songs in your rotation}}'**
  String songsInRotation(int count);

  /// lib/features/artists/screens/artists_screen.dart:675
  ///
  /// In en, this message translates to:
  /// **'{arg1} songs • {uniqueAlbums} albums'**
  String songsU2022Albums(Object arg1, Object uniqueAlbums);

  /// lib/features/recently_played/screens/recently_played_screen.dart:354
  ///
  /// In en, this message translates to:
  /// **'Songs you play will appear here'**
  String get songsYouPlayWillAppearHere;

  /// lib/features/recently_added/screens/recently_added_screen.dart:326
  ///
  /// In en, this message translates to:
  /// **'Songs you scan into your library will show up here'**
  String get songsYouScanIntoYourLibrary;

  /// lib/features/songs/screens/songs_screen.dart:2878
  ///
  /// In en, this message translates to:
  /// **'SORT BY'**
  String get sortBy;

  /// Settings row that chooses which tab opens when the app starts.
  ///
  /// In en, this message translates to:
  /// **'Startup tab'**
  String get startupTab;

  /// Subtitle for automatic startup tab selection.
  ///
  /// In en, this message translates to:
  /// **'Use the default tab when Flick starts'**
  String get startupTabAutomaticDescription;

  /// lib/providers/tutorial_provider.dart:27
  ///
  /// In en, this message translates to:
  /// **'Sort & Filter'**
  String get sortFilter;

  /// lib/features/playlists/screens/playlist_detail_screen.dart:399
  ///
  /// In en, this message translates to:
  /// **'Sort songs'**
  String get sortSongs;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:718
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get source;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:568
  ///
  /// In en, this message translates to:
  /// **'Source rate'**
  String get sourceRate;

  /// lib/features/settings/widgets/mini_player_customization.dart:102
  ///
  /// In en, this message translates to:
  /// **'Space between the two bars'**
  String get spaceBetweenTheTwoBars;

  /// lib/models/song.dart:326
  ///
  /// In en, this message translates to:
  /// **'Space Odyssey'**
  String get spaceOdyssey;

  /// Language selector notice that the Latin American Spanish translation is a draft awaiting native-speaker review.
  ///
  /// In en, this message translates to:
  /// **'Latin American Spanish. Draft translation pending native-speaker review.'**
  String get spanishDraftDescription;

  /// lib/features/settings/screens/equalizer_screen.dart:3548
  ///
  /// In en, this message translates to:
  /// **'Spatial & Time'**
  String get spatialTime;

  /// lib/app/app.dart:508
  ///
  /// In en, this message translates to:
  /// **'Speed up'**
  String get speedUp;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:170
  ///
  /// In en, this message translates to:
  /// **'Spring physics — energetic and reactive'**
  String get springPhysicsEnergeticAndReactive;

  /// lib/features/settings/screens/audio_settings_screen.dart:247
  ///
  /// In en, this message translates to:
  /// **'Square Root'**
  String get squareRoot;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1202
  ///
  /// In en, this message translates to:
  /// **'Stamp & Next'**
  String get stampNext;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1202
  ///
  /// In en, this message translates to:
  /// **'Stamp Now'**
  String get stampNow;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1695
  ///
  /// In en, this message translates to:
  /// **'Stamp this line first to edit its word timeline.'**
  String get stampThisLineFirstToEdit;

  /// lib/features/menu/screens/menu_screen.dart:482
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get standard;

  /// lib/features/settings/screens/interface_settings_screen.dart:223
  ///
  /// In en, this message translates to:
  /// **'Standard (60Hz)'**
  String get standard60hz;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:420
  ///
  /// In en, this message translates to:
  /// **'Standard Bluetooth routing via Android'**
  String get standardBluetoothRoutingViaAndroid;

  /// lib/features/menu/screens/menu_screen.dart:386
  ///
  /// In en, this message translates to:
  /// **'Standard (just_audio)'**
  String get standardEngine;

  /// lib/models/song.dart:321
  ///
  /// In en, this message translates to:
  /// **'Starlight Serenade'**
  String get starlightSerenade;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1816
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1871
  ///
  /// In en, this message translates to:
  /// **'Start at Now'**
  String get startAtNow;

  /// lib/features/menu/screens/menu_screen.dart:1311
  ///
  /// In en, this message translates to:
  /// **'Start Building Your Home'**
  String get startBuildingYourHome;

  /// lib/features/menu/screens/menu_screen.dart:2339
  ///
  /// In en, this message translates to:
  /// **'Start playing to populate this space'**
  String get startPlayingToPopulateThisSpace;

  /// lib/widgets/uac2/uac2_stream_config.dart:207
  ///
  /// In en, this message translates to:
  /// **'Start Streaming'**
  String get startStreaming;

  /// lib/features/settings/screens/equalizer_screen.dart:634
  ///
  /// In en, this message translates to:
  /// **'Started preset download.'**
  String get startedPresetDownload;

  /// lib/widgets/uac2/uac2_connection_manager.dart:152
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get state;

  /// lib/features/settings/screens/uac2_settings_screen.dart:87
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// lib/features/settings/screens/app_info_settings_screen.dart:694
  ///
  /// In en, this message translates to:
  /// **'Step-by-step walkthrough of the app'**
  String get stepByStepWalkthroughOfThe;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:621
  ///
  /// In en, this message translates to:
  /// **'Stereo'**
  String get stereo;

  /// lib/features/settings/screens/library_settings_screen.dart:1399
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// lib/features/settings/screens/queue_settings_screen.dart:51
  ///
  /// In en, this message translates to:
  /// **'Stop at the end of the current list'**
  String get stopAtTheEndOfThe;

  /// lib/features/settings/screens/casting_settings_screen.dart:112
  ///
  /// In en, this message translates to:
  /// **'Stop Casting'**
  String get stopCasting;

  /// lib/widgets/uac2/uac2_stream_config.dart:207
  ///
  /// In en, this message translates to:
  /// **'Stop Streaming'**
  String get stopStreaming;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:539
  ///
  /// In en, this message translates to:
  /// **'Stop USB on Quit'**
  String get stopUsbOnQuit;

  /// lib/features/settings/screens/queue_settings_screen.dart:76
  ///
  /// In en, this message translates to:
  /// **'Stop when the queue ends'**
  String get stopWhenTheQueueEnds;

  /// lib/features/player/widgets/sleep_timer_bottom_sheet.dart:113
  ///
  /// In en, this message translates to:
  /// **'Stopping in {arg1}'**
  String stoppingIn(Object arg1);

  /// lib/features/settings/screens/library_settings_screen.dart:2157
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get storage;

  /// lib/features/settings/screens/privacy_policy_screen.dart:51
  ///
  /// In en, this message translates to:
  /// **'Storage access is required to scan and read music files, extract metadata, import/export EQ presets, and save recap images. All processing happens on-device.'**
  String get storageAccessIsRequiredToScan;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Storage permission is required to save recap images on this Android version.'**
  String get storagePermissionRequiredForRecap;

  /// lib/features/settings/screens/privacy_policy_screen.dart:49
  ///
  /// In en, this message translates to:
  /// **'Storage Permissions'**
  String get storagePermissions;

  /// lib/features/playlists/screens/playlists_screen.dart:372
  ///
  /// In en, this message translates to:
  /// **'Store on'**
  String get storeOn;

  /// lib/features/settings/screens/network_server_edit_screen.dart:61
  ///
  /// In en, this message translates to:
  /// **'The salted hash is encrypted on this device'**
  String get storedAsASaltedHashNever;

  /// lib/features/settings/screens/network_server_edit_screen.dart:93
  ///
  /// In en, this message translates to:
  /// **'Encrypted on this device; used for NTLM sign-in'**
  String get storedEncodedPlaybackUnavailableInThis;

  /// lib/models/song.dart:376
  ///
  /// In en, this message translates to:
  /// **'Storm Chasers'**
  String get stormChasers;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:633
  ///
  /// In en, this message translates to:
  /// **'Strategy'**
  String get strategy;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1035
  ///
  /// In en, this message translates to:
  /// **'Stream'**
  String get stream;

  /// lib/widgets/uac2/uac2_stream_config.dart:57
  ///
  /// In en, this message translates to:
  /// **'Stream configuration not available'**
  String get streamConfigurationNotAvailable;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:694
  ///
  /// In en, this message translates to:
  /// **'Stream stable'**
  String get streamStable;

  /// lib/features/settings/screens/uac2_settings_screen.dart:907
  ///
  /// In en, this message translates to:
  /// **'Streaming'**
  String get streaming;

  /// lib/features/menu/screens/menu_screen.dart:1359
  ///
  /// In en, this message translates to:
  /// **'Streaming from queue'**
  String get streamingFromQueue;

  /// lib/features/settings/screens/library_settings_screen.dart:2195
  ///
  /// In en, this message translates to:
  /// **'Stretch Non-Square Art'**
  String get stretchNonSquareArt;

  /// lib/features/settings/widgets/mini_player_customization.dart:221
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get strong;

  /// lib/features/menu/screens/menu_screen.dart:514
  ///
  /// In en, this message translates to:
  /// **'Direct output for external DACs and headphone amps. Bypasses Android audio processing when the connected device supports it.'**
  String get studioGradeOutputForExternalDacs;

  /// lib/features/settings/screens/equalizer_screen.dart:1887
  ///
  /// In en, this message translates to:
  /// **'Sub'**
  String get sub;

  /// lib/features/folders/screens/folders_screen.dart:2033
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} subfolder} other{{count} subfolders}}'**
  String subfolderCount(int count);

  /// lib/features/settings/screens/network_server_edit_screen.dart:57
  ///
  /// In en, this message translates to:
  /// **'Subsonic'**
  String get subsonic;

  /// lib/features/settings/screens/settings_screen.dart:94
  ///
  /// In en, this message translates to:
  /// **'Subsonic servers, sync, and streaming'**
  String get subsonicServersSyncAndStreaming;

  /// lib/models/album_color_mode.dart:22
  ///
  /// In en, this message translates to:
  /// **'Subtle'**
  String get subtle;

  /// lib/features/settings/screens/app_info_settings_screen.dart:703
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get support;

  /// Buy Me a Coffee donation option subtitle on the Support Flick screen.
  ///
  /// In en, this message translates to:
  /// **'Support development on Buy Me a Coffee'**
  String get supportDevelopmentOnBuyMeACoffee;

  /// lib/features/settings/screens/support_flick_screen.dart:213
  ///
  /// In en, this message translates to:
  /// **'Support development on Ko-fi'**
  String get supportDevelopmentOnKoFi;

  /// lib/features/menu/screens/menu_screen.dart:367
  ///
  /// In en, this message translates to:
  /// **'Support Flick'**
  String get supportFlick;

  /// lib/features/recap/screens/replay_studio_screen.dart:775
  ///
  /// In en, this message translates to:
  /// **'Support Flick on Ko-fi'**
  String get supportFlickOnKoFi;

  /// lib/features/recap/screens/replay_studio_screen.dart:674
  ///
  /// In en, this message translates to:
  /// **'Surface shading'**
  String get surfaceShading;

  /// lib/features/settings/screens/lyrics_settings_screen.dart:45
  ///
  /// In en, this message translates to:
  /// **'Sweep a highlight through words as they are sung'**
  String get sweepAHighlightThroughWordsAs;

  /// lib/features/settings/screens/interface_settings_screen.dart:294
  ///
  /// In en, this message translates to:
  /// **'Swipe'**
  String get swipe;

  /// lib/features/settings/screens/interface_settings_screen.dart:125
  ///
  /// In en, this message translates to:
  /// **'Swipe Actions'**
  String get swipeActions;

  /// lib/features/settings/screens/equalizer_screen.dart:1823
  ///
  /// In en, this message translates to:
  /// **'Swipe horizontally to fine-tune each center band.'**
  String get swipeHorizontallyToFineTuneEach;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:49
  ///
  /// In en, this message translates to:
  /// **'Swipe left/right to skip tracks'**
  String get swipeLeftRightToSkipTracks;

  /// lib/features/settings/screens/interface_settings_screen.dart:295
  ///
  /// In en, this message translates to:
  /// **'Swipe left to unfavorite a song'**
  String get swipeLeftToUnfavoriteASong;

  /// lib/features/settings/screens/interface_settings_screen.dart:126
  ///
  /// In en, this message translates to:
  /// **'Swipe songs left to queue or right to favorite'**
  String get swipeSongsLeftToQueueOr;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:37
  ///
  /// In en, this message translates to:
  /// **'Swipe to show or hide the visualizer'**
  String get swipeToShowOrHideThe;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:48
  ///
  /// In en, this message translates to:
  /// **'Switch Songs'**
  String get switchSongs;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:493
  ///
  /// In en, this message translates to:
  /// **'Switch to the exclusive USB path automatically when a DAC is attached. Declined DACs are remembered.'**
  String get switchToTheExclusiveUsbPath;

  /// lib/features/player/widgets/inline_lyrics_panel.dart:151
  ///
  /// In en, this message translates to:
  /// **'Switched back to the automatic lyrics source.'**
  String get switchedBackToTheAutomaticLyrics;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1908
  ///
  /// In en, this message translates to:
  /// **'Syllables — tap a letter to split or merge:'**
  String get syllablesTapALetterToSplit;

  /// lib/features/settings/screens/visualizer_settings_screen.dart:104
  ///
  /// In en, this message translates to:
  /// **'Symmetrical bars mirrored from the center'**
  String get symmetricalBarsMirroredFromTheCenter;

  /// lib/app/app.dart:491
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get sync;

  /// lib/features/settings/screens/network_sources_screen.dart:112
  ///
  /// In en, this message translates to:
  /// **'Sync failed: {e}'**
  String syncFailed(Object e);

  /// lib/features/settings/screens/network_sources_screen.dart:285
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// lib/features/playlists/screens/playlists_screen.dart:144
  ///
  /// In en, this message translates to:
  /// **'Sync Server Playlists'**
  String get syncServerPlaylists;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:568
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get synced;

  /// lib/features/settings/screens/network_sources_screen.dart:318
  ///
  /// In en, this message translates to:
  /// **'Synced {arg1}'**
  String synced2(Object arg1);

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:377
  ///
  /// In en, this message translates to:
  /// **'Synced LRC'**
  String get syncedLrc;

  /// lib/features/playlists/screens/playlists_screen.dart:473
  ///
  /// In en, this message translates to:
  /// **'Synced {count, plural, =1{{count} playlist} other{{count} playlists}} from servers'**
  String syncedPlaylistFromServers(int count);

  /// lib/features/settings/screens/network_sources_screen.dart:365
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncing;

  /// lib/models/song.dart:308
  ///
  /// In en, this message translates to:
  /// **'Synthwave City'**
  String get synthwaveCity;

  /// lib/features/settings/screens/casting_settings_screen.dart:243
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1151
  ///
  /// In en, this message translates to:
  /// **'System (Android mixer)'**
  String get systemAndroidMixer;

  /// lib/services/metadata_editor_service.dart:131
  ///
  /// In en, this message translates to:
  /// **'Tags were written but could not be confirmed by re-reading the file. A library rescan will reconcile any difference.'**
  String get tagsWereWrittenButCouldNot;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1393
  ///
  /// In en, this message translates to:
  /// **'Tap: \"{label}\"'**
  String tap(Object label);

  /// lib/features/settings/screens/equalizer_screen.dart:2242
  ///
  /// In en, this message translates to:
  /// **'Tap a band to expand. Drag a knob to adjust. Tap a value to type directly.'**
  String get tapABandToExpandDrag;

  /// lib/features/search/screens/search_screen.dart:324
  ///
  /// In en, this message translates to:
  /// **'Tap All or enable a chip to see results'**
  String get tapAllOrEnableAChip;

  /// lib/features/search/screens/search_screen.dart:258
  ///
  /// In en, this message translates to:
  /// **'Tap chips to filter categories'**
  String get tapChipsToFilterCategories;

  /// lib/features/player/screens/lyrics_sync_screen.dart:661
  ///
  /// In en, this message translates to:
  /// **'1. Tap \"Edit Text\" (top right) and paste the lyrics — one line per row.\n2. Play the song.\n3. Pick the current line in the Lines list.\n4. Tap \"Stamp & Next\" when you hear that line.\n5. Save when done.'**
  String get tapEditTextTopRight;

  /// lib/features/favorites/screens/favorites_screen.dart:361
  ///
  /// In en, this message translates to:
  /// **'Tap the heart icon on any song\nto add it to your favorites'**
  String get tapTheHeartIconOnAny;

  /// lib/features/recap/screens/replay_studio_screen.dart:450
  ///
  /// In en, this message translates to:
  /// **'Tap to inspect · 1260 × 2280 PNG'**
  String get tapToInspect12602280Png;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:955
  ///
  /// In en, this message translates to:
  /// **'Tap to preview'**
  String get tapToPreview;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1028
  ///
  /// In en, this message translates to:
  /// **'target {arg1} ms'**
  String targetMs(Object arg1);

  /// lib/features/settings/screens/equalizer_screen.dart:3576
  ///
  /// In en, this message translates to:
  /// **'Tempo'**
  String get tempo;

  /// lib/features/settings/screens/equalizer_screen.dart:3519
  ///
  /// In en, this message translates to:
  /// **'Tempo {arg1}x'**
  String tempoX(Object arg1);

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1096
  ///
  /// In en, this message translates to:
  /// **'Test: {arg1}'**
  String test(Object arg1);

  /// lib/features/settings/screens/network_server_edit_screen.dart:360
  ///
  /// In en, this message translates to:
  /// **'Test Connection'**
  String get testConnection;

  /// lib/features/settings/widgets/mini_player_customization.dart:229
  ///
  /// In en, this message translates to:
  /// **'Text & Gestures'**
  String get textGestures;

  /// lib/features/player/widgets/player_layout_sheet.dart:293
  ///
  /// In en, this message translates to:
  /// **'Text placement'**
  String get textPlacement;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:148
  ///
  /// In en, this message translates to:
  /// **'Text Placement'**
  String get textPlacement2;

  /// lib/features/player/widgets/player_layout_sheet.dart:218
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get textSize;

  /// lib/features/settings/screens/player_layout_settings_screen.dart:132
  ///
  /// In en, this message translates to:
  /// **'Text Size'**
  String get textSize2;

  /// lib/features/settings/screens/privacy_policy_screen.dart:81
  ///
  /// In en, this message translates to:
  /// **'The app does not knowingly collect any information from anyone, regardless of age.'**
  String get theAppDoesNotKnowinglyCollect;

  /// lib/features/settings/screens/privacy_policy_screen.dart:66
  ///
  /// In en, this message translates to:
  /// **'The app queries public APIs (MusicBrainz/Cover Art Archive, iTunes/Apple Music, Deezer, LRCLib, lyrics.ovh, and Better Lyrics) to find album art, metadata, and lyrics. Searches use local music metadata, and downloaded content is cached locally.'**
  String get theAppQueriesPublicApisMusicbrainz;

  /// lib/features/menu/screens/menu_screen.dart:473
  ///
  /// In en, this message translates to:
  /// **'The audio engine determines how your music is played back. Each option balances features, compatibility, and reliability differently.'**
  String get theAudioEngineDeterminesHowYour;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:541
  ///
  /// In en, this message translates to:
  /// **'Flick\'s Bit-Perfect Engine will be stopped when the app quits.'**
  String get theIsochronousUsbEngineWillBe;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:542
  ///
  /// In en, this message translates to:
  /// **'Flick\'s Bit-Perfect Engine will stay alive when the app quits.'**
  String get theIsochronousUsbEngineWillStay;

  /// lib/features/menu/screens/menu_screen.dart:889
  ///
  /// In en, this message translates to:
  /// **'The names showing up again and again in your recent queue.'**
  String get theNamesShowingUpAgainAnd;

  /// lib/features/recap/screens/replay_studio_screen.dart:222
  ///
  /// In en, this message translates to:
  /// **'The poster is not ready yet. Try saving again.'**
  String get thePosterIsNotReadyYet;

  /// lib/features/menu/screens/menu_screen.dart:1750
  ///
  /// In en, this message translates to:
  /// **'The tracks dominating your weekly and monthly recap.'**
  String get theTracksDominatingYourWeeklyAnd;

  /// lib/features/menu/screens/menu_screen.dart:313
  ///
  /// In en, this message translates to:
  /// **'This app is built by a solo developer with zero budget. If you love high-fidelity audio, consider supporting its development on Ko-fi.'**
  String get thisAppIsBuiltByA;

  /// lib/features/settings/screens/interface_settings_screen.dart:22
  ///
  /// In en, this message translates to:
  /// **'This clears your current day streak and any unlocked streak milestones. This cannot be undone.'**
  String get thisClearsYourCurrentDayStreak;

  /// lib/features/playlists/screens/playlists_screen.dart:383
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get thisDevice;

  /// lib/features/folders/screens/folders_screen.dart:1370
  ///
  /// In en, this message translates to:
  /// **'This folder appears to be empty'**
  String get thisFolderAppearsToBeEmpty;

  /// lib/data/repositories/recently_played_repository.dart:294
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get thisMonth;

  /// lib/data/repositories/recently_played_repository.dart:25
  ///
  /// In en, this message translates to:
  /// **'This Month\'s Recap'**
  String get thisMonthSRecap;

  /// lib/features/settings/screens/logs_screen.dart:232
  ///
  /// In en, this message translates to:
  /// **'This removes all {arg1} entries from memory.'**
  String thisRemovesAllEntriesFromMemory(Object arg1);

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1586
  ///
  /// In en, this message translates to:
  /// **'This slows playback to 432/440 (~1.8% lower pitch and tempo) and disables bit-perfect passthrough. Music will sound slightly lower in tone. Only enable this if you intentionally want A=432 tuning.'**
  String get thisSlowsPlaybackTo432440;

  /// lib/services/metadata_editor_service.dart:61
  ///
  /// In en, this message translates to:
  /// **'This song has no file path and cannot be edited.'**
  String get thisSongHasNoFilePath;

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:491
  ///
  /// In en, this message translates to:
  /// **'This song is missing album metadata, so online matching is limited.'**
  String get thisSongIsMissingAlbumMetadata;

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:412
  ///
  /// In en, this message translates to:
  /// **'This song only'**
  String get thisSongOnly;

  /// lib/data/repositories/recently_played_repository.dart:288
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get thisWeek;

  /// lib/data/repositories/recently_played_repository.dart:24
  ///
  /// In en, this message translates to:
  /// **'This Week\'s Recap'**
  String get thisWeekSRecap;

  /// lib/data/repositories/recently_played_repository.dart:26
  ///
  /// In en, this message translates to:
  /// **'This Year\'s Recap'**
  String get thisYearSRecap;

  /// lib/features/settings/screens/equalizer_screen.dart:3318
  ///
  /// In en, this message translates to:
  /// **'Threshold'**
  String get threshold;

  /// lib/models/song.dart:375
  ///
  /// In en, this message translates to:
  /// **'Thunder Road'**
  String get thunderRoad;

  /// lib/features/settings/screens/library_settings_screen.dart:1030
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1979
  ///
  /// In en, this message translates to:
  /// **'Time Shift'**
  String get timeShift;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1315
  ///
  /// In en, this message translates to:
  /// **'Timestamp'**
  String get timestamp;

  /// lib/features/settings/screens/widget_settings_screen.dart:701
  ///
  /// In en, this message translates to:
  /// **'Tinted from today\'s top cover'**
  String get tintedFromTodaySTopCover;

  /// lib/features/player/screens/lyrics_sync_screen.dart:704
  ///
  /// In en, this message translates to:
  /// **'Tips'**
  String get tips;

  /// lib/features/player/widgets/song_metadata_sheet.dart:53
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:636
  ///
  /// In en, this message translates to:
  /// **'To remove'**
  String get toRemove;

  /// lib/data/repositories/recently_played_repository.dart:283
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// lib/data/repositories/recently_played_repository.dart:23
  ///
  /// In en, this message translates to:
  /// **'Today\'s Recap'**
  String get todaySRecap;

  /// lib/features/settings/screens/equalizer_screen.dart:1632
  ///
  /// In en, this message translates to:
  /// **'Tone Controls'**
  String get toneControls;

  /// lib/features/player/screens/lyrics_sync_screen.dart:870
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get tools;

  /// lib/features/recap/screens/replay_studio_screen.dart:626
  ///
  /// In en, this message translates to:
  /// **'Top'**
  String get top;

  /// lib/features/recap/widgets/replay_sections.dart:507
  ///
  /// In en, this message translates to:
  /// **'Top album'**
  String get topAlbum;

  /// lib/features/recap/widgets/replay_sections.dart:438
  ///
  /// In en, this message translates to:
  /// **'Top artist'**
  String get topArtist;

  /// lib/features/recap/widgets/replay_poster.dart:17
  ///
  /// In en, this message translates to:
  /// **'Top artists'**
  String get topArtists;

  /// lib/features/recap/screens/listening_recap_screen.dart:456
  ///
  /// In en, this message translates to:
  /// **'Top Songs'**
  String get topSongs;

  /// lib/features/recap/widgets/replay_poster.dart:16
  ///
  /// In en, this message translates to:
  /// **'Top songs'**
  String get topSongs2;

  /// lib/features/settings/screens/library_settings_screen.dart:1333
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// lib/features/settings/screens/audio_settings_screen.dart:197
  ///
  /// In en, this message translates to:
  /// **'Track'**
  String get track;

  /// lib/features/player/widgets/share/share_cards/album_art_share_card.dart:45
  ///
  /// In en, this message translates to:
  /// **'Track {arg1}'**
  String track2(Object arg1);

  /// lib/features/songs/screens/metadata_editor_screen.dart:284
  ///
  /// In en, this message translates to:
  /// **'Track #'**
  String get track3;

  /// lib/features/settings/screens/uac2_settings_screen.dart:648
  ///
  /// In en, this message translates to:
  /// **'Track Bit Depth'**
  String get trackBitDepth;

  /// lib/features/settings/screens/uac2_settings_screen.dart:655
  ///
  /// In en, this message translates to:
  /// **'Track Channels'**
  String get trackChannels;

  /// lib/features/settings/screens/interface_settings_screen.dart:162
  ///
  /// In en, this message translates to:
  /// **'Track consecutive listening days and show the popup'**
  String get trackConsecutiveListeningDaysAndShow;

  /// lib/features/albums/screens/albums_screen.dart:920
  ///
  /// In en, this message translates to:
  /// **'Track Count'**
  String get trackCount;

  /// lib/features/settings/screens/uac2_settings_screen.dart:641
  ///
  /// In en, this message translates to:
  /// **'Track DSD Rate'**
  String get trackDsdRate;

  /// lib/models/song_tile_thumbnail_mode.dart:20
  ///
  /// In en, this message translates to:
  /// **'Track Number'**
  String get trackNumber;

  /// lib/features/settings/screens/uac2_settings_screen.dart:641
  ///
  /// In en, this message translates to:
  /// **'Track Sample Rate'**
  String get trackSampleRate;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:204
  ///
  /// In en, this message translates to:
  /// **'Track Thumbnails'**
  String get trackThumbnails;

  /// lib/features/recap/widgets/replay_card_options.dart:20
  ///
  /// In en, this message translates to:
  /// **'Track time'**
  String get trackTime;

  /// lib/features/recap/widgets/replay_sections.dart:146
  ///
  /// In en, this message translates to:
  /// **'Track time sums the full duration of logged plays.'**
  String get trackTimeSumsTheFullDuration;

  /// lib/features/albums/screens/albums_screen.dart:366
  ///
  /// In en, this message translates to:
  /// **'{_totalTracks} tracks'**
  String tracks(Object _totalTracks);

  /// lib/features/albums/screens/albums_screen.dart:704
  ///
  /// In en, this message translates to:
  /// **'{arg1} tracks'**
  String tracks2(Object arg1);

  /// lib/features/folders/screens/folders_screen.dart:739
  ///
  /// In en, this message translates to:
  /// **'{arg1} tracks'**
  String tracks3(Object arg1);

  /// lib/features/folders/screens/folders_screen.dart:1581
  ///
  /// In en, this message translates to:
  /// **'{arg1} tracks'**
  String tracks4(Object arg1);

  /// lib/features/search/screens/search_screen.dart:915
  ///
  /// In en, this message translates to:
  /// **'{arg1} · {arg2} tracks'**
  String tracks5(Object arg1, Object arg2);

  /// lib/features/songs/screens/songs_screen.dart:2608
  ///
  /// In en, this message translates to:
  /// **'{arg1} tracks'**
  String tracks6(Object arg1);

  /// lib/features/songs/screens/songs_screen.dart:2784
  ///
  /// In en, this message translates to:
  /// **'{trackCount} tracks • {arg1}'**
  String tracks7(Object trackCount, Object arg1);

  /// lib/features/albums/widgets/identify_album_sheet.dart:458
  ///
  /// In en, this message translates to:
  /// **'{arg1} tracks'**
  String tracks8(Object arg1);

  /// lib/features/menu/screens/menu_screen.dart:1156
  ///
  /// In en, this message translates to:
  /// **'{songCount} tracks, {favoriteCount} liked songs, {playlistCount} playlists'**
  String tracksLikedSongsPlaylists(
    Object songCount,
    Object favoriteCount,
    Object playlistCount,
  );

  /// lib/features/menu/screens/menu_screen.dart:1411
  ///
  /// In en, this message translates to:
  /// **'{favoritesCount} tracks ready to revisit'**
  String tracksReadyToRevisit(Object favoritesCount);

  /// lib/features/menu/screens/menu_screen.dart:1785
  ///
  /// In en, this message translates to:
  /// **'Tracks that fit the quieter side of your listening habits.'**
  String get tracksThatFitTheQuieterSide;

  /// lib/features/settings/screens/widget_settings_screen.dart:159
  ///
  /// In en, this message translates to:
  /// **'Transparent'**
  String get transparent;

  /// lib/features/settings/screens/equalizer_screen.dart:1695
  ///
  /// In en, this message translates to:
  /// **'Treble'**
  String get treble;

  /// lib/models/shuffle_mode.dart:23
  ///
  /// In en, this message translates to:
  /// **'True random (may repeat before list ends)'**
  String get trueRandomMayRepeatBeforeList;

  /// lib/features/settings/widgets/mini_player_customization.dart:247
  ///
  /// In en, this message translates to:
  /// **'Truncate'**
  String get truncate;

  /// lib/features/songs/screens/songs_screen.dart:1855
  ///
  /// In en, this message translates to:
  /// **'Try adjusting your search query'**
  String get tryAdjustingYourSearchQuery;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:213
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// lib/features/search/screens/search_screen.dart:291
  ///
  /// In en, this message translates to:
  /// **'Try another keyword or enable more categories'**
  String get tryAnotherKeywordOrEnableMore;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:782
  ///
  /// In en, this message translates to:
  /// **'Try original search'**
  String get tryOriginalSearch;

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:492
  ///
  /// In en, this message translates to:
  /// **'Try picking a local image if the release metadata is uncommon.'**
  String get tryPickingALocalImageIf;

  /// lib/features/settings/screens/audio_settings_screen.dart:307
  ///
  /// In en, this message translates to:
  /// **'Turn off 432 Hz tuning to use crossfade'**
  String get turnOff432HzTuningTo;

  /// lib/features/settings/screens/audio_settings_screen.dart:421
  ///
  /// In en, this message translates to:
  /// **'Turn off 432 Hz tuning to use crossfeed'**
  String get turnOff432HzTuningTo2;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1735
  ///
  /// In en, this message translates to:
  /// **'U16 — 2-byte subslots, LL|RR'**
  String get u162ByteSubslotsLlRr;

  /// lib/features/settings/screens/equalizer_screen.dart:2415
  ///
  /// In en, this message translates to:
  /// **'{arg1}  •  {valueLabel}'**
  String u2022(Object arg1, Object valueLabel);

  /// lib/features/settings/screens/equalizer_screen.dart:2380
  ///
  /// In en, this message translates to:
  /// **'{arg1}  •  {gainLabel}'**
  String u20223(Object arg1, Object gainLabel);

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:524
  ///
  /// In en, this message translates to:
  /// **' • {arg1}-bit'**
  String u2022Bit(Object arg1);

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1733
  ///
  /// In en, this message translates to:
  /// **'U32 — 4-byte subslots, LLLL|RRRR (legacy)'**
  String get u324ByteSubslotsLlllRrrr;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1737
  ///
  /// In en, this message translates to:
  /// **'U8 — byte-interleaved LRLR'**
  String get u8ByteInterleavedLrlr;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1758
  ///
  /// In en, this message translates to:
  /// **'U8 — byte-interleaved, recommended default'**
  String get u8ByteInterleavedRecommendedDefault;

  /// lib/features/settings/screens/settings_screen.dart:138
  ///
  /// In en, this message translates to:
  /// **'UAC2 and equalizer'**
  String get uac2AndEqualizer;

  /// lib/features/settings/screens/uac2_settings_screen.dart:189
  ///
  /// In en, this message translates to:
  /// **'UAC2 is not available on this platform'**
  String get uac2IsNotAvailableOnThis;

  /// lib/widgets/uac2/uac2_device_selector.dart:20
  ///
  /// In en, this message translates to:
  /// **'UAC2 not available on this platform'**
  String get uac2NotAvailableOnThisPlatform;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:162
  ///
  /// In en, this message translates to:
  /// **'UAC2 Preferences'**
  String get uac2Preferences;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1456
  ///
  /// In en, this message translates to:
  /// **'UAC2 preferences reset successfully'**
  String get uac2PreferencesResetSuccessfully;

  /// lib/features/settings/screens/settings_screen.dart:198
  ///
  /// In en, this message translates to:
  /// **'UI Customization'**
  String get uiCustomization;

  /// lib/features/settings/screens/orbit_settings_screen.dart:166
  ///
  /// In en, this message translates to:
  /// **'Ultra'**
  String get ultra;

  /// lib/providers/update_check_provider.dart:177
  ///
  /// In en, this message translates to:
  /// **'Unable to check for updates right now.'**
  String get unableToCheckForUpdatesRight;

  /// lib/features/settings/screens/app_info_settings_screen.dart:300
  ///
  /// In en, this message translates to:
  /// **'Unable to load patch notes right now.'**
  String get unableToLoadPatchNotesRight;

  /// lib/features/settings/screens/library_settings_screen.dart:220
  ///
  /// In en, this message translates to:
  /// **'Unable to open All Files Access settings'**
  String get unableToOpenAllFilesAccess;

  /// lib/features/settings/screens/library_settings_screen.dart:199
  ///
  /// In en, this message translates to:
  /// **'Unable to open battery optimization settings'**
  String get unableToOpenBatteryOptimizationSettings;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1473
  ///
  /// In en, this message translates to:
  /// **'{featureName} Unavailable'**
  String unavailable(Object featureName);

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1157
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get unavailable2;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1037
  ///
  /// In en, this message translates to:
  /// **'{arg1} underruns'**
  String underruns(Object arg1);

  /// lib/features/favorites/screens/favorites_screen.dart:63
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// lib/features/favorites/screens/favorites_screen.dart:173
  ///
  /// In en, this message translates to:
  /// **'Unfavorite'**
  String get unfavorite;

  /// lib/features/favorites/screens/favorites_screen.dart:273
  ///
  /// In en, this message translates to:
  /// **'Unfavorite selected'**
  String get unfavoriteSelected;

  /// lib/features/milestone/screens/milestones_screen.dart:379
  ///
  /// In en, this message translates to:
  /// **'Unique Artists'**
  String get uniqueArtists;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:486
  ///
  /// In en, this message translates to:
  /// **'Universal compatibility'**
  String get universalCompatibility;

  /// lib/features/albums/screens/album_detail_screen.dart:950
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// lib/data/repositories/recently_played_repository.dart:588
  ///
  /// In en, this message translates to:
  /// **'Unknown Album'**
  String get unknownAlbum;

  /// lib/data/repositories/recently_played_repository.dart:578
  ///
  /// In en, this message translates to:
  /// **'Unknown Artist'**
  String get unknownArtist;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:1015
  ///
  /// In en, this message translates to:
  /// **'Unknown bitrate'**
  String get unknownBitrate;

  /// lib/features/search/providers/global_search_provider.dart:106
  ///
  /// In en, this message translates to:
  /// **'Unknown Folder'**
  String get unknownFolder;

  /// l10n pass: user-visible service error
  ///
  /// In en, this message translates to:
  /// **'Unknown Last.fm error'**
  String get unknownLastFmError;

  /// lib/services/playlist_service.dart:688
  ///
  /// In en, this message translates to:
  /// **'Unknown Title'**
  String get unknownTitle;

  /// lib/features/player/widgets/online_lyrics_search_sheet.dart:1051
  ///
  /// In en, this message translates to:
  /// **'Unknown Track'**
  String get unknownTrack;

  /// lib/features/milestone/screens/milestones_screen.dart:316
  ///
  /// In en, this message translates to:
  /// **'{unlocked} / {arg1} unlocked'**
  String unlocked(Object unlocked, Object arg1);

  /// lib/features/settings/screens/settings_screen.dart:255
  ///
  /// In en, this message translates to:
  /// **'{_milestonesUnlocked} / {arg1} unlocked'**
  String unlocked3(Object _milestonesUnlocked, Object arg1);

  /// lib/widgets/uac2/iso_volume_popup.dart:260
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get unmute;

  /// lib/features/settings/screens/uac2_settings_screen.dart:678
  ///
  /// In en, this message translates to:
  /// **'Unreported'**
  String get unreported;

  /// lib/features/player/screens/lyrics_sync_screen.dart:586
  ///
  /// In en, this message translates to:
  /// **'Unsaved Changes'**
  String get unsavedChanges;

  /// lib/features/queue/screens/queue_screen.dart:141
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get upNext;

  /// lib/features/queue/screens/queue_screen.dart:419
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} upcoming song} other{{count} upcoming songs}}'**
  String upcomingSong(int count);

  /// lib/features/menu/screens/menu_screen.dart:1247
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// lib/features/menu/screens/menu_screen.dart:1226
  ///
  /// In en, this message translates to:
  /// **'Update Available'**
  String get updateAvailable;

  /// lib/features/settings/screens/app_info_settings_screen.dart:85
  ///
  /// In en, this message translates to:
  /// **'Update available on the Play Store.'**
  String get updateAvailableOnThePlayStore;

  /// lib/features/menu/screens/menu_screen.dart:1269
  ///
  /// In en, this message translates to:
  /// **'Update notice hidden.'**
  String get updateNoticeHidden;

  /// GitHub update banner for stable releases.
  ///
  /// In en, this message translates to:
  /// **'A newer Flick build is available on GitHub.'**
  String get aNewerFlickBuildOnGithub;

  /// GitHub update banner title for pre-releases.
  ///
  /// In en, this message translates to:
  /// **'Beta Update Available'**
  String get betaUpdateAvailable;

  /// Explains that the offered beta build is for testing.
  ///
  /// In en, this message translates to:
  /// **'A pre-release build is available for testing.'**
  String get betaUpdateSubtitle;

  /// Action label for downloading a pre-release APK.
  ///
  /// In en, this message translates to:
  /// **'Download Beta'**
  String get downloadBetaUpdate;

  /// Subtitle for downloading a pre-release APK.
  ///
  /// In en, this message translates to:
  /// **'Get the beta build from GitHub.'**
  String get getBetaUpdate;

  /// Toast shown when a GitHub update is available.
  ///
  /// In en, this message translates to:
  /// **'Update available on GitHub.'**
  String get updateAvailableOnGithub;

  /// Settings section for choosing stable or beta updates.
  ///
  /// In en, this message translates to:
  /// **'Update Channel'**
  String get updateChannel;

  /// Update channel option for stable releases only.
  ///
  /// In en, this message translates to:
  /// **'Stable releases'**
  String get updateChannelStable;

  /// Explains the stable update channel.
  ///
  /// In en, this message translates to:
  /// **'Only offer fully released Flick builds.'**
  String get updateChannelStableSubtitle;

  /// Update channel option for pre-releases only.
  ///
  /// In en, this message translates to:
  /// **'Pre-releases'**
  String get updateChannelBeta;

  /// Explains the beta update channel.
  ///
  /// In en, this message translates to:
  /// **'Only offer beta builds for testing.'**
  String get updateChannelBetaSubtitle;

  /// Update channel option for both release types.
  ///
  /// In en, this message translates to:
  /// **'Stable and pre-releases'**
  String get updateChannelBoth;

  /// Explains the combined update channel.
  ///
  /// In en, this message translates to:
  /// **'Show update notices for both channels.'**
  String get updateChannelBothSubtitle;

  /// lib/features/playlists/screens/playlist_detail_screen.dart:438
  ///
  /// In en, this message translates to:
  /// **'Updated {arg1}'**
  String updated(Object arg1);

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:150
  ///
  /// In en, this message translates to:
  /// **'Updated album art for \"{arg1}\".'**
  String updatedAlbumArtFor(Object arg1);

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:151
  ///
  /// In en, this message translates to:
  /// **'Updated album art for \"{arg1}\".'**
  String updatedAlbumArtFor2(Object arg1);

  /// lib/features/settings/screens/app_info_settings_screen.dart:602
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get updates;

  /// lib/features/settings/screens/settings_screen.dart:267
  ///
  /// In en, this message translates to:
  /// **'Updates, about, and support'**
  String get updatesAboutAndSupport;

  /// lib/features/settings/screens/logs_screen.dart:132
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get upload;

  /// lib/features/settings/screens/logs_screen.dart:156
  ///
  /// In en, this message translates to:
  /// **'Upload failed ({arg1}).'**
  String uploadFailed(Object arg1);

  /// lib/features/settings/screens/logs_screen.dart:159
  ///
  /// In en, this message translates to:
  /// **'Upload failed: {e}'**
  String uploadFailed2(Object e);

  /// lib/features/settings/screens/logs_screen.dart:128
  ///
  /// In en, this message translates to:
  /// **'Upload logs as a link?'**
  String get uploadLogsAsALink;

  /// lib/features/settings/screens/network_server_edit_screen.dart:81
  ///
  /// In en, this message translates to:
  /// **'UPnP / DLNA'**
  String get upnpDlna;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:1010
  ///
  /// In en, this message translates to:
  /// **'URB Packet'**
  String get urbPacket;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:867
  ///
  /// In en, this message translates to:
  /// **'URB Transfer'**
  String get urbTransfer;

  /// lib/models/song.dart:330
  ///
  /// In en, this message translates to:
  /// **'Urban Echoes'**
  String get urbanEchoes;

  /// lib/features/settings/screens/privacy_policy_screen.dart:56
  ///
  /// In en, this message translates to:
  /// **'USB Audio Class 2.0 devices (external DACs/AMPs) are accessed locally for bit-perfect audio playback. No USB device information is transmitted externally.'**
  String get usbAudioClass20Devices;

  /// lib/widgets/uac2/uac2_device_selector.dart:36
  ///
  /// In en, this message translates to:
  /// **'USB Audio Device'**
  String get usbAudioDevice;

  /// lib/features/settings/screens/uac2_settings_screen.dart:66
  ///
  /// In en, this message translates to:
  /// **'USB Audio Devices'**
  String get usbAudioDevices;

  /// lib/widgets/uac2/uac2_error_notification.dart:55
  ///
  /// In en, this message translates to:
  /// **'USB Audio Error'**
  String get usbAudioError;

  /// lib/features/settings/screens/audio_settings_screen.dart:49
  ///
  /// In en, this message translates to:
  /// **'USB Audio (UAC2)'**
  String get usbAudioUac2;

  /// lib/features/player/widgets/bit_perfect_indicator.dart
  ///
  /// In en, this message translates to:
  /// **'USB buffer delay'**
  String get usbBufferDelay;

  /// lib/features/player/widgets/bit_perfect_indicator.dart
  ///
  /// In en, this message translates to:
  /// **'≈ {ms} ms'**
  String usbBufferDelayEstimate(int ms);

  /// lib/features/player/widgets/bit_perfect_indicator.dart
  ///
  /// In en, this message translates to:
  /// **'Estimated audio queued in Flick\'s USB buffer. Excludes Android processing, USB transfer and DAC latency.'**
  String get usbBufferDelayNote;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:522
  ///
  /// In en, this message translates to:
  /// **'USB DAC auto bit-perfect offers reset.'**
  String get usbDacAutoBitPerfectOffers;

  /// lib/features/settings/screens/support_flick_screen.dart:175
  ///
  /// In en, this message translates to:
  /// **'USB DACs, headphones, and reference gear to test and improve playback quality.'**
  String get usbDacsHeadphonesAndReferenceGear;

  /// lib/features/settings/screens/privacy_policy_screen.dart:54
  ///
  /// In en, this message translates to:
  /// **'USB Device Access'**
  String get usbDeviceAccess;

  /// lib/features/folders/screens/folders_screen.dart:781
  ///
  /// In en, this message translates to:
  /// **'USB not connected'**
  String get usbNotConnected;

  /// lib/widgets/uac2/uac2_volume_control.dart:162
  ///
  /// In en, this message translates to:
  /// **'USB Route Volume'**
  String get usbRouteVolume;

  /// lib/features/settings/screens/library_settings_screen.dart:1244
  ///
  /// In en, this message translates to:
  /// **'USB storage not connected'**
  String get usbStorageNotConnected;

  /// lib/features/player/widgets/player_action_button_row.dart:726
  ///
  /// In en, this message translates to:
  /// **'USB Volume'**
  String get usbVolume;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:125
  ///
  /// In en, this message translates to:
  /// **'USB Volume in Settings'**
  String get usbVolumeInSettings;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart:113
  ///
  /// In en, this message translates to:
  /// **'USB Volume on Home'**
  String get usbVolumeOnHome;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1250
  ///
  /// In en, this message translates to:
  /// **'Use a fixed 48kHz/16bit output for better compatibility'**
  String get useAFixed48khz16bitOutput;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:682
  ///
  /// In en, this message translates to:
  /// **'Use AAudio directly. Lowest latency on Android 8.1 and newer.'**
  String get useAaudioDirectlyLowestLatencyOn;

  /// lib/features/settings/screens/widget_settings_screen.dart:519
  ///
  /// In en, this message translates to:
  /// **'Use album art as background'**
  String get useAlbumArtAsBackground;

  /// lib/features/player/widgets/inline_lyrics_panel.dart:225
  ///
  /// In en, this message translates to:
  /// **'Use Auto Source'**
  String get useAutoSource;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1335
  ///
  /// In en, this message translates to:
  /// **'Use Current Time'**
  String get useCurrentTime;

  /// lib/features/player/widgets/inline_lyrics_panel.dart:214
  ///
  /// In en, this message translates to:
  /// **'Use Existing File'**
  String get useExistingFile;

  /// lib/features/player/screens/lyrics_sync_screen.dart:712
  ///
  /// In en, this message translates to:
  /// **'- \"Use Existing File\" in the lyrics panel links an `.lrc`, `.txt`, or `.xml` file.\n- If some lines are not stamped, Flick fills their times automatically.\n- Save writes beside the song when possible, otherwise Flick stores a linked copy.'**
  String get useExistingFileInTheLyrics;

  /// lib/features/settings/screens/library_settings_screen.dart:1870
  ///
  /// In en, this message translates to:
  /// **'Use filesystem-level scanning instead of MediaStore for full tag accuracy'**
  String get useFilesystemLevelScanningInsteadOf;

  /// lib/features/player/screens/lyrics_sync_screen.dart:418
  ///
  /// In en, this message translates to:
  /// **'Use mm:ss.cc, e.g. 01:23.45'**
  String get useMmSsCcEG;

  /// lib/features/settings/screens/lyrics_settings_screen.dart:27
  ///
  /// In en, this message translates to:
  /// **'Use the current audio file\'s name when saving lyrics internally'**
  String get useTheCurrentAudioFileS;

  /// lib/models/album_color_mode.dart:33
  ///
  /// In en, this message translates to:
  /// **'Use the default monochrome theme.'**
  String get useTheDefaultMonochromeTheme;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1241
  ///
  /// In en, this message translates to:
  /// **'Use the highest fixed output rate and bit depth available'**
  String get useTheHighestFixedOutputRate;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:702
  ///
  /// In en, this message translates to:
  /// **'Use the legacy OpenSL ES backend. Troubleshooting fallback for older or problematic devices.'**
  String get useTheLegacyOpenslEsBackend;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:116
  ///
  /// In en, this message translates to:
  /// **'Use the list songs browser'**
  String get useTheListSongsBrowser;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:104
  ///
  /// In en, this message translates to:
  /// **'Use the orbital songs browser'**
  String get useTheOrbitalSongsBrowser;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:399
  ///
  /// In en, this message translates to:
  /// **'Bypass supported software processing and request the direct USB path, preserving the original digital signal for an external DAC.'**
  String get useTheVerifiedDirectUsbPath;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:740
  ///
  /// In en, this message translates to:
  /// **'User Token'**
  String get userToken;

  /// lib/features/settings/screens/network_server_edit_screen.dart:450
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// lib/features/settings/screens/library_settings_screen.dart:251
  ///
  /// In en, this message translates to:
  /// **'Using {arg1}'**
  String using(Object arg1);

  /// lib/features/settings/screens/library_settings_screen.dart:307
  ///
  /// In en, this message translates to:
  /// **'Using {arg1}'**
  String using2(Object arg1);

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:490
  ///
  /// In en, this message translates to:
  /// **'Variable bitrate, low latency'**
  String get variableBitrateLowLatency;

  /// lib/data/repositories/song_repository.dart:637
  ///
  /// In en, this message translates to:
  /// **'Various Artists'**
  String get variousArtists2;

  /// lib/models/song.dart:339
  ///
  /// In en, this message translates to:
  /// **'Velvet Noir'**
  String get velvetNoir;

  /// lib/features/settings/screens/uac2_settings_screen.dart:489
  ///
  /// In en, this message translates to:
  /// **'Vendor ID'**
  String get vendorId;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:379
  ///
  /// In en, this message translates to:
  /// **'Verbose Dart, Rust, and crash logs'**
  String get verboseDartRustAndCrashLogs;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:704
  ///
  /// In en, this message translates to:
  /// **'Check result'**
  String get verified;

  /// lib/features/settings/screens/app_info_settings_screen.dart:454
  ///
  /// In en, this message translates to:
  /// **'Version {kAppVersion}'**
  String version(Object kAppVersion);

  /// lib/features/whats_new/widgets/whats_new_bottom_sheet.dart:126
  ///
  /// In en, this message translates to:
  /// **'Version {arg1}'**
  String version2(Object arg1);

  /// lib/features/settings/screens/visualizer_settings_screen.dart:71
  ///
  /// In en, this message translates to:
  /// **'Vertical bars — classic spectrum analyzer'**
  String get verticalBarsClassicSpectrumAnalyzer;

  /// lib/models/progress_bar_style.dart:25
  ///
  /// In en, this message translates to:
  /// **'Vertical bars that animate across the screen.'**
  String get verticalBarsThatAnimateAcrossThe;

  /// lib/features/settings/screens/orbit_settings_screen.dart:38
  ///
  /// In en, this message translates to:
  /// **'Vertical Position'**
  String get verticalPosition;

  /// lib/models/album_color_mode.dart:26
  ///
  /// In en, this message translates to:
  /// **'Vibrant'**
  String get vibrant;

  /// lib/features/songs/screens/songs_screen.dart
  ///
  /// In en, this message translates to:
  /// **'View as grid'**
  String get viewAsGrid;

  /// lib/features/songs/screens/songs_screen.dart
  ///
  /// In en, this message translates to:
  /// **'View as list'**
  String get viewAsList;

  /// lib/features/player/widgets/song_actions_sheet.dart:286
  ///
  /// In en, this message translates to:
  /// **'View Metadata'**
  String get viewMetadata;

  /// lib/features/settings/screens/app_info_settings_screen.dart:679
  ///
  /// In en, this message translates to:
  /// **'View Onboarding'**
  String get viewOnboarding;

  /// lib/features/albums/screens/album_detail_screen.dart:265
  ///
  /// In en, this message translates to:
  /// **'View queue'**
  String get viewQueue;

  /// lib/features/settings/screens/bottom_bar_settings_screen.dart:36
  ///
  /// In en, this message translates to:
  /// **'Visualizer'**
  String get visualizer;

  /// No description provided for @visualizerAlbumColorsDescription.
  ///
  /// In en, this message translates to:
  /// **'Follow the album cover colors; monochrome when unavailable'**
  String get visualizerAlbumColorsDescription;

  /// No description provided for @visualizerAnimationsOffApp.
  ///
  /// In en, this message translates to:
  /// **'Animations are off in Flick. Turn them on in Settings → Interface → Animations to animate the visualizer.'**
  String get visualizerAnimationsOffApp;

  /// No description provided for @visualizerAnimationsOffSystem.
  ///
  /// In en, this message translates to:
  /// **'“Remove animations” is on in Android accessibility settings. The visualizer stays still until animations are turned back on.'**
  String get visualizerAnimationsOffSystem;

  /// No description provided for @visualizerAnimationsOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Visualizer is paused'**
  String get visualizerAnimationsOffTitle;

  /// No description provided for @visualizerUnavailableBitPerfectTitle.
  ///
  /// In en, this message translates to:
  /// **'Visualizer unavailable in bit-perfect mode'**
  String get visualizerUnavailableBitPerfectTitle;

  /// No description provided for @visualizerUnavailableBitPerfectBody.
  ///
  /// In en, this message translates to:
  /// **'Bit-perfect mode bypasses processing on the direct USB path, so there is no processed stream to analyze. Switch to Flick\'s High Quality Engine to use the live visualizer.'**
  String get visualizerUnavailableBitPerfectBody;

  /// No description provided for @visualizerSwitchToHighQuality.
  ///
  /// In en, this message translates to:
  /// **'Switch to Flick\'s High Quality Engine'**
  String get visualizerSwitchToHighQuality;

  /// No description provided for @visualizerKeepBitPerfect.
  ///
  /// In en, this message translates to:
  /// **'Keep bit-perfect'**
  String get visualizerKeepBitPerfect;

  /// No description provided for @visualizerSourceLiveFft.
  ///
  /// In en, this message translates to:
  /// **'Source: Live FFT (Rust)'**
  String get visualizerSourceLiveFft;

  /// No description provided for @visualizerSourceRustBody.
  ///
  /// In en, this message translates to:
  /// **'Computed from Flick\'s High Quality Engine PCM stream. No microphone permission is needed.'**
  String get visualizerSourceRustBody;

  /// No description provided for @visualizerSourceLiveAndroid.
  ///
  /// In en, this message translates to:
  /// **'Source: Live (Android)'**
  String get visualizerSourceLiveAndroid;

  /// No description provided for @visualizerSourceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Source: Unavailable'**
  String get visualizerSourceUnavailable;

  /// No description provided for @visualizerSourceDsdUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Source: Unavailable for DSD'**
  String get visualizerSourceDsdUnavailable;

  /// No description provided for @visualizerStandardMicTitle.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission needed'**
  String get visualizerStandardMicTitle;

  /// No description provided for @visualizerStandardMicBody.
  ///
  /// In en, this message translates to:
  /// **'Android\'s visualizer reads the output mix from Standard (just_audio). Flick does not record or store audio. Flick\'s High Quality Engine uses Flick\'s own FFT and does not need this permission.'**
  String get visualizerStandardMicBody;

  /// No description provided for @visualizerUnavailableDsdTitle.
  ///
  /// In en, this message translates to:
  /// **'Visualizer unavailable for DSD'**
  String get visualizerUnavailableDsdTitle;

  /// No description provided for @visualizerUnavailableDsdBody.
  ///
  /// In en, this message translates to:
  /// **'Native and DoP DSD are sent directly to your DAC, so there is no PCM stream to analyze. The visualizer returns for PCM tracks.'**
  String get visualizerUnavailableDsdBody;

  /// No description provided for @visualizerPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission was denied. Android\'s visualizer cannot read the Standard (just_audio) output without it.'**
  String get visualizerPermissionDenied;

  /// No description provided for @visualizerPausedBitPerfect.
  ///
  /// In en, this message translates to:
  /// **'Visualizer paused in bit-perfect mode.'**
  String get visualizerPausedBitPerfect;

  /// No description provided for @visualizerPausedDsd.
  ///
  /// In en, this message translates to:
  /// **'Visualizer paused for DSD playback.'**
  String get visualizerPausedDsd;

  /// No description provided for @visualizerBlocks.
  ///
  /// In en, this message translates to:
  /// **'Fading Blocks'**
  String get visualizerBlocks;

  /// No description provided for @visualizerBlocksDescription.
  ///
  /// In en, this message translates to:
  /// **'Segmented bars with softly fading trails'**
  String get visualizerBlocksDescription;

  /// No description provided for @visualizerColors.
  ///
  /// In en, this message translates to:
  /// **'Colors'**
  String get visualizerColors;

  /// No description provided for @visualizerMonochrome.
  ///
  /// In en, this message translates to:
  /// **'Monochrome'**
  String get visualizerMonochrome;

  /// No description provided for @visualizerMonochromeDescription.
  ///
  /// In en, this message translates to:
  /// **'White and gray, independent of the album cover'**
  String get visualizerMonochromeDescription;

  /// No description provided for @visualizerRainbow.
  ///
  /// In en, this message translates to:
  /// **'Rainbow'**
  String get visualizerRainbow;

  /// No description provided for @visualizerRainbowDescription.
  ///
  /// In en, this message translates to:
  /// **'A spectrum of colors across the visualizer'**
  String get visualizerRainbowDescription;

  /// lib/features/settings/screens/orbit_settings_screen.dart:174
  ///
  /// In en, this message translates to:
  /// **'Visuals'**
  String get visuals;

  /// lib/features/player/widgets/bit_perfect_indicator.dart:646
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get volume;

  /// lib/features/settings/screens/uac2_settings_screen.dart:95
  ///
  /// In en, this message translates to:
  /// **'Volume Control'**
  String get volumeControl;

  /// lib/features/settings/screens/playback_display_settings_screen.dart:245
  ///
  /// In en, this message translates to:
  /// **'Volume dips while notification sounds play'**
  String get volumeDipsWhileNotificationSoundsPlay;

  /// lib/features/player/widgets/volume_bottom_sheet.dart:112
  ///
  /// In en, this message translates to:
  /// **'Volume is fixed during bit-perfect passthrough because USB hardware volume is unavailable in Flick. Use the device controls, or play PCM with bit-perfect disabled for software volume.'**
  String get volumeIsFixedWhileBitPerfect;

  /// lib/widgets/uac2/uac2_volume_control.dart:236
  ///
  /// In en, this message translates to:
  /// **'Volume is fixed during bit-perfect passthrough because USB hardware volume is unavailable in Flick. Use the device controls, or play PCM with bit-perfect disabled for software volume.'**
  String get volumeIsFixedWhileBitPerfect2;

  /// Direct USB route notice; registration does not prove streaming or DAC output rate.
  ///
  /// In en, this message translates to:
  /// **'A direct USB DAC is registered. Direct USB bypasses Android\'s mixer and system volume. The format shown is requested content format, not a measured DAC output rate.'**
  String get directUsbFormatNotice;

  /// Shown after a DAC control failure; Play retries a low verified hardware volume without requiring a slider gesture.
  ///
  /// In en, this message translates to:
  /// **'The DAC volume could not be confirmed. Press Play to retry at a low level. If it still fails, reconnect the DAC.'**
  String get usbVolumeSafetyPaused;

  /// USB control capability notice, without claiming the DAC physically lacks volume controls or software gain is active.
  ///
  /// In en, this message translates to:
  /// **'USB hardware volume is unavailable in Flick. During bit-perfect passthrough, use the device\'s physical controls. For software volume, play PCM with bit-perfect disabled.'**
  String get usbHardwareVolumeUnavailable;

  /// Native USB volume discovery/control error in audio diagnostics.
  ///
  /// In en, this message translates to:
  /// **'USB hardware volume: {reason}'**
  String usbHardwareVolumeError(String reason);

  /// lib/features/menu/screens/menu_screen.dart:3200
  ///
  /// In en, this message translates to:
  /// **'{arg1}w ago'**
  String wAgo(Object arg1);

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:978
  ///
  /// In en, this message translates to:
  /// **'Waiting for browser authorization...'**
  String get waitingForBrowserAuthorization;

  /// lib/features/settings/screens/uac2_preferences_screen.dart:1110
  ///
  /// In en, this message translates to:
  /// **'Waiting for playback'**
  String get waitingForPlayback;

  /// lib/features/albums/widgets/identify_album_sheet.dart:537
  ///
  /// In en, this message translates to:
  /// **'was: {arg1}'**
  String was(Object arg1);

  /// lib/features/settings/screens/visualizer_settings_screen.dart:86
  ///
  /// In en, this message translates to:
  /// **'Wave'**
  String get wave;

  /// lib/models/progress_bar_style.dart:16
  ///
  /// In en, this message translates to:
  /// **'Waveform'**
  String get waveform;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Waveform Height'**
  String get waveformHeight;

  /// lib/features/settings/screens/ui_customization_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Adjust how tall the waveform bars appear.'**
  String get waveformHeightDescription;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'Waveform seekbar'**
  String get waveformSeekbar;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:926
  ///
  /// In en, this message translates to:
  /// **'We’ll keep the best-quality version in each group (prefers album art, then highest bitrate) and remove {count, plural, =1{{count} copy} other{{count} copies}}. Files on disk are not deleted.'**
  String weLlKeepTheBestQuality(int count);

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:878
  ///
  /// In en, this message translates to:
  /// **'We’ll keep your {kept, plural, =1{{kept} checked version} other{{kept} checked versions}} and remove the other {removed, plural, =1{{removed} copy} other{{removed} copies}} from your library. Audio files on disk are not deleted.'**
  String weLlKeepYourCheckedVersion(int kept, int removed);

  /// lib/features/settings/screens/network_server_edit_screen.dart:73
  ///
  /// In en, this message translates to:
  /// **'WebDAV'**
  String get webdav;

  /// lib/data/repositories/recently_played_repository.dart:15
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// lib/features/milestone/widgets/streak_popup.dart:93
  ///
  /// In en, this message translates to:
  /// **'Welcome back — let\'s start a streak.'**
  String get welcomeBackLetSStartA;

  /// lib/features/menu/screens/menu_screen.dart:305
  ///
  /// In en, this message translates to:
  /// **'Welcome to Flick!'**
  String get welcomeToFlick;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'What it shows'**
  String get whatItShows;

  /// lib/features/whats_new/widgets/whats_new_bottom_sheet.dart:22
  ///
  /// In en, this message translates to:
  /// **'What\'s New'**
  String get whatSNew;

  /// lib/features/manual/data/manual_data.dart
  ///
  /// In en, this message translates to:
  /// **'When bit-perfect output is active, a capsule shows the sample rate and bit depth being sent to your DAC.'**
  String get whenBitPerfectOutputIs;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:529
  ///
  /// In en, this message translates to:
  /// **'When you play over Bluetooth, Android negotiates the codec with your headphones or speaker.'**
  String get whenYouPlayOverBluetoothAndroid;

  /// lib/features/player/screens/lyrics_sync_screen.dart:491
  ///
  /// In en, this message translates to:
  /// **'Where should the .lrc file be saved?'**
  String get whereShouldTheLrcFileBe;

  /// lib/features/settings/screens/orbit_settings_screen.dart:39
  ///
  /// In en, this message translates to:
  /// **'Where the focal song sits vertically'**
  String get whereTheFocalSongSitsVertically;

  /// lib/features/settings/screens/support_flick_screen.dart:161
  ///
  /// In en, this message translates to:
  /// **'Where Your Money Goes'**
  String get whereYourMoneyGoes;

  /// lib/models/song.dart:371
  ///
  /// In en, this message translates to:
  /// **'Whisper World'**
  String get whisperWorld;

  /// lib/models/song.dart:366
  ///
  /// In en, this message translates to:
  /// **'Whispered Secrets'**
  String get whisperedSecrets;

  /// lib/features/settings/screens/widget_settings_screen.dart:267
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get white;

  /// lib/features/songs/widgets/album_art_picker_bottom_sheet.dart:404
  ///
  /// In en, this message translates to:
  /// **'Whole album'**
  String get wholeAlbum;

  /// lib/features/settings/screens/support_flick_screen.dart:131
  ///
  /// In en, this message translates to:
  /// **'Why Donate'**
  String get whyDonate;

  /// lib/features/settings/screens/equalizer_screen.dart:3493
  ///
  /// In en, this message translates to:
  /// **'{amount}% wide'**
  String wide(Object amount);

  /// lib/features/settings/screens/settings_screen.dart:222
  ///
  /// In en, this message translates to:
  /// **'Widgets'**
  String get widgets;

  /// lib/features/settings/screens/equalizer_screen.dart:3667
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get width;

  /// lib/models/song.dart:380
  ///
  /// In en, this message translates to:
  /// **'Wild Weather'**
  String get wildWeather;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:1531
  ///
  /// In en, this message translates to:
  /// **'Will be removed'**
  String get willBeRemoved;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:647
  ///
  /// In en, this message translates to:
  /// **'Will keep'**
  String get willKeep;

  /// lib/features/settings/screens/uac2_settings_screen.dart:927
  ///
  /// In en, this message translates to:
  /// **'Wired output'**
  String get wiredOutput;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1558
  ///
  /// In en, this message translates to:
  /// **'Word {arg1} · \"{arg2}\"'**
  String word(Object arg1, Object arg2);

  /// lib/features/player/screens/lyrics_sync_screen.dart:1788
  ///
  /// In en, this message translates to:
  /// **'Word {arg1} · \"{token}\"'**
  String word2(Object arg1, Object token);

  /// lib/features/player/screens/lyrics_sync_screen.dart:903
  ///
  /// In en, this message translates to:
  /// **'Word Sync'**
  String get wordSync;

  /// lib/features/player/screens/lyrics_sync_screen.dart:670
  ///
  /// In en, this message translates to:
  /// **'Word Sync mode (karaoke)'**
  String get wordSyncModeKaraoke;

  /// lib/features/player/screens/lyrics_sync_screen.dart:1678
  ///
  /// In en, this message translates to:
  /// **'Word Timeline · Line {arg1}'**
  String wordTimelineLine(Object arg1);

  /// lib/features/settings/screens/settings_screen.dart:116
  ///
  /// In en, this message translates to:
  /// **'Wrap-around and queue behavior'**
  String get wrapAroundAndQueueBehavior;

  /// lib/features/settings/screens/queue_settings_screen.dart:48
  ///
  /// In en, this message translates to:
  /// **'Wrap-around Queue'**
  String get wrapAroundQueue;

  /// lib/features/albums/screens/album_detail_screen.dart:314
  ///
  /// In en, this message translates to:
  /// **'Write a description'**
  String get writeADescription;

  /// lib/features/player/widgets/speed_bottom_sheet.dart:64
  ///
  /// In en, this message translates to:
  /// **'{min}x'**
  String x(Object min);

  /// lib/features/player/widgets/speed_bottom_sheet.dart:83
  ///
  /// In en, this message translates to:
  /// **'{max}x'**
  String x2(Object max);

  /// lib/features/player/widgets/speed_bottom_sheet.dart:94
  ///
  /// In en, this message translates to:
  /// **'{currentSpeed}x'**
  String x3(Object currentSpeed);

  /// lib/features/menu/screens/menu_screen.dart:3205
  ///
  /// In en, this message translates to:
  /// **'{arg1}y ago'**
  String yAgo(Object arg1);

  /// lib/features/player/widgets/song_metadata_sheet.dart:72
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get year;

  /// Album sort option that orders albums by release year, newest first.
  ///
  /// In en, this message translates to:
  /// **'Release year'**
  String get releaseYear;

  /// lib/data/repositories/recently_played_repository.dart:17
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get yearly;

  /// lib/data/repositories/recently_played_repository.dart:285
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// lib/features/settings/screens/app_info_settings_screen.dart:168
  ///
  /// In en, this message translates to:
  /// **'You already have the latest Flick release'**
  String get youAlreadyHaveTheLatestFlick;

  /// lib/features/settings/screens/app_info_settings_screen.dart:167
  ///
  /// In en, this message translates to:
  /// **'You already have the latest Play Store release'**
  String get youAlreadyHaveTheLatestPlay;

  /// lib/features/settings/screens/bluetooth_settings_screen.dart:612
  ///
  /// In en, this message translates to:
  /// **'You can also change the codec in Android Developer Options under \"Bluetooth Audio Codec\".'**
  String get youCanAlsoChangeTheCodec;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:667
  ///
  /// In en, this message translates to:
  /// **'You customized which versions to keep. Nice — you\'re in control.'**
  String get youCustomizedWhichVersionsToKeep;

  /// lib/features/songs/screens/metadata_editor_screen.dart:564
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes. Are you sure you want to discard them?'**
  String get youHaveUnsavedChangesAreYou;

  /// lib/features/player/screens/lyrics_sync_screen.dart:590
  ///
  /// In en, this message translates to:
  /// **'You have unsaved lyric edits. Leave the Sync Studio without saving?'**
  String get youHaveUnsavedLyricEditsLeave;

  /// lib/widgets/common/offline_notice.dart:180
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get youReOffline;

  /// lib/widgets/common/offline_notice.dart:136
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Some online features may not work.'**
  String get youReOfflineSomeOnlineFeatures;

  /// lib/features/milestone/screens/milestones_screen.dart:619
  ///
  /// In en, this message translates to:
  /// **'You\'ve hit the threshold — keep it up!'**
  String get youVeHitTheThresholdKeep;

  /// lib/features/albums/screens/albums_screen.dart:333
  ///
  /// In en, this message translates to:
  /// **'Your collection at a glance'**
  String get yourCollectionAtAGlance;

  /// lib/features/playlists/screens/playlists_screen.dart:91
  ///
  /// In en, this message translates to:
  /// **'Your custom collections'**
  String get yourCustomCollections;

  /// lib/features/menu/screens/menu_screen.dart:1749
  ///
  /// In en, this message translates to:
  /// **'Your heaviest rotation right now'**
  String get yourHeaviestRotationRightNow;

  /// lib/features/menu/screens/menu_screen.dart:1429
  ///
  /// In en, this message translates to:
  /// **'Your latest library scans'**
  String get yourLatestLibraryScans;

  /// lib/features/songs/screens/songs_screen.dart:1883
  ///
  /// In en, this message translates to:
  /// **'Your Library'**
  String get yourLibrary;

  /// lib/features/artists/screens/artists_screen.dart:363
  ///
  /// In en, this message translates to:
  /// **'Your library at a glance'**
  String get yourLibraryAtAGlance;

  /// lib/features/settings/screens/duplicate_cleaner_screen.dart:274
  ///
  /// In en, this message translates to:
  /// **'Your library is tidy. We’ll let you know if new duplicates appear after the next scan.'**
  String get yourLibraryIsTidyWeLl;

  /// lib/features/recap/screens/listening_recap_screen.dart:249
  ///
  /// In en, this message translates to:
  /// **'Your listening history is still yours. Try loading it again.'**
  String get yourListeningHistoryIsStillYours;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:136
  ///
  /// In en, this message translates to:
  /// **'Your listens will remain on ListenBrainz, but Flick will stop submitting them.'**
  String get yourListensWillRemainOnListenbrainz;

  /// lib/features/settings/screens/logs_screen.dart:130
  ///
  /// In en, this message translates to:
  /// **'Your logs are uploaded to dpaste.com as an unlisted link that expires in 30 days. Anyone you share the link with can read them — logs may contain file paths and device details.'**
  String get yourLogsAreUploadedToDpaste;

  /// lib/data/repositories/recently_played_repository.dart:37
  ///
  /// In en, this message translates to:
  /// **'Your monthly recap needs a bit more listening time this month.'**
  String get yourMonthlyRecapNeedsABit;

  /// lib/features/recap/widgets/replay_sections.dart:111
  ///
  /// In en, this message translates to:
  /// **'Your most replayed track'**
  String get yourMostReplayedTrack;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:837
  ///
  /// In en, this message translates to:
  /// **'Your music is being scrobbled'**
  String get yourMusicIsBeingScrobbled;

  /// lib/features/settings/widgets/listenbrainz_settings_tile.dart:267
  ///
  /// In en, this message translates to:
  /// **'Your music is being submitted'**
  String get yourMusicIsBeingSubmitted;

  /// lib/features/recap/widgets/replay_poster.dart:108
  ///
  /// In en, this message translates to:
  /// **'Your music. On repeat.'**
  String get yourMusicOnRepeat;

  /// lib/widgets/common/engine_restart_notice.dart:54
  ///
  /// In en, this message translates to:
  /// **'Your new audio engine is ready. Restart Flick to apply it.'**
  String get yourNewAudioEngineIsReady;

  /// lib/features/recap/widgets/replay_poster.dart:183
  ///
  /// In en, this message translates to:
  /// **'Your next favorite is waiting.'**
  String get yourNextFavoriteIsWaiting;

  /// lib/features/recap/screens/listening_recap_screen.dart:295
  ///
  /// In en, this message translates to:
  /// **'Your next favorite\nis waiting.'**
  String get yourNextFavoriteNisWaiting;

  /// lib/features/menu/screens/menu_screen.dart:972
  ///
  /// In en, this message translates to:
  /// **'Your Playlists'**
  String get yourPlaylists;

  /// lib/features/settings/widgets/lastfm_settings_tile.dart:198
  ///
  /// In en, this message translates to:
  /// **'Your scrobbling history will remain on Last.fm, but Flick will stop sending scrobbles.'**
  String get yourScrobblingHistoryWillRemainOn;

  /// lib/features/menu/screens/menu_screen.dart:1420
  ///
  /// In en, this message translates to:
  /// **'Your session history'**
  String get yourSessionHistory;

  /// lib/data/repositories/recently_played_repository.dart:35
  ///
  /// In en, this message translates to:
  /// **'Your weekly recap appears once you start listening this week.'**
  String get yourWeeklyRecapAppearsOnceYou;

  /// Shown when a manual EQ preset import cannot be represented safely.
  ///
  /// In en, this message translates to:
  /// **'This preset uses unsupported values, filter types, or band counts.'**
  String get eqPresetUnsupportedSettings;

  /// No description provided for @eqPresetInvalidFilter.
  ///
  /// In en, this message translates to:
  /// **'Invalid filter line: {line}'**
  String eqPresetInvalidFilter(String line);

  /// No description provided for @eqPresetUnsupportedFilter.
  ///
  /// In en, this message translates to:
  /// **'Unsupported filter type: {type}'**
  String eqPresetUnsupportedFilter(String type);

  /// No description provided for @eqPresetDuplicateFilter.
  ///
  /// In en, this message translates to:
  /// **'Duplicate filter number: {number}'**
  String eqPresetDuplicateFilter(String number);

  /// No description provided for @eqPresetMissingGain.
  ///
  /// In en, this message translates to:
  /// **'Filter {number} is missing its gain value.'**
  String eqPresetMissingGain(String number);

  /// No description provided for @eqPresetValueAdjusted.
  ///
  /// In en, this message translates to:
  /// **'{field}: {value} adjusted to {adjusted}'**
  String eqPresetValueAdjusted(String field, String value, String adjusted);

  /// lib/data/repositories/recently_played_repository.dart:39
  ///
  /// In en, this message translates to:
  /// **'Your yearly recap fills in as you keep listening throughout the year.'**
  String get yourYearlyRecapFillsInAs;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Audio Analysis'**
  String get audioAnalysis;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Read-only measurements from the source file.'**
  String get audioAnalysisSubtitle;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Analyze track'**
  String get analyzeTrack;

  /// lib/features/player/widgets/audio_signal_report.dart
  ///
  /// In en, this message translates to:
  /// **'Measure levels, loudness, and spectrum from the source file. Playback and tags are not changed.'**
  String get analyzeTrackDescription;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Analyzing…'**
  String get audioAnalysisAnalyzing;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get audioAnalysisCancel;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Analysis cancelled.'**
  String get audioAnalysisCancelled;

  /// Status when a previous source analysis has not yet finished
  ///
  /// In en, this message translates to:
  /// **'Another track analysis is still running. Try again in a moment.'**
  String get audioAnalysisBusy;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Analyze again'**
  String get audioAnalysisRetry;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Analysis failed. The file may be unreadable.'**
  String get audioAnalysisFailed;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'This format is not supported by source analysis yet.'**
  String get audioAnalysisUnsupportedFormat;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Source analysis supports mono and stereo files only.'**
  String get audioAnalysisUnsupportedMultichannel;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Analysis is unavailable for this track.'**
  String get audioAnalysisUnavailable;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'No decodable audio stream was found.'**
  String get audioAnalysisNoAudioStream;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'The file could not be opened.'**
  String get audioAnalysisUnreadable;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'The file contains no audio samples.'**
  String get audioAnalysisNoSamples;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Source analysis is available for local files only.'**
  String get audioAnalysisLocalOnly;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'CUE tracks are not supported yet. Analyze the source file instead.'**
  String get audioAnalysisCueUnsupported;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Files opened through a document provider cannot be analyzed.'**
  String get audioAnalysisDocumentProviderUnsupported;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get audioAnalysisFileSection;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Levels'**
  String get audioAnalysisLevelsSection;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Loudness'**
  String get audioAnalysisLoudnessSection;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Silence'**
  String get audioAnalysisSilenceSection;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'ReplayGain'**
  String get audioAnalysisReplayGainSection;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Spectrogram'**
  String get audioAnalysisSpectrogramSection;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Decoded duration'**
  String get audioAnalysisDuration;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'File size'**
  String get audioAnalysisFileSize;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Peak'**
  String get audioAnalysisPeak;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'RMS'**
  String get audioAnalysisRms;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Crest factor'**
  String get audioAnalysisCrest;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get audioAnalysisBalance;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Side / mid'**
  String get audioAnalysisSideMid;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Integrated loudness'**
  String get audioAnalysisIntegratedLoudness;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Loudness range'**
  String get audioAnalysisLoudnessRange;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'True peak'**
  String get audioAnalysisTruePeak;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'True-peak headroom'**
  String get audioAnalysisHeadroom;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Dynamic range (est.)'**
  String get audioAnalysisDynamicRange;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Suggested track gain'**
  String get audioAnalysisSuggestedGain;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'For a {target} LUFS target; informational only, never applied.'**
  String audioAnalysisSuggestedGainTarget(String target);

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Sample clipping check'**
  String get audioAnalysisClipping;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get audioAnalysisClippingNone;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sample at or above full scale} other{{count} samples at or above full scale}}'**
  String audioAnalysisClippingCount(int count);

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Leading silence'**
  String get audioAnalysisLeadingSilence;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Trailing silence'**
  String get audioAnalysisTrailingSilence;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'The entire track is below the silence threshold (−60 dBFS).'**
  String get audioAnalysisAllSilent;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Tag gain'**
  String get audioAnalysisReplayGainTag;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Tag peak'**
  String get audioAnalysisReplayGainPeak;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'No ReplayGain tag'**
  String get audioAnalysisNoTag;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'The tag is not applied to these measurements.'**
  String get audioAnalysisNotApplied;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Not enough audio for a spectrogram.'**
  String get audioAnalysisSpectrogramUnavailable;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'0 dBFS to −120 dBFS · full track'**
  String get audioAnalysisSpectrogramCaption;

  /// lib/features/player/widgets/audio_analysis_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Measured from a separate source-file decode. Some formats include decoder padding, which can affect duration and silence measurements. Playback, DSP, and tags are unchanged.'**
  String get audioAnalysisSourceNote;

  /// lib/features/settings/screens/integrations_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'What these services receive'**
  String get integrationsPrivacyNoteTitle;

  /// lib/features/settings/screens/integrations_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Only what you turn on. Tap for details.'**
  String get integrationsPrivacyNoteSubtitle;

  /// lib/features/settings/screens/integrations_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'What leaves this device'**
  String get integrationsPrivacySheetTitle;

  /// lib/features/settings/screens/integrations_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Flick has no account or cloud. Data goes only to the services you connect.'**
  String get integrationsPrivacyIntro;

  /// lib/features/settings/screens/integrations_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Last.fm'**
  String get integrationsLastFmHeading;

  /// lib/features/settings/screens/integrations_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'When you scrobble, Flick sends the track title, artist, album, and play time to Last.fm. Your sign-in key is stored encrypted on this phone.'**
  String get integrationsLastFmBody;

  /// lib/features/settings/screens/integrations_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'ListenBrainz'**
  String get integrationsListenBrainzHeading;

  /// lib/features/settings/screens/integrations_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'When you listen, Flick sends the same listening details to ListenBrainz. Your token is stored encrypted on this phone.'**
  String get integrationsListenBrainzBody;

  /// lib/features/settings/screens/integrations_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Apple Music catalog'**
  String get integrationsAppleMusicHeading;

  /// lib/features/settings/screens/integrations_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Album, artist, and song names are sent to Apple when Flick looks up artwork or metadata. No Apple account or password is used.'**
  String get integrationsAppleMusicBody;

  /// lib/features/settings/screens/integrations_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'After disconnecting'**
  String get integrationsDisconnectHeading;

  /// lib/features/settings/screens/integrations_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Flick stops sending new data. Past scrobbles stay on the service until you remove them there.'**
  String get integrationsDisconnectBody;

  /// lib/features/settings/screens/network_sources_screen.dart
  ///
  /// In en, this message translates to:
  /// **'How connections work'**
  String get networkPrivacyNoteTitle;

  /// lib/features/settings/screens/network_sources_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Direct connection, stored sign-in. Tap for details.'**
  String get networkPrivacyNoteSubtitle;

  /// lib/features/settings/screens/network_sources_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Your server, your data'**
  String get networkPrivacySheetTitle;

  /// lib/features/settings/screens/network_sources_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Flick connects directly to the server you add. Nothing passes through a Flick server.'**
  String get networkPrivacyIntro;

  /// lib/features/settings/screens/network_sources_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Sign-in'**
  String get networkCredentialsHeading;

  /// lib/features/settings/screens/network_sources_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Usernames, passwords, and access tokens are stored encrypted on this phone, not in plain text.'**
  String get networkCredentialsBody;

  /// lib/features/settings/screens/network_sources_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get networkLibraryHeading;

  /// lib/features/settings/screens/network_sources_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Sync copies song details and artwork to this phone. Audio stays on your server and plays over the network.'**
  String get networkLibraryBody;

  /// lib/features/settings/screens/network_sources_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Plain HTTP'**
  String get networkHttpHeading;

  /// lib/features/settings/screens/network_sources_screen.dart
  ///
  /// In en, this message translates to:
  /// **'With HTTP, your sign-in and listening data can be read by others on that network. Use HTTPS when the server supports it. Allow HTTP only for a network you trust.'**
  String get networkHttpBody;

  /// lib/features/settings/screens/network_sources_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Removing a server'**
  String get networkRemovalHeading;

  /// lib/features/settings/screens/network_sources_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Removing it deletes the saved sign-in and synced songs from this phone. It does not change anything on the server.'**
  String get networkRemovalBody;

  /// lib/features/settings/screens/network_sources_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Backup and transfer'**
  String get networkBackupHeading;

  /// lib/features/settings/screens/network_sources_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Android backup and phone-to-phone transfer skip saved sign-ins and Flick\'s database. Add the server again on a new phone. Your music stays on the server.'**
  String get networkBackupBody;

  /// lib/features/settings/screens/casting_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'What the receiver can see'**
  String get castPrivacyNoteTitle;

  /// lib/features/settings/screens/casting_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Temporary track links, not your password. Tap for details.'**
  String get castPrivacyNoteSubtitle;

  /// lib/features/settings/screens/casting_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'How casting handles access'**
  String get castPrivacySheetTitle;

  /// lib/features/settings/screens/casting_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Casting sends playback from this phone to the device you choose.'**
  String get castPrivacyIntro;

  /// lib/features/settings/screens/casting_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Signed-in servers'**
  String get castLinkHeading;

  /// lib/features/settings/screens/casting_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'The receiver gets a temporary link from this phone for the current track. It never gets the server password or token.'**
  String get castLinkBody;

  /// lib/features/settings/screens/casting_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Open sources'**
  String get castOpenHeading;

  /// lib/features/settings/screens/casting_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'UPnP tracks load directly from that source. Your server sign-in is not used.'**
  String get castOpenBody;

  /// lib/features/settings/screens/casting_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Before playback'**
  String get castDownloadHeading;

  /// lib/features/settings/screens/casting_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Tracks from signed-in servers may download fully before casting starts, because the receiver cannot use the server sign-in.'**
  String get castDownloadBody;

  /// lib/features/settings/screens/casting_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Stopping'**
  String get castStopHeading;

  /// lib/features/settings/screens/casting_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Switching tracks, stopping the cast, or disconnecting closes the old link.'**
  String get castStopBody;

  /// lib/features/settings/widgets/discord_presence_settings_tile.dart
  ///
  /// In en, this message translates to:
  /// **'Discord Rich Presence'**
  String get discordRichPresence;

  /// lib/features/settings/widgets/discord_presence_settings_tile.dart
  ///
  /// In en, this message translates to:
  /// **'Show what you\'re listening to on your Discord profile. Tap for more information and setup steps.'**
  String get discordRichPresenceSubtitle;

  /// lib/features/settings/widgets/discord_presence_settings_tile.dart
  ///
  /// In en, this message translates to:
  /// **'Show your current track, artist, album, artwork, and elapsed time on your Discord profile.'**
  String get discordPresenceSheetIntro;

  /// lib/features/settings/widgets/discord_presence_settings_tile.dart
  ///
  /// In en, this message translates to:
  /// **'Setup'**
  String get discordPresenceSetupHeading;

  /// lib/features/settings/widgets/discord_presence_settings_tile.dart
  ///
  /// In en, this message translates to:
  /// **'1. Install the Discord Android app and sign in on this device.\n2. Play a track in Flick.\n3. Turn on Discord Rich Presence.\n4. Open your Discord profile to check it. Pausing or stopping clears it.\n\nIf it stays unavailable, this build was compiled without the Discord Social SDK. A custom build needs discord_partner_sdk.aar (Social SDK 1.10.18247 or newer; latest 1.11.24259 as of Nov 2026) and a Discord Application ID.'**
  String get discordPresenceSetupBody;

  /// lib/features/settings/widgets/discord_presence_settings_tile.dart
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get discordPresenceHowItWorksHeading;

  /// lib/features/settings/widgets/discord_presence_settings_tile.dart
  ///
  /// In en, this message translates to:
  /// **'Install and sign in to the Discord Android app on this device. Play a track, then turn this on. Your Discord profile shows the track, artist, album, album art, and elapsed time. Pausing or stopping clears it.'**
  String get discordPresenceHowItWorksBody;

  /// lib/features/settings/widgets/discord_presence_settings_tile.dart
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get discordPresencePrivacyHeading;

  /// lib/features/settings/widgets/discord_presence_settings_tile.dart
  ///
  /// In en, this message translates to:
  /// **'Official Discord documentation'**
  String get discordPresenceDocsHeading;

  /// lib/features/settings/widgets/discord_presence_settings_tile.dart
  ///
  /// In en, this message translates to:
  /// **'Discord Social SDK on Mobile'**
  String get discordPresenceDocsMobileLabel;

  /// lib/features/settings/widgets/discord_presence_settings_tile.dart
  ///
  /// In en, this message translates to:
  /// **'Rich Presence without authentication'**
  String get discordPresenceDocsPresenceLabel;

  /// lib/features/settings/widgets/discord_presence_settings_tile.dart
  ///
  /// In en, this message translates to:
  /// **'Social SDK release notes'**
  String get discordPresenceDocsReleasesLabel;

  /// lib/features/settings/screens/integrations_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Discord'**
  String get integrationsDiscordHeading;

  /// lib/features/settings/screens/integrations_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'While playback is active, Flick sends Discord your current track, artist, album, and album art, plus a live elapsed timer. If the album art is stored only on your device, Flick looks the album up on the public Apple iTunes Search API. Nothing is sent until you turn this on.'**
  String get integrationsDiscordBody;

  /// lib/features/settings/screens/interface_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Show outline borders'**
  String get showOutlineBorders;

  /// lib/features/settings/screens/interface_settings_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Draw borders around cards, bars, and controls'**
  String get showOutlineBordersDescription;

  /// lib/features/settings/widgets/mini_player_customization.dart
  ///
  /// In en, this message translates to:
  /// **'Turn on Show outline borders in Interface settings first.'**
  String get outlineBordersDisabledGlobally;

  /// lib/features/settings/screens/privacy_policy_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Network Integrations'**
  String get networkIntegrations;

  /// lib/features/settings/screens/privacy_policy_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Optional integrations send data directly to the services you enable: Last.fm, ListenBrainz, your Subsonic/Jellyfin/Emby/WebDAV/UPnP/DLNA/SMB servers, LRCLib lyrics, Discord Rich Presence, and casting receivers. These services receive the request data needed for the feature, plus standard technical data such as your IP address and request time. Flick does not operate a server that receives your library or listening data.'**
  String get networkIntegrationsBody;

  /// lib/features/settings/screens/privacy_policy_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Other Device Permissions'**
  String get otherDevicePermissions;

  /// lib/features/settings/screens/privacy_policy_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Notifications and foreground services keep playback running and show controls. Bluetooth access reports connected devices and codecs. Overlay permission powers the floating mini-player. Microphone permission is used only for the visualizer and opt-in App Router playback capture, never to record from the microphone. Media projection is used only for opt-in App Router capture. You can deny optional permissions, though some features will be unavailable.'**
  String get otherDevicePermissionsBody;

  /// lib/features/settings/screens/privacy_policy_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get privacyContact;

  /// lib/features/settings/screens/privacy_policy_screen.dart
  ///
  /// In en, this message translates to:
  /// **'Questions or concerns? Open an issue for problems and concrete improvements, or a discussion for open-ended topics, at github.com/moss-apps/Flick. You can also email moss_apps@proton.me. For security vulnerabilities, use the private reporting process in SECURITY.md.'**
  String get privacyContactBody;

  /// lib/widgets/uac2/hearing_safety_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Volume lowered for your safety'**
  String get hearingSafetyTitle;

  /// lib/widgets/uac2/hearing_safety_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Flick set the volume to {percent}% for this device to help protect your hearing. You can raise it anytime.'**
  String hearingSafetyBodyPercent(int percent);

  /// lib/widgets/uac2/hearing_safety_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Flick set the volume to {percent}% ({db} dB) for this device to help protect your hearing. You can raise it anytime.'**
  String hearingSafetyBodyPercentDb(int percent, String db);

  /// lib/widgets/uac2/hearing_safety_sheet.dart
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get hearingSafetyGotIt;

  /// App Info row and title of the USB DAC compatibility page.
  ///
  /// In en, this message translates to:
  /// **'USB DAC compatibility'**
  String get usbDacCompatibility;

  /// No description provided for @usbDacCompatibilitySubtitle.
  ///
  /// In en, this message translates to:
  /// **'See which DACs users have tested with Flick'**
  String get usbDacCompatibilitySubtitle;

  /// No description provided for @usbDacCompatibilityScope.
  ///
  /// In en, this message translates to:
  /// **'Community reports from Discord and GitHub. Results can vary by device, firmware, and playback mode. DACs that aren’t listed may still work.'**
  String get usbDacCompatibilityScope;

  /// No description provided for @usbDacCompatibilityReportedWorking.
  ///
  /// In en, this message translates to:
  /// **'Reported working'**
  String get usbDacCompatibilityReportedWorking;

  /// Android devices where users reported a working DAC setup.
  ///
  /// In en, this message translates to:
  /// **'Reported on {devices}'**
  String usbDacCompatibilityReportedOn(String devices);

  /// Playback mode and Android device for a report limited to stereo playback.
  ///
  /// In en, this message translates to:
  /// **'Stereo {mode} on {device}'**
  String usbDacCompatibilityStereoReport(String mode, String device);

  /// No description provided for @usbDacCompatibilityReportDetails.
  ///
  /// In en, this message translates to:
  /// **'When reporting a result, include the DAC model, your device and Android version, your Flick version, the playback mode (PCM, DoP, or native DSD), and what happened.'**
  String get usbDacCompatibilityReportDetails;

  /// No description provided for @usbDacCompatibilityShareResult.
  ///
  /// In en, this message translates to:
  /// **'Share your result'**
  String get usbDacCompatibilityShareResult;

  /// No description provided for @usbDacCompatibilityMyDacWorks.
  ///
  /// In en, this message translates to:
  /// **'My DAC works'**
  String get usbDacCompatibilityMyDacWorks;

  /// No description provided for @usbDacCompatibilityMyDacDoesNotWork.
  ///
  /// In en, this message translates to:
  /// **'My DAC doesn’t work'**
  String get usbDacCompatibilityMyDacDoesNotWork;

  /// No description provided for @usbDacCompatibilityGitHubDiscussions.
  ///
  /// In en, this message translates to:
  /// **'GitHub Discussions'**
  String get usbDacCompatibilityGitHubDiscussions;

  /// No description provided for @usbDacCompatibilityGitHubIssues.
  ///
  /// In en, this message translates to:
  /// **'GitHub Issues'**
  String get usbDacCompatibilityGitHubIssues;

  /// Title of the first-play warning and signal-path notice for an unverified DSD resolution.
  ///
  /// In en, this message translates to:
  /// **'Experimental {rate} playback'**
  String experimentalDsdTitle(String rate);

  /// Explains that the source decodes but hardware playback is unverified.
  ///
  /// In en, this message translates to:
  /// **'Flick can decode {rate} sources, but playback at this resolution has not been verified on compatible hardware yet.'**
  String experimentalDsdBody(String rate);

  /// No description provided for @experimentalDsdSymptoms.
  ///
  /// In en, this message translates to:
  /// **'You may hear dropouts, distortion, or no sound at all. Start at a low volume before continuing.'**
  String get experimentalDsdSymptoms;

  /// Explains the persistence scope of the experimental DSD acknowledgment.
  ///
  /// In en, this message translates to:
  /// **'This warning appears once for {rate}. If you cancel, Flick will ask again the next time you play a {rate} track.'**
  String experimentalDsdOncePerResolution(String rate);

  /// No description provided for @experimentalDsdCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get experimentalDsdCancel;

  /// No description provided for @experimentalDsdContinue.
  ///
  /// In en, this message translates to:
  /// **'Play anyway'**
  String get experimentalDsdContinue;

  /// No description provided for @experimentalDsdBadge.
  ///
  /// In en, this message translates to:
  /// **'Experimental'**
  String get experimentalDsdBadge;

  /// No description provided for @experimentalDsdSignalPathHint.
  ///
  /// In en, this message translates to:
  /// **'Playback at this resolution has not been verified on hardware yet. Tap for details.'**
  String get experimentalDsdSignalPathHint;

  /// Non-blocking notice when an experimental DSD track starts from autoplay or a queue advance.
  ///
  /// In en, this message translates to:
  /// **'{rate} is experimental and has not been verified on hardware.'**
  String experimentalDsdAutoPlayNotice(String rate);

  /// No description provided for @experimentalDsdDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get experimentalDsdDetails;

  /// No description provided for @tvListeningTitle.
  ///
  /// In en, this message translates to:
  /// **'TV Listening'**
  String get tvListeningTitle;

  /// No description provided for @tvListeningSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Experimental · Receive TV audio over your local network and play it through wired earphones.'**
  String get tvListeningSubtitle;

  /// No description provided for @tvListeningReceiverSection.
  ///
  /// In en, this message translates to:
  /// **'Receiver'**
  String get tvListeningReceiverSection;

  /// No description provided for @tvListeningStatusSection.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get tvListeningStatusSection;

  /// No description provided for @tvListeningSession.
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get tvListeningSession;

  /// No description provided for @tvListeningHelpSection.
  ///
  /// In en, this message translates to:
  /// **'Good to know'**
  String get tvListeningHelpSection;

  /// No description provided for @tvListeningStart.
  ///
  /// In en, this message translates to:
  /// **'Start listening'**
  String get tvListeningStart;

  /// No description provided for @tvListeningStop.
  ///
  /// In en, this message translates to:
  /// **'Stop listening'**
  String get tvListeningStop;

  /// No description provided for @tvListeningStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting receiver…'**
  String get tvListeningStarting;

  /// No description provided for @tvListeningWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the TV relay'**
  String get tvListeningWaiting;

  /// No description provided for @tvListeningReceiving.
  ///
  /// In en, this message translates to:
  /// **'Receiving TV audio'**
  String get tvListeningReceiving;

  /// No description provided for @tvListeningStopping.
  ///
  /// In en, this message translates to:
  /// **'Stopping…'**
  String get tvListeningStopping;

  /// No description provided for @tvListeningStopped.
  ///
  /// In en, this message translates to:
  /// **'Not listening'**
  String get tvListeningStopped;

  /// No description provided for @tvListeningError.
  ///
  /// In en, this message translates to:
  /// **'TV Listening stopped with an error'**
  String get tvListeningError;

  /// No description provided for @tvListeningWiredOutput.
  ///
  /// In en, this message translates to:
  /// **'Wired output'**
  String get tvListeningWiredOutput;

  /// No description provided for @tvListeningWiredRequired.
  ///
  /// In en, this message translates to:
  /// **'Connect wired earphones or a USB DAC before starting.'**
  String get tvListeningWiredRequired;

  /// No description provided for @tvListeningNoWiredOutput.
  ///
  /// In en, this message translates to:
  /// **'No wired output detected'**
  String get tvListeningNoWiredOutput;

  /// No description provided for @tvListeningRelayAddress.
  ///
  /// In en, this message translates to:
  /// **'Relay address'**
  String get tvListeningRelayAddress;

  /// No description provided for @tvListeningPairingCode.
  ///
  /// In en, this message translates to:
  /// **'Pairing code'**
  String get tvListeningPairingCode;

  /// No description provided for @tvListeningNoAddress.
  ///
  /// In en, this message translates to:
  /// **'Connect to Wi‑Fi first'**
  String get tvListeningNoAddress;

  /// No description provided for @tvListeningSecurityTitle.
  ///
  /// In en, this message translates to:
  /// **'Local and private'**
  String get tvListeningSecurityTitle;

  /// No description provided for @tvListeningSecurityHint.
  ///
  /// In en, this message translates to:
  /// **'Only devices on your local network can pair. Audio is not recorded or sent to the internet. The code changes every time you start.'**
  String get tvListeningSecurityHint;

  /// No description provided for @tvListeningLatencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Lip sync and fidelity'**
  String get tvListeningLatencyTitle;

  /// No description provided for @tvListeningLatencyHint.
  ///
  /// In en, this message translates to:
  /// **'Audio is buffered for smooth playback, so video lip sync is approximate. Android may resample the output; this is not bit-perfect music playback.'**
  String get tvListeningLatencyHint;

  /// No description provided for @tvListeningHowItWorks.
  ///
  /// In en, this message translates to:
  /// **'How to connect'**
  String get tvListeningHowItWorks;

  /// No description provided for @tvListeningHowItWorksBody.
  ///
  /// In en, this message translates to:
  /// **'Run the TV relay on a computer or small Linux box connected to the TV\'s audio output. Enter the address and pairing code in the relay, then you can lock the screen or switch apps while listening.'**
  String get tvListeningHowItWorksBody;

  /// No description provided for @tvListeningStats.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s · Buffer: {buffer} ms · Underruns: {underruns}'**
  String tvListeningStats(int seconds, int buffer, int underruns);

  /// No description provided for @tvListeningPeer.
  ///
  /// In en, this message translates to:
  /// **'Relay: {peer}'**
  String tvListeningPeer(String peer);

  /// No description provided for @tvListeningRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get tvListeningRefresh;

  /// No description provided for @tvListeningCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get tvListeningCopy;

  /// No description provided for @tvListeningCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get tvListeningCopied;

  /// No description provided for @tvListeningStartHint.
  ///
  /// In en, this message translates to:
  /// **'Flick playback pauses when the receiver starts.'**
  String get tvListeningStartHint;

  /// No description provided for @tvListeningUnsupported.
  ///
  /// In en, this message translates to:
  /// **'TV Listening needs a recent Flick build on Android.'**
  String get tvListeningUnsupported;

  /// No description provided for @tvListeningStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start TV Listening. Check the wired output and try again.'**
  String get tvListeningStartFailed;

  /// No description provided for @tvListeningStopAppRouter.
  ///
  /// In en, this message translates to:
  /// **'Stop App Router before starting TV Listening.'**
  String get tvListeningStopAppRouter;

  /// No description provided for @appRouterStopTvListening.
  ///
  /// In en, this message translates to:
  /// **'Stop TV Listening before starting App Router.'**
  String get appRouterStopTvListening;

  /// No description provided for @audioAnalysisOpenInspector.
  ///
  /// In en, this message translates to:
  /// **'Open full-screen spectrogram'**
  String get audioAnalysisOpenInspector;

  /// No description provided for @spectrogramInspectorTitle.
  ///
  /// In en, this message translates to:
  /// **'Spectrogram inspector'**
  String get spectrogramInspectorTitle;

  /// No description provided for @spectrogramInspectorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Decoded source file · drag to inspect'**
  String get spectrogramInspectorSubtitle;

  /// No description provided for @spectrogramInspectorTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get spectrogramInspectorTime;

  /// No description provided for @spectrogramInspectorFrequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get spectrogramInspectorFrequency;

  /// No description provided for @spectrogramInspectorLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get spectrogramInspectorLevel;

  /// No description provided for @spectrogramInspectorCursorHint.
  ///
  /// In en, this message translates to:
  /// **'Drag across the plot to read time, frequency, and level.'**
  String get spectrogramInspectorCursorHint;

  /// No description provided for @spectrogramInspectorWhatShowsTitle.
  ///
  /// In en, this message translates to:
  /// **'What this shows'**
  String get spectrogramInspectorWhatShowsTitle;

  /// No description provided for @spectrogramInspectorWhatShowsBody.
  ///
  /// In en, this message translates to:
  /// **'Frequency energy measured from a separate decode of the source file. Brighter areas are louder at that frequency and moment.'**
  String get spectrogramInspectorWhatShowsBody;

  /// No description provided for @spectrogramInspectorLimitsTitle.
  ///
  /// In en, this message translates to:
  /// **'What it can’t prove'**
  String get spectrogramInspectorLimitsTitle;

  /// No description provided for @spectrogramInspectorLimitsBody.
  ///
  /// In en, this message translates to:
  /// **'A roll-off or cutoff can be a clue, not proof. Lossy encoding, resampling, low-pass mastering, and the original recording can all limit high frequencies. Source history is unknown, so this does not certify lossless quality or whether a file was upsampled.'**
  String get spectrogramInspectorLimitsBody;

  /// No description provided for @spectrogramInspectorMethodTitle.
  ///
  /// In en, this message translates to:
  /// **'How it is measured'**
  String get spectrogramInspectorMethodTitle;

  /// No description provided for @spectrogramInspectorMethodBody.
  ///
  /// In en, this message translates to:
  /// **'Hann-windowed 2048-sample FFT with 50% overlap, grouped into 192 logarithmic bands from 20 Hz to Nyquist and up to 1024 time columns. Each cell keeps the strongest level in its range, mapped from 0 to −120 dBFS. Left and right channels are measured separately.'**
  String get spectrogramInspectorMethodBody;

  /// No description provided for @artworkDoubleTapToggleCd.
  ///
  /// In en, this message translates to:
  /// **'Toggle CD player'**
  String get artworkDoubleTapToggleCd;

  /// No description provided for @artworkDoubleTapToggleCdDescription.
  ///
  /// In en, this message translates to:
  /// **'Double-tap anywhere on the album art.'**
  String get artworkDoubleTapToggleCdDescription;

  /// No description provided for @artworkDoubleTapNavigate.
  ///
  /// In en, this message translates to:
  /// **'Previous / next track'**
  String get artworkDoubleTapNavigate;

  /// No description provided for @artworkDoubleTapNavigateDescription.
  ///
  /// In en, this message translates to:
  /// **'Double-tap the left or right third to change tracks, or the center to toggle the CD player.'**
  String get artworkDoubleTapNavigateDescription;

  /// No description provided for @artworkDoubleTapSeek5.
  ///
  /// In en, this message translates to:
  /// **'Seek 5 seconds'**
  String get artworkDoubleTapSeek5;

  /// No description provided for @artworkDoubleTapSeek5Description.
  ///
  /// In en, this message translates to:
  /// **'Double-tap the left or right third, or the margin beside the album art, to rewind or forward 5 seconds. Double-tap the center to toggle the CD player.'**
  String get artworkDoubleTapSeek5Description;

  /// No description provided for @artworkDoubleTapSeek10.
  ///
  /// In en, this message translates to:
  /// **'Seek 10 seconds'**
  String get artworkDoubleTapSeek10;

  /// No description provided for @artworkDoubleTapSeek10Description.
  ///
  /// In en, this message translates to:
  /// **'Double-tap the left or right third, or the margin beside the album art, to rewind or forward 10 seconds. Double-tap the center to toggle the CD player.'**
  String get artworkDoubleTapSeek10Description;

  /// No description provided for @progressiveSweep.
  ///
  /// In en, this message translates to:
  /// **'Progressive sweep'**
  String get progressiveSweep;

  /// No description provided for @progressiveSweepDescription.
  ///
  /// In en, this message translates to:
  /// **'A soft highlight sweeps through each word as it is sung.'**
  String get progressiveSweepDescription;

  /// No description provided for @smoothWordByWord.
  ///
  /// In en, this message translates to:
  /// **'Smooth word-by-word'**
  String get smoothWordByWord;

  /// No description provided for @smoothWordByWordDescription.
  ///
  /// In en, this message translates to:
  /// **'Each word smoothly lights up as it is sung.'**
  String get smoothWordByWordDescription;

  /// No description provided for @flickInsights.
  ///
  /// In en, this message translates to:
  /// **'Flick Insights'**
  String get flickInsights;

  /// No description provided for @flickInsightsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Plain-language audio explanations, available offline.'**
  String get flickInsightsSubtitle;

  /// No description provided for @insightsIntro.
  ///
  /// In en, this message translates to:
  /// **'Short, evidence-based explanations of common audio questions. Everything here works offline, with no scores and no interruptions — just context for your own ears.'**
  String get insightsIntro;

  /// No description provided for @insightShortAnswer.
  ///
  /// In en, this message translates to:
  /// **'Short answer'**
  String get insightShortAnswer;

  /// No description provided for @insightHowItWorks.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get insightHowItWorks;

  /// No description provided for @insightInPractice.
  ///
  /// In en, this message translates to:
  /// **'What matters in practice'**
  String get insightInPractice;

  /// No description provided for @insightEvidence.
  ///
  /// In en, this message translates to:
  /// **'Evidence and sources'**
  String get insightEvidence;

  /// No description provided for @insightLosslessTitle.
  ///
  /// In en, this message translates to:
  /// **'Lossless and lossy formats'**
  String get insightLosslessTitle;

  /// No description provided for @insightLosslessShort.
  ///
  /// In en, this message translates to:
  /// **'Lossless files keep the complete audio data; lossy files discard some detail to save space. For most listeners, a well-made high-quality lossy file can be very difficult to tell apart from lossless.'**
  String get insightLosslessShort;

  /// No description provided for @insightLosslessHow.
  ///
  /// In en, this message translates to:
  /// **'Lossless codecs such as FLAC store samples so they can be reconstructed exactly. Lossy codecs such as AAC, MP3 and Opus use perceptual coding to remove components that are considered less audible, and usually need more care at low bitrates or with difficult material.'**
  String get insightLosslessHow;

  /// No description provided for @insightLosslessPractice.
  ///
  /// In en, this message translates to:
  /// **'Bitrate, encoder quality and the recording matter more than the label alone. Choose lossless when you want a stable archive or exact transcoding source; choose lossy when space or streaming makes it practical. Let your ears decide without assuming one format always wins.'**
  String get insightLosslessPractice;

  /// No description provided for @insightLosslessEvidence.
  ///
  /// In en, this message translates to:
  /// **'Perceptual coding is based on psychoacoustic research, and published blind tests commonly use ABX methods to check whether listeners can distinguish two versions. Results vary with the listener, sample, encoder and bitrate, so they do not support a universal ranking.'**
  String get insightLosslessEvidence;

  /// No description provided for @insightHiResTitle.
  ///
  /// In en, this message translates to:
  /// **'Hi-Res audio'**
  String get insightHiResTitle;

  /// No description provided for @insightHiResShort.
  ///
  /// In en, this message translates to:
  /// **'Hi-Res audio means sample rates or bit depths above the CD format. It can preserve a high-resolution master faithfully, but it does not automatically sound better than a well-made CD-quality release.'**
  String get insightHiResShort;

  /// No description provided for @insightHiResHow.
  ///
  /// In en, this message translates to:
  /// **'A recording’s audible detail is limited by the original microphones, mix and mastering as well as by the delivery format. Higher sample rates move the Nyquist frequency upward, and greater bit depth lowers the theoretical noise floor; neither recovers detail that was not captured or was removed earlier.'**
  String get insightHiResHow;

  /// No description provided for @insightHiResPractice.
  ///
  /// In en, this message translates to:
  /// **'Use Hi-Res files when you have a genuine high-resolution master and your output path can carry it. If a release is remastered differently, compare the mastering rather than assuming the higher number is the better version. A good recording at CD quality can be fully satisfying.'**
  String get insightHiResPractice;

  /// No description provided for @insightHiResEvidence.
  ///
  /// In en, this message translates to:
  /// **'The terms are defined around sample rate and bit depth (commonly above 44.1 kHz or 16-bit). Listening research has not shown a consistent audible advantage across listeners and material; differences that are heard may come from different masters or level matching as much as from bandwidth.'**
  String get insightHiResEvidence;

  /// No description provided for @insightBitPerfectTitle.
  ///
  /// In en, this message translates to:
  /// **'Bit-perfect playback'**
  String get insightBitPerfectTitle;

  /// No description provided for @insightBitPerfectShort.
  ///
  /// In en, this message translates to:
  /// **'Bit-perfect mode asks the audio path to deliver the decoded source samples without resampling, mixing or volume changes. Passing checks describe the configured path, not proof of what an external DAC receives.'**
  String get insightBitPerfectShort;

  /// No description provided for @insightBitPerfectHow.
  ///
  /// In en, this message translates to:
  /// **'Flick’s path checks cover the active route, format and clock lock, payload health and transport continuity. Flick does not measure source-to-wire identity end to end, and external DAC receipt or analogue output is not established by these checks.'**
  String get insightBitPerfectHow;

  /// No description provided for @insightBitPerfectPractice.
  ///
  /// In en, this message translates to:
  /// **'Use bit-perfect mode when you want the path kept simple and unprocessed, such as with an EQ bypassed and a compatible USB DAC. If a check is incomplete or a fallback is reported, the summary tells you what was observed without treating every non-bit-perfect route as a failure. DSP and volume features still have a place when you want them.'**
  String get insightBitPerfectPractice;

  /// No description provided for @insightBitPerfectEvidence.
  ///
  /// In en, this message translates to:
  /// **'Standards such as USB Audio Class 2.0 define transport and clock behavior, and diagnostics can report configuration and stream health. Confirming every bit from a file to an external device would require measurement at the device itself, which Flick does not claim.'**
  String get insightBitPerfectEvidence;

  /// No description provided for @insightSampleRatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Sample rates'**
  String get insightSampleRatesTitle;

  /// No description provided for @insightSampleRatesShort.
  ///
  /// In en, this message translates to:
  /// **'Higher sample rates capture or reproduce higher frequencies, but 44.1 kHz already covers the usual range of human hearing. A higher rate is not automatically a better-sounding file or setting.'**
  String get insightSampleRatesShort;

  /// No description provided for @insightSampleRatesHow.
  ///
  /// In en, this message translates to:
  /// **'The Nyquist–Shannon theorem says a band-limited signal can be reconstructed from samples taken at more than twice its highest frequency. In practice, converters need filters near the top of the band, and moving to 96 kHz or 192 kHz gives those filters more room rather than adding audible content by itself.'**
  String get insightSampleRatesHow;

  /// No description provided for @insightSampleRatesPractice.
  ///
  /// In en, this message translates to:
  /// **'Keep the source rate when your path supports it, or let output match the device for convenience. Avoid unnecessary conversions back and forth between rates. When comparing rates, match loudness first and check whether the files are actually different masters.'**
  String get insightSampleRatesPractice;

  /// No description provided for @insightSampleRatesEvidence.
  ///
  /// In en, this message translates to:
  /// **'Sampling theory is well established, and human hearing sensitivity falls at high frequencies with age and varies between people. Controlled listening studies have not established a general audible benefit from higher rates for ordinary playback; filter design and mastering often explain more.'**
  String get insightSampleRatesEvidence;

  /// No description provided for @insightBitDepthTitle.
  ///
  /// In en, this message translates to:
  /// **'Bit depth'**
  String get insightBitDepthTitle;

  /// No description provided for @insightBitDepthShort.
  ///
  /// In en, this message translates to:
  /// **'Bit depth sets the resolution of each sample and, with it, the available dynamic range. 16-bit is enough for most listening, while 24-bit gives more headroom for recording, mixing and quiet passages.'**
  String get insightBitDepthShort;

  /// No description provided for @insightBitDepthHow.
  ///
  /// In en, this message translates to:
  /// **'Each extra bit adds about 6 dB of theoretical dynamic range. A 16-bit signal has roughly 96 dB between the loudest and quietest representable levels; 24-bit gives roughly 144 dB, though real hardware noise floor usually limits what is achieved.'**
  String get insightBitDepthHow;

  /// No description provided for @insightBitDepthPractice.
  ///
  /// In en, this message translates to:
  /// **'Keep 24-bit sources when you have them, especially for recordings with a wide dynamic range or when processing might change gain. For quiet listening, real-world noise from the room, headphones and amplifier usually matters more than the last bits of the file; use the volume control comfortably.'**
  String get insightBitDepthPractice;

  /// No description provided for @insightBitDepthEvidence.
  ///
  /// In en, this message translates to:
  /// **'Quantization and dither are well-understood parts of digital audio design, and standard formats define 16-bit and 24-bit PCM precisely. The theoretical numbers are fixed; the audible difference between them depends on noise floor, gain staging and listening level, not on bit depth alone.'**
  String get insightBitDepthEvidence;

  /// No description provided for @insightEqTitle.
  ///
  /// In en, this message translates to:
  /// **'Equalization and DSP'**
  String get insightEqTitle;

  /// No description provided for @insightEqShort.
  ///
  /// In en, this message translates to:
  /// **'Equalization and other DSP tools let you shape sound to fit your headphones, room or taste. Used with care, they can improve your listening; they are tools, not a sign that playback is compromised.'**
  String get insightEqShort;

  /// No description provided for @insightEqHow.
  ///
  /// In en, this message translates to:
  /// **'A parametric equalizer adjusts level over frequency bands, while dynamic processing changes gain over time and convolution adds a measured spatial or correction response. Each changes the signal in a controlled way, which is expected when processing is enabled.'**
  String get insightEqHow;

  /// No description provided for @insightEqPractice.
  ///
  /// In en, this message translates to:
  /// **'Adjust in small steps, cut broad peaks before pushing narrow boosts, and lower preamp gain to prevent clipping. Bypass processing when you want an unprocessed path or are troubleshooting. The best setting is the one that sounds right to you and protects your hearing.'**
  String get insightEqPractice;

  /// No description provided for @insightEqEvidence.
  ///
  /// In en, this message translates to:
  /// **'Filter design, equalization and convolution are standard audio engineering techniques with predictable behavior. Blind comparisons and in-ear measurements show that preference depends on the listener, transducer and recording; there is no universal target that suits every setup.'**
  String get insightEqEvidence;

  /// No description provided for @insightBluetoothTitle.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth codecs'**
  String get insightBluetoothTitle;

  /// No description provided for @insightBluetoothShort.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth audio re-encodes and compresses music for wireless transmission. Codec, phone and headphone support, signal conditions and implementation all affect the experience more than the codec name alone.'**
  String get insightBluetoothShort;

  /// No description provided for @insightBluetoothHow.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth transports a compressed bitstream and typically synchronizes the link to a fixed sample rate. Lossy codecs such as SBC, AAC, aptX and LDAC differ in bitrate and algorithm, and connection quality can cause re-encoding, dropouts or fallback to a lower mode.'**
  String get insightBluetoothHow;

  /// No description provided for @insightBluetoothPractice.
  ///
  /// In en, this message translates to:
  /// **'Check what both the phone and headphones actually support, keep the device close, and treat codec choice as one factor among many. A stable connection with a well-implemented codec is often better than chasing a high-bitrate mode through a weak link. Bluetooth cannot be bit-perfect in the wired sense because the audio is compressed.'**
  String get insightBluetoothPractice;

  /// No description provided for @insightBluetoothEvidence.
  ///
  /// In en, this message translates to:
  /// **'Codec specifications describe bitrate and coding behavior, not a complete listening outcome. Blind tests and real-world measurements show performance depends on implementation and conditions; Bluetooth SIG and codec documentation define the formats, but do not establish a universal sound-quality ranking.'**
  String get insightBluetoothEvidence;

  /// No description provided for @insightDacsTitle.
  ///
  /// In en, this message translates to:
  /// **'DACs and amplifiers'**
  String get insightDacsTitle;

  /// No description provided for @insightDacsShort.
  ///
  /// In en, this message translates to:
  /// **'A DAC converts digital samples to analogue, and an amplifier supplies the power your headphones need. Price is not a reliable guide to audible performance; matching the output to the headphones matters more.'**
  String get insightDacsShort;

  /// No description provided for @insightDacsHow.
  ///
  /// In en, this message translates to:
  /// **'DACs differ in noise, distortion, clocking and output filtering, while amplifiers differ in power, output impedance, noise and gain. With sensitive headphones, too much noise or output impedance can affect frequency response and hiss; with demanding headphones, insufficient power can limit dynamics and headroom.'**
  String get insightDacsHow;

  /// No description provided for @insightDacsPractice.
  ///
  /// In en, this message translates to:
  /// **'Choose enough clean power for your headphones, keep gain and volume sensible, and match levels carefully when comparing gear. A transparent source and amp are usually a good foundation. Measure or read reliable specifications rather than judging by price or appearance alone.'**
  String get insightDacsPractice;

  /// No description provided for @insightDacsEvidence.
  ///
  /// In en, this message translates to:
  /// **'Audio engineering standards and measurement techniques for output impedance, distortion and level are well established. Blind listening tests often find that competent devices at matched levels are difficult to distinguish; differences that remain depend on the transducer, output conditions and interaction, not price.'**
  String get insightDacsEvidence;

  /// No description provided for @insightDsdTitle.
  ///
  /// In en, this message translates to:
  /// **'DSD and PCM'**
  String get insightDsdTitle;

  /// No description provided for @insightDsdShort.
  ///
  /// In en, this message translates to:
  /// **'DSD and PCM are two ways to represent digital audio. Neither format guarantees a better-sounding result; the recording, mastering and playback chain matter more than the format label.'**
  String get insightDsdShort;

  /// No description provided for @insightDsdHow.
  ///
  /// In en, this message translates to:
  /// **'PCM stores measured sample values at a fixed rate and bit depth. DSD uses very high-rate 1-bit sigma-delta modulation, with quantization noise shaped toward ultrasonic frequencies. DSD64 has a lower base sample rate than many PCM releases, while higher DSD rates increase bandwidth and data size.'**
  String get insightDsdHow;

  /// No description provided for @insightDsdPractice.
  ///
  /// In en, this message translates to:
  /// **'Flick can pass native DSD to supported USB DACs or use DoP where the device supports DSD over PCM; some routes require conversion to PCM. Use the path your device handles cleanly, and do not assume a DSD version of the same master will sound different if the mastering is equivalent.'**
  String get insightDsdPractice;

  /// No description provided for @insightDsdEvidence.
  ///
  /// In en, this message translates to:
  /// **'The formats and their noise-shaping behavior are mathematically documented. Comparisons must account for the master, conversion and filters; not all DACs handle DSD natively, and DSD-to-PCM conversion is a normal compatibility step rather than a defect.'**
  String get insightDsdEvidence;

  /// No description provided for @insightLoudnessTitle.
  ///
  /// In en, this message translates to:
  /// **'Loudness bias'**
  String get insightLoudnessTitle;

  /// No description provided for @insightLoudnessShort.
  ///
  /// In en, this message translates to:
  /// **'Louder usually sounds better at first, even when two recordings are otherwise similar. Matching loudness is the simplest way to make comparisons fair and protect your hearing.'**
  String get insightLoudnessShort;

  /// No description provided for @insightLoudnessHow.
  ///
  /// In en, this message translates to:
  /// **'Human hearing is not equally sensitive across frequencies or levels, and the ear’s response changes with loudness. A small level difference can be perceived as clearer detail or more bass, which is why unleveled comparisons tend to favor the louder option.'**
  String get insightLoudnessHow;

  /// No description provided for @insightLoudnessPractice.
  ///
  /// In en, this message translates to:
  /// **'Before comparing formats, devices or EQ settings, match loudness by ear or with a meter and switch quickly between options. Use replay or loudness normalization for everyday listening if it helps, while knowing that it changes gain, not the audio path’s processing state. Keep overall volume comfortable.'**
  String get insightLoudnessPractice;

  /// No description provided for @insightLoudnessEvidence.
  ///
  /// In en, this message translates to:
  /// **'Loudness measurement and normalization are standardized in ITU-R BS.1770 and EBU R128, which describe how to measure perceived loudness and program loudness. Listening research consistently shows level differences bias preference, so level-matched blind comparisons are the standard approach for audio evaluation.'**
  String get insightLoudnessEvidence;

  /// No description provided for @listeningLab.
  ///
  /// In en, this message translates to:
  /// **'Listening Lab'**
  String get listeningLab;

  /// No description provided for @labSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try controlled listening experiments with music on your device and read a neutral explanation.'**
  String get labSubtitle;

  /// No description provided for @labIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose a song from your library and listen for a controlled difference. Flick prepares two versions at the same output rate, switches at the same sample position, and keeps the comparison neutral.'**
  String get labIntro;

  /// No description provided for @labFileA.
  ///
  /// In en, this message translates to:
  /// **'Version A'**
  String get labFileA;

  /// No description provided for @labFileB.
  ///
  /// In en, this message translates to:
  /// **'Version B'**
  String get labFileB;

  /// No description provided for @labStartSeconds.
  ///
  /// In en, this message translates to:
  /// **'Start time (seconds)'**
  String get labStartSeconds;

  /// No description provided for @labLength.
  ///
  /// In en, this message translates to:
  /// **'Excerpt length'**
  String get labLength;

  /// No description provided for @labSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} seconds'**
  String labSeconds(int seconds);

  /// No description provided for @labPrepare.
  ///
  /// In en, this message translates to:
  /// **'Prepare comparison'**
  String get labPrepare;

  /// No description provided for @labPreparing.
  ///
  /// In en, this message translates to:
  /// **'Decoding and matching loudness…'**
  String get labPreparing;

  /// No description provided for @labStartTest.
  ///
  /// In en, this message translates to:
  /// **'Start ABX test'**
  String get labStartTest;

  /// No description provided for @labReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Comparison ready'**
  String get labReadyTitle;

  /// No description provided for @labReadyDetail.
  ///
  /// In en, this message translates to:
  /// **'Both versions are decoded at the same sample rate and use the same playback path. The louder version is turned down to match the quieter one, with no boosts applied.'**
  String get labReadyDetail;

  /// No description provided for @labChangeFiles.
  ///
  /// In en, this message translates to:
  /// **'Change files'**
  String get labChangeFiles;

  /// No description provided for @labTrialLabel.
  ///
  /// In en, this message translates to:
  /// **'Trial {trial} of {total}'**
  String labTrialLabel(int trial, int total);

  /// No description provided for @labTestHint.
  ///
  /// In en, this message translates to:
  /// **'Switch freely between A, B, and X at any point. X is randomly assigned to A or B for each trial.'**
  String get labTestHint;

  /// No description provided for @labListenHint.
  ///
  /// In en, this message translates to:
  /// **'You can replay the excerpt as often as you like before answering.'**
  String get labListenHint;

  /// No description provided for @labButtonA.
  ///
  /// In en, this message translates to:
  /// **'A'**
  String get labButtonA;

  /// No description provided for @labButtonB.
  ///
  /// In en, this message translates to:
  /// **'B'**
  String get labButtonB;

  /// No description provided for @labButtonX.
  ///
  /// In en, this message translates to:
  /// **'X'**
  String get labButtonX;

  /// No description provided for @labReplay.
  ///
  /// In en, this message translates to:
  /// **'Replay excerpt'**
  String get labReplay;

  /// No description provided for @labAnswerPrompt.
  ///
  /// In en, this message translates to:
  /// **'Which version is X?'**
  String get labAnswerPrompt;

  /// No description provided for @labXWasA.
  ///
  /// In en, this message translates to:
  /// **'X was A'**
  String get labXWasA;

  /// No description provided for @labXWasB.
  ///
  /// In en, this message translates to:
  /// **'X was B'**
  String get labXWasB;

  /// No description provided for @labNextTrial.
  ///
  /// In en, this message translates to:
  /// **'Next trial'**
  String get labNextTrial;

  /// No description provided for @labTrialAnswered.
  ///
  /// In en, this message translates to:
  /// **'Answer saved. The result is shown after all ten trials.'**
  String get labTrialAnswered;

  /// No description provided for @labResultIdentified.
  ///
  /// In en, this message translates to:
  /// **'You identified {identified} of {total} samples.'**
  String labResultIdentified(int identified, int total);

  /// No description provided for @labResultStrong.
  ///
  /// In en, this message translates to:
  /// **'That is strong evidence you could hear a difference under these conditions. It only describes this excerpt and setup, not your hearing in general.'**
  String get labResultStrong;

  /// No description provided for @labResultMixed.
  ///
  /// In en, this message translates to:
  /// **'This suggests you may sometimes notice a difference, but ten trials are limited evidence. You can repeat the test or try another excerpt.'**
  String get labResultMixed;

  /// No description provided for @labResultNoStrong.
  ///
  /// In en, this message translates to:
  /// **'This doesn\'t provide strong evidence you could distinguish these versions under these conditions. Enjoy whichever version you prefer.'**
  String get labResultNoStrong;

  /// No description provided for @labResultNote.
  ///
  /// In en, this message translates to:
  /// **'This is an educational demonstration, not a hearing test. No score is saved.'**
  String get labResultNote;

  /// No description provided for @labTryAnother.
  ///
  /// In en, this message translates to:
  /// **'Try another comparison'**
  String get labTryAnother;

  /// No description provided for @labDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get labDone;

  /// No description provided for @labErrorAudioBusy.
  ///
  /// In en, this message translates to:
  /// **'Stop casting or other audio sharing before starting Listening Lab.'**
  String get labErrorAudioBusy;

  /// No description provided for @labErrorUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This file isn\'t supported in the lab yet. Choose a standard lossless or lossy file.'**
  String get labErrorUnsupported;

  /// No description provided for @labErrorPrepare.
  ///
  /// In en, this message translates to:
  /// **'Could not prepare this comparison. Check the files and excerpt length, then try again.'**
  String get labErrorPrepare;

  /// No description provided for @labErrorPlayback.
  ///
  /// In en, this message translates to:
  /// **'Could not start playback for this comparison.'**
  String get labErrorPlayback;

  /// No description provided for @labErrorAnswer.
  ///
  /// In en, this message translates to:
  /// **'Could not save that answer. Try again.'**
  String get labErrorAnswer;

  /// No description provided for @labModeSong.
  ///
  /// In en, this message translates to:
  /// **'Experiment with a song'**
  String get labModeSong;

  /// No description provided for @labModeVersions.
  ///
  /// In en, this message translates to:
  /// **'Compare two versions'**
  String get labModeVersions;

  /// No description provided for @labSong.
  ///
  /// In en, this message translates to:
  /// **'Song'**
  String get labSong;

  /// No description provided for @labChooseSong.
  ///
  /// In en, this message translates to:
  /// **'Choose a song'**
  String get labChooseSong;

  /// No description provided for @labChangeSong.
  ///
  /// In en, this message translates to:
  /// **'Change song'**
  String get labChangeSong;

  /// No description provided for @labPickSongTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose from your library'**
  String get labPickSongTitle;

  /// No description provided for @labSongSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search songs, artists, or albums'**
  String get labSongSearchHint;

  /// No description provided for @labSongSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching songs'**
  String get labSongSearchEmpty;

  /// No description provided for @labLibraryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No songs in your library yet.'**
  String get labLibraryEmpty;

  /// No description provided for @labSongUnavailableNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network songs aren\'t available offline in Listening Lab.'**
  String get labSongUnavailableNetwork;

  /// No description provided for @labSongUnavailableDsd.
  ///
  /// In en, this message translates to:
  /// **'DSD files aren\'t supported in Listening Lab yet.'**
  String get labSongUnavailableDsd;

  /// No description provided for @labSongUnavailableWavPack.
  ///
  /// In en, this message translates to:
  /// **'WavPack files aren\'t supported in Listening Lab yet.'**
  String get labSongUnavailableWavPack;

  /// No description provided for @labSongUnavailableMissing.
  ///
  /// In en, this message translates to:
  /// **'This song has no local file to open.'**
  String get labSongUnavailableMissing;

  /// No description provided for @labExperiment.
  ///
  /// In en, this message translates to:
  /// **'Experiment'**
  String get labExperiment;

  /// No description provided for @labExperimentLossy.
  ///
  /// In en, this message translates to:
  /// **'Lossy compression'**
  String get labExperimentLossy;

  /// No description provided for @labExperimentLossyDesc.
  ///
  /// In en, this message translates to:
  /// **'Encode one version with Opus, then compare it with the original.'**
  String get labExperimentLossyDesc;

  /// No description provided for @labExperimentSampleRate.
  ///
  /// In en, this message translates to:
  /// **'Sample rate'**
  String get labExperimentSampleRate;

  /// No description provided for @labExperimentSampleRateDesc.
  ///
  /// In en, this message translates to:
  /// **'Resample one version to a lower rate and back to the output rate.'**
  String get labExperimentSampleRateDesc;

  /// No description provided for @labExperimentBitDepth.
  ///
  /// In en, this message translates to:
  /// **'Bit depth'**
  String get labExperimentBitDepth;

  /// No description provided for @labExperimentBitDepthDesc.
  ///
  /// In en, this message translates to:
  /// **'Reduce one version to fewer bits with dither.'**
  String get labExperimentBitDepthDesc;

  /// No description provided for @labExperimentEq.
  ///
  /// In en, this message translates to:
  /// **'Gentle bass boost'**
  String get labExperimentEq;

  /// No description provided for @labExperimentEqDesc.
  ///
  /// In en, this message translates to:
  /// **'Compare the original with a subtle low-shelf boost.'**
  String get labExperimentEqDesc;

  /// No description provided for @labExperimentLoudness.
  ///
  /// In en, this message translates to:
  /// **'Loudness bias'**
  String get labExperimentLoudness;

  /// No description provided for @labExperimentLoudnessDesc.
  ///
  /// In en, this message translates to:
  /// **'Make one version quieter and notice which one you prefer.'**
  String get labExperimentLoudnessDesc;

  /// No description provided for @labExperimentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available for this song'**
  String get labExperimentUnavailable;

  /// No description provided for @labUnavailableLossy.
  ///
  /// In en, this message translates to:
  /// **'This experiment needs a lossless source file.'**
  String get labUnavailableLossy;

  /// No description provided for @labUnavailableSampleRate.
  ///
  /// In en, this message translates to:
  /// **'This song has no known higher sample rate to reduce.'**
  String get labUnavailableSampleRate;

  /// No description provided for @labUnavailableBitDepth.
  ///
  /// In en, this message translates to:
  /// **'This song has no known bit depth to reduce.'**
  String get labUnavailableBitDepth;

  /// No description provided for @labBitrate.
  ///
  /// In en, this message translates to:
  /// **'Bitrate'**
  String get labBitrate;

  /// No description provided for @labSampleRateSetting.
  ///
  /// In en, this message translates to:
  /// **'Target sample rate'**
  String get labSampleRateSetting;

  /// No description provided for @labBitDepthSetting.
  ///
  /// In en, this message translates to:
  /// **'Target bit depth'**
  String get labBitDepthSetting;

  /// No description provided for @labEqSetting.
  ///
  /// In en, this message translates to:
  /// **'Boost'**
  String get labEqSetting;

  /// No description provided for @labLoudnessSetting.
  ///
  /// In en, this message translates to:
  /// **'Level difference'**
  String get labLoudnessSetting;

  /// No description provided for @labKbps.
  ///
  /// In en, this message translates to:
  /// **'{kbps} kbps'**
  String labKbps(int kbps);

  /// No description provided for @labKhz.
  ///
  /// In en, this message translates to:
  /// **'{rate} kHz'**
  String labKhz(String rate);

  /// No description provided for @labBits.
  ///
  /// In en, this message translates to:
  /// **'{bits}-bit'**
  String labBits(int bits);

  /// No description provided for @labDb.
  ///
  /// In en, this message translates to:
  /// **'{db} dB'**
  String labDb(int db);

  /// No description provided for @labStartPosition.
  ///
  /// In en, this message translates to:
  /// **'Start position'**
  String get labStartPosition;

  /// No description provided for @labPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get labPreview;

  /// No description provided for @labPreviewA.
  ///
  /// In en, this message translates to:
  /// **'Play A'**
  String get labPreviewA;

  /// No description provided for @labPreviewB.
  ///
  /// In en, this message translates to:
  /// **'Play B'**
  String get labPreviewB;

  /// No description provided for @labPreviewStop.
  ///
  /// In en, this message translates to:
  /// **'Stop preview'**
  String get labPreviewStop;

  /// No description provided for @labStartPreference.
  ///
  /// In en, this message translates to:
  /// **'Start preference listen'**
  String get labStartPreference;

  /// No description provided for @labPreferenceHint.
  ///
  /// In en, this message translates to:
  /// **'Listen to A and B as often as you like, then choose which one you prefer. There is no right answer.'**
  String get labPreferenceHint;

  /// No description provided for @labPreferA.
  ///
  /// In en, this message translates to:
  /// **'Prefer A'**
  String get labPreferA;

  /// No description provided for @labPreferB.
  ///
  /// In en, this message translates to:
  /// **'Prefer B'**
  String get labPreferB;

  /// No description provided for @labPreferenceResult.
  ///
  /// In en, this message translates to:
  /// **'You preferred {choice}.'**
  String labPreferenceResult(String choice);

  /// No description provided for @labPreferenceReveal.
  ///
  /// In en, this message translates to:
  /// **'Keeping it neutral: A was the original and B was turned down by {db} dB. Louder often sounds better at first, which is why matching loudness matters.'**
  String labPreferenceReveal(int db);

  /// No description provided for @labWhatCompared.
  ///
  /// In en, this message translates to:
  /// **'What was compared'**
  String get labWhatCompared;

  /// No description provided for @labOriginal.
  ///
  /// In en, this message translates to:
  /// **'A — original'**
  String get labOriginal;

  /// No description provided for @labTransformed.
  ///
  /// In en, this message translates to:
  /// **'B — comparison version'**
  String get labTransformed;

  /// No description provided for @labLoudnessMatched.
  ///
  /// In en, this message translates to:
  /// **'Both versions were matched to the same loudness (about {lufs} LUFS).'**
  String labLoudnessMatched(String lufs);

  /// No description provided for @labLoudnessBiasInfo.
  ///
  /// In en, this message translates to:
  /// **'Loudness was not matched in this experiment; B was made {db} dB quieter on purpose.'**
  String labLoudnessBiasInfo(int db);

  /// No description provided for @labOpenInsight.
  ///
  /// In en, this message translates to:
  /// **'Read the related insight'**
  String get labOpenInsight;

  /// No description provided for @labErrorParameter.
  ///
  /// In en, this message translates to:
  /// **'This setting isn\'t possible for the current output rate. Choose a different value and try again.'**
  String get labErrorParameter;

  /// No description provided for @labErrorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network songs aren\'t available offline in Listening Lab.'**
  String get labErrorNetwork;

  /// No description provided for @labErrorFile.
  ///
  /// In en, this message translates to:
  /// **'Could not open this song\'s local file.'**
  String get labErrorFile;

  /// No description provided for @labUseLibrary.
  ///
  /// In en, this message translates to:
  /// **'Choose from library'**
  String get labUseLibrary;

  /// No description provided for @labPickFileFromDevice.
  ///
  /// In en, this message translates to:
  /// **'Choose file from device'**
  String get labPickFileFromDevice;

  /// No description provided for @labSuggestedVersions.
  ///
  /// In en, this message translates to:
  /// **'Possible versions in your library'**
  String get labSuggestedVersions;

  /// No description provided for @labExperimentWithSong.
  ///
  /// In en, this message translates to:
  /// **'Experiment in Listening Lab'**
  String get labExperimentWithSong;

  /// No description provided for @automaticDiscovery.
  ///
  /// In en, this message translates to:
  /// **'Automatic discovery'**
  String get automaticDiscovery;

  /// No description provided for @findMusicAutomatically.
  ///
  /// In en, this message translates to:
  /// **'Find music automatically'**
  String get findMusicAutomatically;

  /// No description provided for @chooseMusicFolders.
  ///
  /// In en, this message translates to:
  /// **'Choose folders'**
  String get chooseMusicFolders;

  /// No description provided for @automaticDiscoverySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find audio already indexed by Android, no folders needed'**
  String get automaticDiscoverySubtitle;

  /// No description provided for @automaticDiscoveryEnabledSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep finding audio indexed by Android without choosing folders'**
  String get automaticDiscoveryEnabledSubtitle;

  /// No description provided for @excludeSystemAudioFolders.
  ///
  /// In en, this message translates to:
  /// **'Skip system audio folders'**
  String get excludeSystemAudioFolders;

  /// No description provided for @excludeSystemAudioFoldersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ignore ringtones, notifications, alarms, and voice recordings'**
  String get excludeSystemAudioFoldersSubtitle;

  /// No description provided for @excludedFolders.
  ///
  /// In en, this message translates to:
  /// **'Excluded folders'**
  String get excludedFolders;

  /// No description provided for @excludedFoldersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Folders skipped by automatic discovery'**
  String get excludedFoldersSubtitle;

  /// No description provided for @excludedFolderPathUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not resolve a folder path. Try another folder.'**
  String get excludedFolderPathUnavailable;

  /// No description provided for @scanIssueAutomaticPermission.
  ///
  /// In en, this message translates to:
  /// **'Flick needs access to audio files to find music automatically. Allow audio access, then retry.'**
  String get scanIssueAutomaticPermission;

  /// No description provided for @batterySaver.
  ///
  /// In en, this message translates to:
  /// **'Battery saver'**
  String get batterySaver;

  /// No description provided for @batterySaverDescription.
  ///
  /// In en, this message translates to:
  /// **'Reduces motion and visual effects to save battery. Audio playback and output quality are unchanged.'**
  String get batterySaverDescription;

  /// No description provided for @batterySaverActiveStatus.
  ///
  /// In en, this message translates to:
  /// **'Battery saver is active'**
  String get batterySaverActiveStatus;

  /// No description provided for @batterySaverInactiveStatus.
  ///
  /// In en, this message translates to:
  /// **'Battery saver is off'**
  String get batterySaverInactiveStatus;

  /// No description provided for @batterySaverSystemOn.
  ///
  /// In en, this message translates to:
  /// **'Android Battery Saver is on'**
  String get batterySaverSystemOn;

  /// No description provided for @batterySaverSystemOff.
  ///
  /// In en, this message translates to:
  /// **'Android Battery Saver is off'**
  String get batterySaverSystemOff;

  /// No description provided for @batterySaverFollowSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow system default'**
  String get batterySaverFollowSystem;

  /// No description provided for @batterySaverFollowSystemDescription.
  ///
  /// In en, this message translates to:
  /// **'Turn on automatically when Android Battery Saver turns on'**
  String get batterySaverFollowSystemDescription;

  /// No description provided for @batterySaverAlwaysOn.
  ///
  /// In en, this message translates to:
  /// **'Always on'**
  String get batterySaverAlwaysOn;

  /// No description provided for @batterySaverAlwaysOnDescription.
  ///
  /// In en, this message translates to:
  /// **'Use reduced effects whenever Flick is open'**
  String get batterySaverAlwaysOnDescription;

  /// No description provided for @batterySaverOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get batterySaverOff;

  /// No description provided for @batterySaverOffDescription.
  ///
  /// In en, this message translates to:
  /// **'Keep all visual effects and animations'**
  String get batterySaverOffDescription;

  /// No description provided for @visualizerDisabledByBatterySaver.
  ///
  /// In en, this message translates to:
  /// **'Audio visualizer is off while battery saver is active.'**
  String get visualizerDisabledByBatterySaver;

  /// Language picker subtitle for the Japanese draft translation.
  ///
  /// In en, this message translates to:
  /// **'Japanese. Draft translation pending native-speaker review.'**
  String get japaneseDraftDescription;

  /// No description provided for @networkSyncQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get networkSyncQueued;

  /// No description provided for @networkSyncRunning.
  ///
  /// In en, this message translates to:
  /// **'Syncing'**
  String get networkSyncRunning;

  /// No description provided for @networkSyncSuccess.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get networkSyncSuccess;

  /// No description provided for @networkSyncPartial.
  ///
  /// In en, this message translates to:
  /// **'Partially synced'**
  String get networkSyncPartial;

  /// No description provided for @networkSyncCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get networkSyncCancelled;

  /// No description provided for @networkSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync failed'**
  String get networkSyncFailed;

  /// No description provided for @networkSyncDetails.
  ///
  /// In en, this message translates to:
  /// **'Sync details'**
  String get networkSyncDetails;

  /// No description provided for @networkSyncSyncAll.
  ///
  /// In en, this message translates to:
  /// **'Sync all servers'**
  String get networkSyncSyncAll;

  /// No description provided for @networkSyncFailureAuth.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Check your credentials.'**
  String get networkSyncFailureAuth;

  /// No description provided for @networkSyncFailurePermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Access was denied by the server.'**
  String get networkSyncFailurePermissionDenied;

  /// No description provided for @networkSyncFailureUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server.'**
  String get networkSyncFailureUnreachable;

  /// No description provided for @networkSyncFailureTimeout.
  ///
  /// In en, this message translates to:
  /// **'The server took too long to respond.'**
  String get networkSyncFailureTimeout;

  /// No description provided for @networkSyncFailureRateLimited.
  ///
  /// In en, this message translates to:
  /// **'The server is busy. Try again shortly.'**
  String get networkSyncFailureRateLimited;

  /// No description provided for @networkSyncFailureServerError.
  ///
  /// In en, this message translates to:
  /// **'The server reported an error.'**
  String get networkSyncFailureServerError;

  /// No description provided for @networkSyncFailureInvalidResponse.
  ///
  /// In en, this message translates to:
  /// **'The server returned an unexpected response.'**
  String get networkSyncFailureInvalidResponse;

  /// No description provided for @networkSyncFailureIncomplete.
  ///
  /// In en, this message translates to:
  /// **'The scan was incomplete. Existing songs were kept.'**
  String get networkSyncFailureIncomplete;

  /// No description provided for @networkSyncFailureStorage.
  ///
  /// In en, this message translates to:
  /// **'Could not save synced data.'**
  String get networkSyncFailureStorage;

  /// No description provided for @networkSyncFailureConfigurationChanged.
  ///
  /// In en, this message translates to:
  /// **'Server settings changed during sync. Run it again.'**
  String get networkSyncFailureConfigurationChanged;

  /// No description provided for @networkSyncFailureInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Sync was interrupted. You can resume it.'**
  String get networkSyncFailureInterrupted;

  /// No description provided for @networkSyncFailureEmptyLibrary.
  ///
  /// In en, this message translates to:
  /// **'The server returned no songs. Run sync again to confirm.'**
  String get networkSyncFailureEmptyLibrary;

  /// No description provided for @networkSyncFailureUnknown.
  ///
  /// In en, this message translates to:
  /// **'Sync failed.'**
  String get networkSyncFailureUnknown;

  /// No description provided for @networkSyncStageConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting'**
  String get networkSyncStageConnecting;

  /// No description provided for @networkSyncStageAuthenticating.
  ///
  /// In en, this message translates to:
  /// **'Signing in'**
  String get networkSyncStageAuthenticating;

  /// No description provided for @networkSyncStageDiscovering.
  ///
  /// In en, this message translates to:
  /// **'Discovering'**
  String get networkSyncStageDiscovering;

  /// No description provided for @networkSyncStageFetchingTracks.
  ///
  /// In en, this message translates to:
  /// **'Fetching tracks'**
  String get networkSyncStageFetchingTracks;

  /// No description provided for @networkSyncStageFetchingPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Fetching playlists'**
  String get networkSyncStageFetchingPlaylists;

  /// No description provided for @networkSyncStageReconciling.
  ///
  /// In en, this message translates to:
  /// **'Updating library'**
  String get networkSyncStageReconciling;

  /// No description provided for @networkSyncStageFinalizing.
  ///
  /// In en, this message translates to:
  /// **'Finishing'**
  String get networkSyncStageFinalizing;

  /// Network sync UI text
  ///
  /// In en, this message translates to:
  /// **'{done} / {total}'**
  String networkSyncProgressCount(int done, int total);

  /// Network sync UI text
  ///
  /// In en, this message translates to:
  /// **'{count} songs'**
  String networkSyncSongsCount(int count);

  /// Network sync UI text
  ///
  /// In en, this message translates to:
  /// **'{count} processed'**
  String networkSyncItemsProcessed(int count);

  /// No description provided for @networkSyncModeAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic sync'**
  String get networkSyncModeAutomatic;

  /// No description provided for @networkSyncModeFull.
  ///
  /// In en, this message translates to:
  /// **'Full sync'**
  String get networkSyncModeFull;

  /// No description provided for @networkSyncModeIncremental.
  ///
  /// In en, this message translates to:
  /// **'Incremental sync'**
  String get networkSyncModeIncremental;

  /// No description provided for @networkSyncModePlaylistsOnly.
  ///
  /// In en, this message translates to:
  /// **'Playlists only'**
  String get networkSyncModePlaylistsOnly;

  /// No description provided for @networkSyncLastAttempt.
  ///
  /// In en, this message translates to:
  /// **'Last attempt'**
  String get networkSyncLastAttempt;

  /// No description provided for @networkSyncServerLabel.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get networkSyncServerLabel;

  /// No description provided for @networkSyncMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get networkSyncMode;

  /// No description provided for @networkSyncStage.
  ///
  /// In en, this message translates to:
  /// **'Stage'**
  String get networkSyncStage;

  /// No description provided for @networkServerOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get networkServerOnline;

  /// No description provided for @networkServerUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Unreachable'**
  String get networkServerUnreachable;

  /// No description provided for @networkServerNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get networkServerNeedsAttention;

  /// No description provided for @networkConnectionDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Connection diagnostics'**
  String get networkConnectionDiagnostics;

  /// No description provided for @networkDiagnosticsEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get networkDiagnosticsEndpoint;

  /// No description provided for @networkDiagnosticsConnecting.
  ///
  /// In en, this message translates to:
  /// **'Server reachable'**
  String get networkDiagnosticsConnecting;

  /// No description provided for @networkDiagnosticsAuthenticating.
  ///
  /// In en, this message translates to:
  /// **'Sign-in'**
  String get networkDiagnosticsAuthenticating;

  /// No description provided for @networkDiagnosticsLibraryAccess.
  ///
  /// In en, this message translates to:
  /// **'Library access'**
  String get networkDiagnosticsLibraryAccess;

  /// No description provided for @networkDiagnosticsLastChecked.
  ///
  /// In en, this message translates to:
  /// **'Last checked'**
  String get networkDiagnosticsLastChecked;

  /// No description provided for @networkDiagnosticsNote.
  ///
  /// In en, this message translates to:
  /// **'Checks run directly from this phone. Sign-in details stay in secure storage and are never shown here.'**
  String get networkDiagnosticsNote;

  /// No description provided for @networkCachedAudio.
  ///
  /// In en, this message translates to:
  /// **'Cached audio'**
  String get networkCachedAudio;

  /// No description provided for @networkPermanentDownloads.
  ///
  /// In en, this message translates to:
  /// **'Permanent downloads'**
  String get networkPermanentDownloads;

  /// No description provided for @networkNoOfflineDownloads.
  ///
  /// In en, this message translates to:
  /// **'Not downloaded for offline use'**
  String get networkNoOfflineDownloads;

  /// No description provided for @networkSyncSettings.
  ///
  /// In en, this message translates to:
  /// **'Sync settings'**
  String get networkSyncSettings;

  /// No description provided for @networkCheckConnections.
  ///
  /// In en, this message translates to:
  /// **'Check connections'**
  String get networkCheckConnections;

  /// No description provided for @networkChooseServerType.
  ///
  /// In en, this message translates to:
  /// **'Choose a server type'**
  String get networkChooseServerType;

  /// No description provided for @networkChooseServerTypeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick how your music server is accessed. You test the connection and set up sync next.'**
  String get networkChooseServerTypeSubtitle;

  /// No description provided for @networkScanLocalNetwork.
  ///
  /// In en, this message translates to:
  /// **'Scan local network'**
  String get networkScanLocalNetwork;

  /// No description provided for @networkNoServersFound.
  ///
  /// In en, this message translates to:
  /// **'No servers found'**
  String get networkNoServersFound;

  /// No description provided for @networkNoServersFoundSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try again, or set up your server manually.'**
  String get networkNoServersFoundSubtitle;

  /// No description provided for @networkScanHint.
  ///
  /// In en, this message translates to:
  /// **'Make sure your phone and server are on the same Wi-Fi network.'**
  String get networkScanHint;

  /// No description provided for @networkManualSetup.
  ///
  /// In en, this message translates to:
  /// **'Set up manually'**
  String get networkManualSetup;

  /// No description provided for @networkSaveAndSync.
  ///
  /// In en, this message translates to:
  /// **'Save & Sync'**
  String get networkSaveAndSync;

  /// No description provided for @networkServerRemovalFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not remove the server. Try again.'**
  String get networkServerRemovalFailed;

  /// No description provided for @networkDiscoveryTapToContinue.
  ///
  /// In en, this message translates to:
  /// **'Tap a discovered server to set it up.'**
  String get networkDiscoveryTapToContinue;

  /// No description provided for @networkSmbHost.
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get networkSmbHost;

  /// No description provided for @networkSmbPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get networkSmbPort;

  /// No description provided for @networkSmbShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get networkSmbShare;

  /// No description provided for @networkSmbFolder.
  ///
  /// In en, this message translates to:
  /// **'Folder (optional)'**
  String get networkSmbFolder;

  /// No description provided for @networkSmbHostHint.
  ///
  /// In en, this message translates to:
  /// **'192.168.1.20 or nas.local'**
  String get networkSmbHostHint;

  /// No description provided for @networkSmbShareHint.
  ///
  /// In en, this message translates to:
  /// **'music'**
  String get networkSmbShareHint;

  /// No description provided for @networkSmbFolderHint.
  ///
  /// In en, this message translates to:
  /// **'Music/Albums'**
  String get networkSmbFolderHint;

  /// No description provided for @networkCheckConnectionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Re-test reachability, sign-in, and library access.'**
  String get networkCheckConnectionsSubtitle;

  /// No description provided for @networkBrowseLibrary.
  ///
  /// In en, this message translates to:
  /// **'Browse library'**
  String get networkBrowseLibrary;

  /// No description provided for @networkBrowseEmpty.
  ///
  /// In en, this message translates to:
  /// **'No songs synced yet'**
  String get networkBrowseEmpty;

  /// No description provided for @networkSongsLabel.
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get networkSongsLabel;

  /// No description provided for @networkSmbBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse shares and folders'**
  String get networkSmbBrowse;

  /// No description provided for @networkSmbBrowseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick a share and the folder to sync'**
  String get networkSmbBrowseSubtitle;

  /// No description provided for @networkSmbChooserTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder'**
  String get networkSmbChooserTitle;

  /// No description provided for @networkSmbChooseShare.
  ///
  /// In en, this message translates to:
  /// **'Choose a share'**
  String get networkSmbChooseShare;

  /// No description provided for @networkSmbUseFolder.
  ///
  /// In en, this message translates to:
  /// **'Use this folder'**
  String get networkSmbUseFolder;

  /// No description provided for @networkSmbNoFolders.
  ///
  /// In en, this message translates to:
  /// **'No subfolders here'**
  String get networkSmbNoFolders;

  /// No description provided for @networkSmbParentFolder.
  ///
  /// In en, this message translates to:
  /// **'Up one level'**
  String get networkSmbParentFolder;

  /// No description provided for @networkSmbBrowseFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this folder.'**
  String get networkSmbBrowseFailed;

  /// No description provided for @networkSmbNoShares.
  ///
  /// In en, this message translates to:
  /// **'No shares found'**
  String get networkSmbNoShares;

  /// No description provided for @unknownGenre.
  ///
  /// In en, this message translates to:
  /// **'Unknown genre'**
  String get unknownGenre;

  /// No description provided for @librarySource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get librarySource;

  /// No description provided for @librarySourceAllMusic.
  ///
  /// In en, this message translates to:
  /// **'All music'**
  String get librarySourceAllMusic;

  /// No description provided for @librarySourceOnDevice.
  ///
  /// In en, this message translates to:
  /// **'On this device'**
  String get librarySourceOnDevice;

  /// No description provided for @librarySourceServers.
  ///
  /// In en, this message translates to:
  /// **'Servers'**
  String get librarySourceServers;

  /// No description provided for @librarySourceBrowseServer.
  ///
  /// In en, this message translates to:
  /// **'Browse server'**
  String get librarySourceBrowseServer;

  /// No description provided for @librarySourceManageSources.
  ///
  /// In en, this message translates to:
  /// **'Manage network sources'**
  String get librarySourceManageSources;

  /// No description provided for @genreBrowserTitle.
  ///
  /// In en, this message translates to:
  /// **'Genres'**
  String get genreBrowserTitle;

  /// No description provided for @networkBrowseSyncedLibrary.
  ///
  /// In en, this message translates to:
  /// **'Synced library'**
  String get networkBrowseSyncedLibrary;

  /// No description provided for @networkBrowseOnServer.
  ///
  /// In en, this message translates to:
  /// **'On server'**
  String get networkBrowseOnServer;

  /// No description provided for @networkBrowseChooseSync.
  ///
  /// In en, this message translates to:
  /// **'Choose what to sync'**
  String get networkBrowseChooseSync;

  /// No description provided for @networkBrowseScopeTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose what to sync'**
  String get networkBrowseScopeTitle;

  /// No description provided for @networkBrowseScopeEntire.
  ///
  /// In en, this message translates to:
  /// **'Entire server'**
  String get networkBrowseScopeEntire;

  /// No description provided for @networkBrowseScopeSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected libraries and folders'**
  String get networkBrowseScopeSelected;

  /// No description provided for @networkBrowseScopeHint.
  ///
  /// In en, this message translates to:
  /// **'Deselected music is hidden after the next successful sync. Your edits and playlists are kept.'**
  String get networkBrowseScopeHint;

  /// No description provided for @networkBrowseSaveScope.
  ///
  /// In en, this message translates to:
  /// **'Save & Sync'**
  String get networkBrowseSaveScope;

  /// No description provided for @networkBrowseLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get networkBrowseLoadMore;

  /// No description provided for @networkBrowseUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This server does not support remote browsing.'**
  String get networkBrowseUnsupported;

  /// No description provided for @networkBrowseOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this folder from the server.'**
  String get networkBrowseOpenFailed;

  /// No description provided for @networkBrowseSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get networkBrowseSyncNow;

  /// No description provided for @networkBrowseSelectedRoots.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String networkBrowseSelectedRoots(Object count);

  /// No description provided for @networkStorage.
  ///
  /// In en, this message translates to:
  /// **'Network storage'**
  String get networkStorage;

  /// No description provided for @offlineDownloadsSection.
  ///
  /// In en, this message translates to:
  /// **'Offline downloads'**
  String get offlineDownloadsSection;

  /// No description provided for @downloadedMusic.
  ///
  /// In en, this message translates to:
  /// **'Downloaded music'**
  String get downloadedMusic;

  /// No description provided for @downloadLocation.
  ///
  /// In en, this message translates to:
  /// **'Download location'**
  String get downloadLocation;

  /// No description provided for @availableSpace.
  ///
  /// In en, this message translates to:
  /// **'Available space'**
  String get availableSpace;

  /// No description provided for @manageDownloads.
  ///
  /// In en, this message translates to:
  /// **'Manage downloads'**
  String get manageDownloads;

  /// No description provided for @streamingCache.
  ///
  /// In en, this message translates to:
  /// **'Streaming cache'**
  String get streamingCache;

  /// No description provided for @cacheUsage.
  ///
  /// In en, this message translates to:
  /// **'Cache usage'**
  String get cacheUsage;

  /// No description provided for @cacheLimit.
  ///
  /// In en, this message translates to:
  /// **'Cache limit'**
  String get cacheLimit;

  /// No description provided for @clearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear cache'**
  String get clearCache;

  /// No description provided for @clearCacheConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear streaming cache?'**
  String get clearCacheConfirmTitle;

  /// No description provided for @clearCacheConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Temporary cached audio will be removed. Permanent offline downloads are kept.'**
  String get clearCacheConfirmBody;

  /// No description provided for @clearedCache.
  ///
  /// In en, this message translates to:
  /// **'Streaming cache cleared'**
  String get clearedCache;

  /// No description provided for @networkPreferences.
  ///
  /// In en, this message translates to:
  /// **'Network preferences'**
  String get networkPreferences;

  /// No description provided for @downloadWifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Download over Wi-Fi only'**
  String get downloadWifiOnly;

  /// No description provided for @downloadWifiOnlySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Wait for Wi-Fi or Ethernet before downloading offline music.'**
  String get downloadWifiOnlySubtitle;

  /// No description provided for @prefetchWifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Prefetch over Wi-Fi only'**
  String get prefetchWifiOnly;

  /// No description provided for @prefetchWifiOnlySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Wait for Wi-Fi or Ethernet before preparing upcoming tracks.'**
  String get prefetchWifiOnlySubtitle;

  /// No description provided for @storageByServer.
  ///
  /// In en, this message translates to:
  /// **'Storage by server'**
  String get storageByServer;

  /// No description provided for @downloadForOffline.
  ///
  /// In en, this message translates to:
  /// **'Download for offline'**
  String get downloadForOffline;

  /// No description provided for @removeDownload.
  ///
  /// In en, this message translates to:
  /// **'Remove download'**
  String get removeDownload;

  /// No description provided for @removeDownloadConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove saved copy?'**
  String get removeDownloadConfirmTitle;

  /// No description provided for @removeDownloadConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The saved original will be deleted from this device.'**
  String get removeDownloadConfirmBody;

  /// No description provided for @downloadQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued for offline download'**
  String get downloadQueued;

  /// No description provided for @downloadRemoved.
  ///
  /// In en, this message translates to:
  /// **'Offline download removed'**
  String get downloadRemoved;

  /// No description provided for @downloadQueue.
  ///
  /// In en, this message translates to:
  /// **'Download queue'**
  String get downloadQueue;

  /// No description provided for @waitingForWifi.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Wi-Fi'**
  String get waitingForWifi;

  /// No description provided for @waitingForStorage.
  ///
  /// In en, this message translates to:
  /// **'Waiting for storage'**
  String get waitingForStorage;

  /// No description provided for @waitingForSdCard.
  ///
  /// In en, this message translates to:
  /// **'Waiting for SD card'**
  String get waitingForSdCard;

  /// No description provided for @failedDownloads.
  ///
  /// In en, this message translates to:
  /// **'Failed downloads'**
  String get failedDownloads;

  /// No description provided for @clearQueue.
  ///
  /// In en, this message translates to:
  /// **'Clear queue'**
  String get clearQueue;

  /// No description provided for @offlineAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available offline'**
  String get offlineAvailable;

  /// No description provided for @offlineUpdateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get offlineUpdateAvailable;

  /// No description provided for @offlineServerCopyMissing.
  ///
  /// In en, this message translates to:
  /// **'Server copy missing'**
  String get offlineServerCopyMissing;

  /// No description provided for @offlineStorageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'SD card unavailable'**
  String get offlineStorageUnavailable;

  /// No description provided for @downloadAlbumForOffline.
  ///
  /// In en, this message translates to:
  /// **'Download album for offline'**
  String get downloadAlbumForOffline;

  /// No description provided for @downloadPlaylistForOffline.
  ///
  /// In en, this message translates to:
  /// **'Download playlist for offline'**
  String get downloadPlaylistForOffline;

  /// No description provided for @removeAlbumDownloads.
  ///
  /// In en, this message translates to:
  /// **'Remove album downloads'**
  String get removeAlbumDownloads;

  /// No description provided for @removePlaylistDownloads.
  ///
  /// In en, this message translates to:
  /// **'Remove playlist downloads'**
  String get removePlaylistDownloads;

  /// No description provided for @downloadInProgress.
  ///
  /// In en, this message translates to:
  /// **'Downloading offline copy'**
  String get downloadInProgress;

  /// No description provided for @librarySourceDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get librarySourceDownloaded;

  /// No description provided for @internalStorage.
  ///
  /// In en, this message translates to:
  /// **'Internal storage'**
  String get internalStorage;

  /// No description provided for @sdCardStorage.
  ///
  /// In en, this message translates to:
  /// **'SD card'**
  String get sdCardStorage;

  /// No description provided for @upnpResourceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'UPnP resource unavailable'**
  String get upnpResourceUnavailable;

  /// No description provided for @saveLocalCopy.
  ///
  /// In en, this message translates to:
  /// **'Save local copy'**
  String get saveLocalCopy;

  /// No description provided for @reloadFromServer.
  ///
  /// In en, this message translates to:
  /// **'Reload from server'**
  String get reloadFromServer;

  /// No description provided for @reloadedPlaylistFromServer.
  ///
  /// In en, this message translates to:
  /// **'Reloaded playlist from server.'**
  String get reloadedPlaylistFromServer;

  /// No description provided for @couldNotReloadPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Could not reload the playlist.'**
  String get couldNotReloadPlaylist;

  /// No description provided for @playlistSavedLocally.
  ///
  /// In en, this message translates to:
  /// **'Saved a local copy in your playlists.'**
  String get playlistSavedLocally;

  /// No description provided for @playlistChangedReorder.
  ///
  /// In en, this message translates to:
  /// **'The playlist changed on the server. Reorder was not saved.'**
  String get playlistChangedReorder;

  /// No description provided for @playlistChangedRemove.
  ///
  /// In en, this message translates to:
  /// **'The playlist changed on the server. The song was not removed.'**
  String get playlistChangedRemove;

  /// No description provided for @couldNotReorderPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Could not reorder the playlist.'**
  String get couldNotReorderPlaylist;

  /// No description provided for @couldNotRemoveSong.
  ///
  /// In en, this message translates to:
  /// **'Could not remove the song.'**
  String get couldNotRemoveSong;

  /// No description provided for @couldNotDeletePlaylist.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the playlist.'**
  String get couldNotDeletePlaylist;

  /// No description provided for @downloadCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Download complete'**
  String get downloadCompleteTitle;

  /// No description provided for @downloadCompleteBody.
  ///
  /// In en, this message translates to:
  /// **'{title} is available offline'**
  String downloadCompleteBody(String title);

  /// No description provided for @downloadsCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloads complete'**
  String get downloadsCompleteTitle;

  /// No description provided for @downloadsCompleteBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} track is available offline} other{{count} tracks are available offline}}'**
  String downloadsCompleteBody(int count);

  /// No description provided for @downloadsFinishedTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloads finished'**
  String get downloadsFinishedTitle;

  /// No description provided for @downloadsFinishedBody.
  ///
  /// In en, this message translates to:
  /// **'{completed} downloaded, {failed} failed'**
  String downloadsFinishedBody(int completed, int failed);

  /// No description provided for @restoreFolderAccess.
  ///
  /// In en, this message translates to:
  /// **'Restore folder access'**
  String get restoreFolderAccess;

  /// No description provided for @scanMetadataProgress.
  ///
  /// In en, this message translates to:
  /// **'{processed} of {total} metadata files'**
  String scanMetadataProgress(int processed, int total);

  /// No description provided for @scanCueTracksFound.
  ///
  /// In en, this message translates to:
  /// **'{count} CUE tracks'**
  String scanCueTracksFound(int count);

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Automatic sync'**
  String get networkAutoSync;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Refresh this server\'s library in the background on a schedule.'**
  String get networkAutoSyncSubtitle;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Run a library sync once before enabling automatic sync.'**
  String get networkAutoSyncRequiresSync;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Frequency'**
  String get networkAutoSyncFrequency;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Every {hours} hours'**
  String networkAutoSyncEveryHours(int hours);

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi or Ethernet only'**
  String get networkAutoSyncWifiOnly;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Skip mobile data, VPN and unknown connections.'**
  String get networkAutoSyncWifiOnlySubtitle;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Only while charging'**
  String get networkAutoSyncChargingOnly;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Wait until the phone is charging.'**
  String get networkAutoSyncChargingOnlySubtitle;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Last successful library sync'**
  String get networkAutoSyncLastSuccess;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Next eligible sync'**
  String get networkAutoSyncNextEligible;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get networkAutoSyncWaiting;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Waiting for a connection'**
  String get networkAutoSyncWaitingOffline;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Waiting for Wi-Fi or Ethernet'**
  String get networkAutoSyncWaitingWifi;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Waiting for charging'**
  String get networkAutoSyncWaitingCharging;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Automatic sync is paused'**
  String get networkAutoSyncWaitingSuspended;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Waiting until you review the selected sync scope'**
  String get networkAutoSyncWaitingPendingScope;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Waiting for the next interval'**
  String get networkAutoSyncWaitingNotDue;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Paused because sign-in failed. Update credentials, then resume.'**
  String get networkAutoSyncPausedAuth;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Paused because the server returned an empty library. Check the server, then resume.'**
  String get networkAutoSyncPausedEmpty;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Resume automatic sync'**
  String get networkAutoSyncResume;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Android may delay background syncs while the phone is in Doze mode, low on battery or when Flick is force-stopped. Successful scheduled syncs stay quiet.'**
  String get networkAutoSyncAndroidNote;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Could not save automatic sync settings.'**
  String get networkAutoSyncSaveFailed;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get networkSyncTriggerManual;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get networkSyncTriggerScheduled;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get networkSyncTriggerRetry;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Sync all'**
  String get networkSyncTriggerSyncAll;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Scope change'**
  String get networkSyncTriggerScopeChange;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Full inventory'**
  String get networkSyncReconciliationAuthoritative;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Changed items'**
  String get networkSyncReconciliationDelta;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'No track changes'**
  String get networkSyncReconciliationUnchanged;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Sync history'**
  String get networkSyncHistory;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Recent manual and scheduled runs'**
  String get networkSyncHistorySubtitle;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'No sync runs recorded yet'**
  String get networkSyncHistoryEmpty;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get networkSyncHistoryViewAll;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get networkSyncHistoryClear;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Remove all sync history for this server? Current library and downloads are kept.'**
  String get networkSyncHistoryClearConfirm;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Sync history cleared'**
  String get networkSyncHistoryCleared;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Changes'**
  String get networkSyncHistoryCounters;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'{added} added · {updated} updated · {removed} removed'**
  String networkSyncHistoryChanges(int added, int updated, int removed);

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'{count} retries'**
  String networkSyncHistoryRetries(int count);

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get networkSyncHistoryDuration;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'{seconds}s'**
  String networkSyncHistoryDurationValue(int seconds);

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Library updated'**
  String get networkSyncHistoryCommitted;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Library unchanged'**
  String get networkSyncHistoryNotCommitted;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Sync run #{generation}'**
  String networkSyncHistoryRunTitle(int generation);

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Requested mode'**
  String get networkSyncHistoryRequestedMode;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Applied mode'**
  String get networkSyncHistoryEffectiveMode;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Reconciliation'**
  String get networkSyncHistoryReconciliation;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Protocol'**
  String get networkSyncHistoryProtocol;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Trigger'**
  String get networkSyncHistoryTrigger;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get networkSyncHistoryFinishedAt;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Update credentials'**
  String get networkSyncActionUpdateCredentials;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get networkSyncActionTestConnection;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Check server access'**
  String get networkSyncActionCheckAccess;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Run diagnostics'**
  String get networkSyncActionRunDiagnostics;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Manage storage'**
  String get networkSyncActionManageStorage;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Retry sync'**
  String get networkSyncActionRetrySync;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Review library'**
  String get networkSyncActionReviewLibrary;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Credentials updated. Retry the sync now, or resume automatic sync if it was paused.'**
  String get networkSyncCredentialsUpdatedMessage;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Flick keeps 512 MiB free on the download volume so playback and system updates do not fail.'**
  String get networkStorageReserveNote;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Clearing temporary cache frees space and keeps permanent offline downloads.'**
  String get networkStorageCacheNote;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'{count} downloaded files are unavailable because their storage volume is offline.'**
  String networkStorageUnavailableFiles(int count);

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'The server no longer has these tracks. Review them to remove stale downloads.'**
  String get networkStorageSourceMissingHint;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Newer copies are available on the server. Refresh downloads to update them.'**
  String get networkStorageUpdateAvailableHint;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Refresh available updates'**
  String get networkStorageRefreshDownloads;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Download storage is unavailable. Connect the SD card or choose another location.'**
  String get networkStorageNoVolume;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Some downloads are waiting for storage or Wi-Fi.'**
  String get networkStorageWaitingJobs;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Changing location affects new downloads only; existing downloads stay where they are.'**
  String get networkStorageChangeLocationNote;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'Downloads needing attention'**
  String get networkStorageFlaggedDownloads;

  /// Network sync scheduling, history and offline storage UI
  ///
  /// In en, this message translates to:
  /// **'{downloaded} of {total} downloaded'**
  String offlineDownloadedOfTotal(int downloaded, int total);

  /// No description provided for @matchSource.
  ///
  /// In en, this message translates to:
  /// **'Match source'**
  String get matchSource;

  /// No description provided for @matchSourceFormatDescription.
  ///
  /// In en, this message translates to:
  /// **'Keep the song\'s own sample rate and bit depth when the DAC supports it'**
  String get matchSourceFormatDescription;

  /// No description provided for @usbDacChooseOutputTitle.
  ///
  /// In en, this message translates to:
  /// **'USB DAC connected'**
  String get usbDacChooseOutputTitle;

  /// USB DAC output choice prompt
  ///
  /// In en, this message translates to:
  /// **'How should Flick play through {device}?'**
  String usbDacChooseOutputMessage(String device);

  /// No description provided for @usbDacAndroidShared.
  ///
  /// In en, this message translates to:
  /// **'Android audio (shared mixer)'**
  String get usbDacAndroidShared;

  /// No description provided for @usbDacAndroidSharedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Uses Android\'s USB audio path and system volume.'**
  String get usbDacAndroidSharedSubtitle;

  /// No description provided for @usbDacDirectDsp.
  ///
  /// In en, this message translates to:
  /// **'Direct USB with DSP'**
  String get usbDacDirectDsp;

  /// No description provided for @usbDacDirectDspSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Flick controls the DAC directly with EQ, DSP, and software volume. Bit-perfect is off.'**
  String get usbDacDirectDspSubtitle;

  /// No description provided for @usbDacDirectBitPerfect.
  ///
  /// In en, this message translates to:
  /// **'Direct USB bit-perfect'**
  String get usbDacDirectBitPerfect;

  /// No description provided for @usbDacDirectBitPerfectSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bypasses Android mixing and DSP for the cleanest path.'**
  String get usbDacDirectBitPerfectSubtitle;

  /// No description provided for @usbDacDirectVolumeOnly.
  ///
  /// In en, this message translates to:
  /// **'Direct USB — Volume only'**
  String get usbDacDirectVolumeOnly;

  /// No description provided for @usbDacDirectVolumeOnlySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keeps the source sample rate when supported, bypasses Android mixing and effects, and enables volume control. Bit-perfect is off.'**
  String get usbDacDirectVolumeOnlySubtitle;

  /// No description provided for @disabledInVolumeOnlyUsbDac.
  ///
  /// In en, this message translates to:
  /// **'Disabled in Volume only mode (source rate is preserved)'**
  String get disabledInVolumeOnlyUsbDac;

  /// No description provided for @enableSoftwareVolume.
  ///
  /// In en, this message translates to:
  /// **'Enable software volume'**
  String get enableSoftwareVolume;

  /// No description provided for @enableSoftwareVolumeTitle.
  ///
  /// In en, this message translates to:
  /// **'Use software volume?'**
  String get enableSoftwareVolumeTitle;

  /// No description provided for @enableSoftwareVolumeMessage.
  ///
  /// In en, this message translates to:
  /// **'Volume only turns off Bit Perfect and applies software attenuation, which changes the audio samples. Flick keeps the source sample rate when your DAC supports it.'**
  String get enableSoftwareVolumeMessage;

  /// No description provided for @sourceFormat.
  ///
  /// In en, this message translates to:
  /// **'Source format'**
  String get sourceFormat;

  /// No description provided for @requestedOutputFormat.
  ///
  /// In en, this message translates to:
  /// **'Requested format'**
  String get requestedOutputFormat;

  /// No description provided for @negotiatedUsbFormat.
  ///
  /// In en, this message translates to:
  /// **'Negotiated USB format'**
  String get negotiatedUsbFormat;

  /// No description provided for @usbOutputFormatStrategy.
  ///
  /// In en, this message translates to:
  /// **'Output format strategy'**
  String get usbOutputFormatStrategy;

  /// No description provided for @resamplingActiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Resampling active'**
  String get resamplingActiveLabel;

  /// No description provided for @resamplingInactiveLabel.
  ///
  /// In en, this message translates to:
  /// **'No resampling'**
  String get resamplingInactiveLabel;

  /// No description provided for @dspProcessingActive.
  ///
  /// In en, this message translates to:
  /// **'DSP processing active'**
  String get dspProcessingActive;

  /// No description provided for @bitPerfectProcessingBypassed.
  ///
  /// In en, this message translates to:
  /// **'Bit-perfect path · DSP bypassed'**
  String get bitPerfectProcessingBypassed;

  /// USB DAC output mode selection confirmation
  ///
  /// In en, this message translates to:
  /// **'{mode} enabled for {device}.'**
  String usbDacOutputModeApplied(String mode, String device);

  /// USB DAC output mode selection failure
  ///
  /// In en, this message translates to:
  /// **'Could not switch {device} to {mode}. Check the USB diagnostics.'**
  String usbDacOutputModeFailed(String mode, String device);

  /// Canary build flavor label in App Info.
  ///
  /// In en, this message translates to:
  /// **'nightly — test build'**
  String get buildFlavorCanary;

  /// GitHub update banner title for canary builds.
  ///
  /// In en, this message translates to:
  /// **'Nightly Update Available'**
  String get canaryUpdateAvailable;

  /// Explains that the offered canary build is for testing.
  ///
  /// In en, this message translates to:
  /// **'A new nightly build is available for testing.'**
  String get canaryUpdateSubtitle;

  /// Action label for downloading the canary APK.
  ///
  /// In en, this message translates to:
  /// **'Download Nightly'**
  String get downloadCanaryUpdate;

  /// Subtitle for downloading the canary APK.
  ///
  /// In en, this message translates to:
  /// **'Get the latest nightly build from GitHub.'**
  String get getCanaryUpdate;

  /// Describes automatic canary update checks.
  ///
  /// In en, this message translates to:
  /// **'Flick checks the nightly release on GitHub whenever you are online'**
  String get flickChecksCanaryChannelFor;

  /// Shown while the canary APK is downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading nightly update…'**
  String get canaryUpdateDownloading;

  /// Shown while the canary APK is downloading with a percentage.
  ///
  /// In en, this message translates to:
  /// **'Downloading nightly update… {percent}%'**
  String canaryUpdateDownloadingPercent(int percent);

  /// Shown while the downloaded canary APK is being verified.
  ///
  /// In en, this message translates to:
  /// **'Verifying nightly update…'**
  String get canaryUpdateVerifying;

  /// Shown when the canary APK checksum or signature is invalid.
  ///
  /// In en, this message translates to:
  /// **'The downloaded update could not be verified.'**
  String get canaryUpdateVerificationFailed;

  /// Shown when Android needs the unknown-apps install permission.
  ///
  /// In en, this message translates to:
  /// **'Allow installs for Flick Nightly, then return to Flick to continue.'**
  String get canaryUpdatePermissionRequired;

  /// Button that opens the install unknown apps permission screen.
  ///
  /// In en, this message translates to:
  /// **'Allow installs'**
  String get canaryUpdateAllowInstalls;

  /// Shown after the system package installer session starts.
  ///
  /// In en, this message translates to:
  /// **'Confirm the update in the system installer.'**
  String get canaryUpdateInstalling;

  /// Generic failure message for the canary in-app updater.
  ///
  /// In en, this message translates to:
  /// **'Could not install the nightly update.'**
  String get canaryUpdateFailed;

  /// Shown when the user cancels the system installer prompt.
  ///
  /// In en, this message translates to:
  /// **'Nightly update canceled.'**
  String get canaryUpdateCanceled;

  /// Shown when the package installer reports success.
  ///
  /// In en, this message translates to:
  /// **'Nightly update installed.'**
  String get canaryUpdateInstalled;

  /// Settings copy for startup volume reduction or scrobble submission.
  ///
  /// In en, this message translates to:
  /// **'Reduce volume on startup'**
  String get reduceVolumeOnStartup;

  /// Settings copy for startup volume reduction or scrobble submission.
  ///
  /// In en, this message translates to:
  /// **'Lower playback to a safe level when Flick opens with headphones connected. New connections are always lowered.'**
  String get reduceVolumeOnStartupSubtitle;

  /// Settings copy for startup volume reduction or scrobble submission.
  ///
  /// In en, this message translates to:
  /// **'Scrobble to Last.fm'**
  String get scrobbleToLastFm;

  /// Settings copy for startup volume reduction or scrobble submission.
  ///
  /// In en, this message translates to:
  /// **'Only send plays while connected and this is on. Turning it off discards unsent scrobbles.'**
  String get scrobbleToLastFmSubtitle;

  /// Settings copy for startup volume reduction or scrobble submission.
  ///
  /// In en, this message translates to:
  /// **'Scrobble to ListenBrainz'**
  String get scrobbleToListenBrainz;

  /// Settings copy for startup volume reduction or scrobble submission.
  ///
  /// In en, this message translates to:
  /// **'Only send listens while connected and this is on. Turning it off discards unsent listens.'**
  String get scrobbleToListenBrainzSubtitle;

  /// Settings copy for startup volume reduction or scrobble submission.
  ///
  /// In en, this message translates to:
  /// **'Scrobbling is paused'**
  String get scrobblingPaused;

  /// OPRA provider label.
  ///
  /// In en, this message translates to:
  /// **'OPRA'**
  String get autoeqProviderOpra;

  /// Squiglink provider label.
  ///
  /// In en, this message translates to:
  /// **'Squiglink'**
  String get autoeqProviderSquiglink;

  /// Shown when one online provider fails while others return results.
  ///
  /// In en, this message translates to:
  /// **'Some online providers failed: {arg1}'**
  String autoeqOnlinePartialFailure(Object arg1);

  /// Status when Squiglink measurement search returns results.
  ///
  /// In en, this message translates to:
  /// **'{arg1} Squiglink measurements. Pick one to fit EQ.'**
  String autoeqSquiglinkMeasurements(Object arg1);

  /// Title of the on-device Squiglink PEQ fitting sheet.
  ///
  /// In en, this message translates to:
  /// **'Fit EQ from measurement'**
  String get autoeqFitSheetTitle;

  /// Label for the flat target curve used by the PEQ fitter.
  ///
  /// In en, this message translates to:
  /// **'Flat target'**
  String get autoeqFlatTarget;

  /// Button to import a user-supplied target curve file.
  ///
  /// In en, this message translates to:
  /// **'Import target'**
  String get autoeqImportTarget;

  /// Button that starts parametric EQ fitting.
  ///
  /// In en, this message translates to:
  /// **'Fit EQ'**
  String get autoeqFitAction;

  /// Progress label while fitting a parametric EQ.
  ///
  /// In en, this message translates to:
  /// **'Fitting...'**
  String get autoeqFitting;

  /// Summary of a locally fitted parametric EQ.
  ///
  /// In en, this message translates to:
  /// **'{arg1} bands · residual {arg2} dB RMS · preamp {arg3} dB'**
  String autoeqFitResult(Object arg1, Object arg2, Object arg3);

  /// Error when a measurement cannot be loaded or fitted.
  ///
  /// In en, this message translates to:
  /// **'Could not fit this measurement.'**
  String get autoeqFitFailed;

  /// Error when an imported target curve file is invalid.
  ///
  /// In en, this message translates to:
  /// **'Could not read that target curve.'**
  String get autoeqTargetImportFailed;

  /// Attribution shown on the Squiglink fitting sheet.
  ///
  /// In en, this message translates to:
  /// **'Measurement by {arg1} via {arg2}. Preset generated on this device.'**
  String autoeqMeasurementAttribution(Object arg1, Object arg2);

  /// Required OPRA attribution shown when OPRA presets are shown.
  ///
  /// In en, this message translates to:
  /// **'OPRA presets by their credited creators via OPRA (Open Profiles for Revealing Audio). OPRA data is licensed CC BY-SA 4.0.'**
  String get autoeqOpraAttribution;

  /// Link label to the OPRA GitHub project.
  ///
  /// In en, this message translates to:
  /// **'Open OPRA project'**
  String get autoeqOpraOpenProject;

  /// No description provided for @couldNotEmbedArtwork.
  ///
  /// In en, this message translates to:
  /// **'Could not embed artwork in the audio file.'**
  String get couldNotEmbedArtwork;

  /// No description provided for @couldNotEmbedArtworkWithReason.
  ///
  /// In en, this message translates to:
  /// **'Could not embed artwork: {error}'**
  String couldNotEmbedArtworkWithReason(String error);

  /// No description provided for @couldNotRestoreOriginalAudioFile.
  ///
  /// In en, this message translates to:
  /// **'Could not restore the original audio file. The file may be damaged.'**
  String get couldNotRestoreOriginalAudioFile;

  /// No description provided for @couldNotVerifyEmbeddedArtwork.
  ///
  /// In en, this message translates to:
  /// **'Could not verify the embedded artwork; the original file was restored.'**
  String get couldNotVerifyEmbeddedArtwork;

  /// No description provided for @fileChangedWhileEmbeddingArtwork.
  ///
  /// In en, this message translates to:
  /// **'The audio file changed while embedding artwork. Try again.'**
  String get fileChangedWhileEmbeddingArtwork;

  /// No description provided for @onlyLocalSongsCanEmbedArtwork.
  ///
  /// In en, this message translates to:
  /// **'Only local songs can have artwork embedded.'**
  String get onlyLocalSongsCanEmbedArtwork;

  /// No description provided for @onlyFlacAndMp3SupportArtworkEmbedding.
  ///
  /// In en, this message translates to:
  /// **'Embedding artwork is currently supported for FLAC and MP3 files only.'**
  String get onlyFlacAndMp3SupportArtworkEmbedding;

  /// No description provided for @embedInAudioFile.
  ///
  /// In en, this message translates to:
  /// **'Embed in audio file'**
  String get embedInAudioFile;

  /// No description provided for @embedArtworkOnlySong.
  ///
  /// In en, this message translates to:
  /// **'Embedding affects only this song.'**
  String get embedArtworkOnlySong;

  /// No description provided for @embedArtworkOnlineUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Online artwork can\'t be embedded. Pick a local JPEG or PNG you own or have permission to use.'**
  String get embedArtworkOnlineUnavailable;

  /// No description provided for @embedArtworkConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Embed artwork in this file?'**
  String get embedArtworkConfirmTitle;

  /// No description provided for @embedArtworkConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Flick will replace the front cover embedded in this audio file. Other tags, pictures, and the audio data are preserved. The original file is restored if the write fails.'**
  String get embedArtworkConfirmBody;

  /// No description provided for @embedArtworkRightsConfirmation.
  ///
  /// In en, this message translates to:
  /// **'I own this image or have permission to use it.'**
  String get embedArtworkRightsConfirmation;

  /// No description provided for @embedArtworkConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Embed'**
  String get embedArtworkConfirmButton;

  /// No description provided for @embeddedArtworkFor.
  ///
  /// In en, this message translates to:
  /// **'Embedded artwork in {title}'**
  String embeddedArtworkFor(String title);

  /// Album grid column preference label.
  ///
  /// In en, this message translates to:
  /// **'Grid columns'**
  String get gridColumns;

  /// Subtitle for automatic album grid columns.
  ///
  /// In en, this message translates to:
  /// **'Fits the screen width'**
  String get gridColumnsAutomaticHint;

  /// Title for an explicit album grid column count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 column} other{{count} columns}}'**
  String albumGridColumnsValue(int count);

  /// Display setting for the individual-song grid browser.
  ///
  /// In en, this message translates to:
  /// **'Song View: Grid'**
  String get songViewGrid;

  /// Subtitle for the grid songs browser setting.
  ///
  /// In en, this message translates to:
  /// **'Use the grid songs browser'**
  String get useTheGridSongsBrowser;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'en',
    'es',
    'fr',
    'ja',
    'tl',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'tl':
      {
        switch (locale.scriptCode) {
          case 'Tglg':
            return AppLocalizationsTlTglg();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'ja':
      return AppLocalizationsJa();
    case 'tl':
      return AppLocalizationsTl();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
