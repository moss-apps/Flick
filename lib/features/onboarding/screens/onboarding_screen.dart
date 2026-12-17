import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flick/core/theme/app_system_ui.dart';
import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/features/onboarding/widgets/onboarding_action_highlight.dart';
import 'package:flick/features/onboarding/widgets/onboarding_poster.dart';
import 'package:flick/features/onboarding/widgets/onboarding_scan_progress.dart';
import 'package:flick/features/recap/widgets/replay_style.dart';
import 'package:flick/l10n/l10n.dart';
import 'package:flick/providers/onboarding_provider.dart';
import 'package:flick/providers/music_folder_import_provider.dart';
import 'package:flick/providers/songs_provider.dart';
import 'package:flick/providers/tutorial_provider.dart';
import 'package:flick/widgets/common/music_folder_import_panel.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const int _totalPages = 5;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToNext() {
    if (_currentPage == _totalPages - 1) {
      _complete();
      return;
    }
    final duration = ReplayStyle.duration(context);
    if (duration == Duration.zero) {
      _pageController.jumpToPage(_currentPage + 1);
    } else {
      _pageController.animateToPage(
        _currentPage + 1,
        duration: duration,
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _complete({bool showTour = false}) {
    final tutorial = ref.read(tutorialProvider.notifier);
    final hasMusic = (ref.read(librarySongCountProvider).value ?? 0) > 0;
    ref.read(onboardingCompletedProvider.notifier).complete();
    if (Navigator.of(context).canPop()) {
      if (showTour) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      } else {
        Navigator.of(context).pop();
      }
    }
    if (showTour) {
      tutorial.start(hasMusic: hasMusic);
    }
  }

  bool _canRetryImport(MusicFolderImportState state) =>
      state.folderUri != null &&
      {
        MusicFolderImportStatus.failed,
        MusicFolderImportStatus.cancelled,
        MusicFolderImportStatus.unavailable,
        MusicFolderImportStatus.interrupted,
        MusicFolderImportStatus.busy,
      }.contains(state.status);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n.englishForFilipino;
    // Taglish deliberately keeps its supplied welcome and English guidance.
    final titles = [
      context.l10n.onboardingWelcomeTitle,
      l10n.onboardingLibraryTitle,
      l10n.onboardingBrowseTitle,
      l10n.onboardingPlaybackTitle,
      l10n.onboardingReadyTitle,
    ];
    final descriptions = [
      l10n.onboardingWelcomeBody,
      l10n.onboardingLibraryBody,
      l10n.onboardingBrowseBody,
      l10n.onboardingPlaybackBody,
      l10n.onboardingReadyBody,
    ];
    final colors = OnboardingPosterColors.forPage(_currentPage);
    final importState = ref.watch(musicFolderImportProvider);
    final importing = importState.isBusy;
    final hasMusic = (ref.watch(librarySongCountProvider).value ?? 0) > 0;
    final showScanArtwork = {
      MusicFolderImportStatus.scanning,
      MusicFolderImportStatus.stopping,
      MusicFolderImportStatus.imported,
      MusicFolderImportStatus.empty,
    }.contains(importState.status);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.forBackground(colors.background),
      child: Scaffold(
        backgroundColor: colors.background,
        body: AnimatedContainer(
          duration: ReplayStyle.duration(context),
          curve: Curves.easeOutCubic,
          color: colors.background,
          child: SafeArea(
            child: Column(
              children: [
                _frame(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 60,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              'Flick',
                              // Fixed-size logotype, not guidance copy.
                              textScaler: TextScaler.noScaling,
                              style: _type(24, colors.foreground).copyWith(
                                fontWeight: FontWeight.w700,
                                fontStyle: FontStyle.italic,
                                letterSpacing: -0.7,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Divider(
                            color: colors.foreground.withValues(alpha: 0.3),
                            height: 1,
                          ),
                        ),
                        const SizedBox(width: 12),
                        if (_currentPage < _totalPages - 1)
                          TextButton(
                            onPressed: _complete,
                            style: TextButton.styleFrom(
                              foregroundColor: colors.foreground,
                              minimumSize: const Size(48, 48),
                              textStyle: _type(15, colors.foreground),
                              shape: const RoundedRectangleBorder(),
                            ),
                            child: Text(l10n.skip),
                          )
                        else
                          const SizedBox(width: 48, height: 48),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _totalPages,
                    onPageChanged: (index) {
                      setState(() => _currentPage = index);
                    },
                    itemBuilder: (context, index) => OnboardingPoster(
                      index: index,
                      title: titles[index],
                      description: descriptions[index],
                      active: index == _currentPage,
                      artwork: (index == 1 || index == 4) && showScanArtwork
                          ? OnboardingScanProgress(
                              importState: importState,
                              active: index == _currentPage,
                              foreground: OnboardingPosterColors.forPage(
                                index,
                              ).foreground,
                              accent: OnboardingPosterColors.forPage(
                                index,
                              ).accent,
                            )
                          : null,
                      content: index == 1 || index == 4 || importing
                          ? MusicFolderImportPanel(
                              foreground: OnboardingPosterColors.forPage(
                                index,
                              ).foreground,
                              accent: OnboardingPosterColors.forPage(
                                index,
                              ).button,
                              accentForeground: OnboardingPosterColors.forPage(
                                index,
                              ).onButton,
                              showLibraryCount: index == 1 || index == 4,
                              showProgress:
                                  !(index == 1 || index == 4) ||
                                  !showScanArtwork,
                              showActions:
                                  index != 1 ||
                                  _canRetryImport(importState) ||
                                  hasMusic && !importing,
                            )
                          : null,
                    ),
                  ),
                ),
                _frame(child: _buildFooter(colors, l10n)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _frame({required Widget child}) => Align(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 960),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: child,
      ),
    ),
  );

  Widget _buildFooter(OnboardingPosterColors colors, AppLocalizations l10n) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.foreground.withValues(alpha: 0.3)),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 20),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final progress = _buildProgress(colors);
            final importState = ref.watch(musicFolderImportProvider);
            final importer = ref.read(musicFolderImportProvider.notifier);
            final hasMusic =
                (ref.watch(librarySongCountProvider).value ?? 0) > 0;
            final libraryPage = _currentPage == 1;
            final canRetry = _canRetryImport(importState);
            final continueLibrary =
                importState.isBusy ||
                importState.status == MusicFolderImportStatus.imported ||
                (hasMusic &&
                    importState.status == MusicFolderImportStatus.idle);
            final chooseLibrary = libraryPage && !continueLibrary;
            final lastPage = _currentPage == _totalPages - 1;
            final action = OnboardingActionHighlight(
              active: chooseLibrary && !canRetry,
              color: colors.button,
              child: FilledButton(
                onPressed: lastPage
                    ? () => _complete(showTour: true)
                    : chooseLibrary
                    ? canRetry
                          ? importer.retry
                          : importer.discoverAutomatically
                    : _goToNext,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.button,
                  foregroundColor: colors.onButton,
                  minimumSize: const Size(144, 56),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(2),
                  ),
                  textStyle: _type(
                    16,
                    colors.onButton,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        lastPage
                            ? l10n.onboardingShowMeAround
                            : chooseLibrary
                            ? canRetry
                                  ? l10n.retry
                                  : l10n.findMusicAutomatically
                            : l10n.next,
                      ),
                    ),
                    const SizedBox(width: 20),
                    Icon(
                      chooseLibrary
                          ? canRetry
                                ? LucideIcons.rotateCcw
                                : LucideIcons.scanSearch
                          : LucideIcons.arrowRight,
                      size: 20,
                    ),
                  ],
                ),
              ),
            );
            final canStop =
                libraryPage &&
                importState.status == MusicFolderImportStatus.scanning;
            final showSecondary =
                lastPage || libraryPage && (!hasMusic || importState.isBusy);
            final chooseFoldersSecondary =
                libraryPage && !importState.isBusy && !canStop;
            final secondary = TextButton(
              onPressed: lastPage
                  ? _complete
                  : canStop
                  ? importer.stop
                  : chooseFoldersSecondary
                  ? importer.chooseFolder
                  : _goToNext,
              style: TextButton.styleFrom(
                foregroundColor: colors.foreground,
                minimumSize: const Size(48, 48),
                textStyle: _type(16, colors.foreground),
              ),
              child: Text(
                lastPage
                    ? hasMusic
                          ? l10n.onboardingStartListening
                          : l10n.onboardingExplore
                    : canStop
                    ? l10n.stop
                    : chooseFoldersSecondary
                    ? l10n.chooseMusicFolders
                    : l10n.tourNotNow,
                textAlign: TextAlign.center,
              ),
            );
            // Wide, short windows keep actions beside one another so enlarged
            // text does not reduce the scrollable poster to a single line.
            if (MediaQuery.sizeOf(context).height < 480 &&
                constraints.maxWidth >= 620) {
              return Row(
                children: [
                  progress,
                  const SizedBox(width: 16),
                  Expanded(flex: 3, child: action),
                  if (showSecondary) ...[
                    const SizedBox(width: 12),
                    Flexible(flex: 2, child: secondary),
                  ],
                ],
              );
            }
            // Give translated/scaled labels the whole row before shrinking art.
            if (constraints.maxWidth < 320 ||
                MediaQuery.textScalerOf(context).scale(16) > 21) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  progress,
                  const SizedBox(height: 12),
                  action,
                  if (showSecondary) secondary,
                ],
              );
            }
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                progress,
                const SizedBox(width: 16),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [action, if (showSecondary) secondary],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildProgress(OnboardingPosterColors colors) => Semantics(
    value: '${_currentPage + 1} / $_totalPages',
    liveRegion: true,
    child: ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${(_currentPage + 1).toString().padLeft(2, '0')} / 05',
            style: _type(
              13,
              colors.foreground,
            ).copyWith(fontWeight: FontWeight.w700, letterSpacing: 1),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(_totalPages, (index) {
              return Container(
                width: 7,
                height: 7,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.foreground.withValues(
                    alpha: index == _currentPage ? 1 : 0.25,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    ),
  );

  TextStyle _type(double size, Color color) => TextStyle(
    fontFamily: 'GoogleSansFlex',
    fontFamilyFallback: AppTheme.fontFamilyFallback,
    fontSize: size,
    color: color,
  );
}
