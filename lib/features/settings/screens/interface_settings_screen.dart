import 'package:flick/widgets/common/flick_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/utils/app_haptics.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/services/milestone_service.dart';
import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:flick/features/settings/widgets/language_settings_section.dart';
import 'package:flick/features/settings/screens/bottom_bar_settings_screen.dart';
import 'package:flick/features/settings/screens/visualizer_settings_screen.dart';
import 'package:flick/l10n/settings_l10n.dart';

class InterfaceSettingsScreen extends ConsumerWidget {
  const InterfaceSettingsScreen({super.key, this.initialSection});

  final String? initialSection;

  Future<void> _confirmResetStreak(BuildContext context) async {
    final confirmed = await FlickDialogs.confirm(
      context,
      title: l10n.englishForFilipino.resetStreakData,
      message:
          l10n.thisClearsYourCurrentDayStreak,
      confirmLabel: l10n.englishForFilipino.reset,
      destructive: true,
    );
    if (confirmed) {
      await MilestoneService().clearStreakData();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appPreferences = ref.watch(appPreferencesProvider);

    return SettingsScaffold(
      title: l10n.englishForFilipino.interfaceLabel,
      initialSection: initialSection,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsSectionHeader(context.l10n.englishForFilipino.language, sectionId: 'language'),
          const LanguageSettingsSection(),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(l10n.englishForFilipino.interfaceLabel, sectionId: 'interfaceLabel'),
          SettingsCard(
            children: [
              ToggleSetting(
                icon: LucideIcons.activity,
                title: l10n.englishForFilipino.animations,
                subtitle: l10n.enableAnimatedTransitionsAndEffects,
                value: appPreferences.animationsEnabled,
                onChanged: (value) {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setAnimationsEnabled(value);
                  AppConstants.setAnimationsEnabled(value);
                },
              ),
              const SettingsDivider(),
              ToggleSetting(
                icon: LucideIcons.square,
                title: l10n.englishForFilipino.showOutlineBorders,
                subtitle: l10n.showOutlineBordersDescription,
                value: appPreferences.showOutlineBorders,
                onChanged: (value) {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setShowOutlineBorders(value);
                },
              ),
              const SettingsDivider(),
              ToggleSetting(
                icon: LucideIcons.vibrate,
                title: l10n.englishForFilipino.hapticFeedback,
                subtitle: l10n.enableVibrationOnInteractions,
                value: appPreferences.hapticsEnabled,
                onChanged: (value) {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setHapticsEnabled(value);
                  AppHaptics.setEnabled(value);
                },
              ),
              const SettingsDivider(),
              ToggleSetting(
                icon: LucideIcons.wifiOff,
                title: context.l10n.englishForFilipino.connectionNotices,
                subtitle: l10n.connectionNoticesDescription,
                value: appPreferences.connectionNoticesEnabled,
                onChanged: (value) {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setConnectionNoticesEnabled(value);
                },
              ),
              const SettingsDivider(),
              ToggleSetting(
                icon: LucideIcons.arrowLeftRight,
                title: l10n.englishForFilipino.swipeActions,
                subtitle: l10n.swipeSongsLeftToQueueOr,
                value: appPreferences.swipeActionsEnabled,
                onChanged: (value) {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setSwipeActionsEnabled(value);
                },
              ),
              const SettingsDivider(),
              ToggleSetting(
                icon: LucideIcons.keyboard,
                title: l10n.englishForFilipino.autoFocusSearch,
                subtitle: l10n.automaticallyOpenKeyboardWhenSwitchingTo,
                value: appPreferences.autoFocusSearch,
                onChanged: (value) {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setAutoFocusSearch(value);
                },
              ),
              const SettingsDivider(),
              ToggleSetting(
                icon: LucideIcons.layoutGrid,
                title: l10n.englishForFilipino.libraryGlanceCard,
                subtitle: l10n.showTheAtAGlanceSummary,
                value: !appPreferences.glanceCardHidden,
                onChanged: (value) {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setGlanceCardHidden(!value);
                },
              ),
              const SettingsDivider(),
              ToggleSetting(
                icon: LucideIcons.badgeCheck,
                title: l10n.englishForFilipino.albumCompletenessBadge,
                subtitle:
                    l10n.englishForFilipino.albumCompletenessBadgeDescription,
                value: appPreferences.albumCompletenessBadgeEnabled,
                onChanged: (value) {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setAlbumCompletenessBadgeEnabled(value);
                },
              ),
              const SettingsDivider(),
              ToggleSetting(
                icon: LucideIcons.flame,
                title: l10n.englishForFilipino.dayStreaks,
                subtitle: l10n.trackConsecutiveListeningDaysAndShow,
                value: appPreferences.streaksEnabled,
                onChanged: (value) {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setStreaksEnabled(value);
                },
              ),
              const SettingsDivider(),
              ActionButton(
                icon: LucideIcons.trash2,
                title: l10n.englishForFilipino.resetStreakData2,
                subtitle: l10n.clearTheCounterAndAnyUnlocked,
                onTap: () => _confirmResetStreak(context),
              ),
              const SettingsDivider(),
              NavigationSetting(
                icon: LucideIcons.navigation,
                title: l10n.englishForFilipino.bottomBar,
                subtitle: l10n.customizeWhichTabsAppearAndTheir,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const BottomBarSettingsScreen(),
                    ),
                  );
                },
              ),
              const SettingsDivider(),
              NavigationSetting(
                icon: LucideIcons.audioLines,
                title: l10n.englishForFilipino.visualizer,
                subtitle: l10n.animationStyleAndFrequencyFocus,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const VisualizerSettingsScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(l10n.englishForFilipino.refreshRate, sectionId: 'refreshRate'),
          SettingsCard(
            children: [
              SelectionSetting(
                icon: LucideIcons.smartphone,
                title: l10n.englishForFilipino.adaptive,
                subtitle: l10n.letTheSystemDecideBestBattery,
                selected: appPreferences.refreshRateMode == 'adaptive',
                onTap: () {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setRefreshRateMode('adaptive');
                },
              ),
              const SettingsDivider(),
              SelectionSetting(
                icon: LucideIcons.gauge,
                title: l10n.englishForFilipino.standard60hz,
                subtitle: l10n.capAt60hzBalancedSmoothnessAnd,
                selected: appPreferences.refreshRateMode == 'standard',
                onTap: () {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setRefreshRateMode('standard');
                },
              ),
              const SettingsDivider(),
              SelectionSetting(
                icon: LucideIcons.zap,
                title: l10n.englishForFilipino.high120hz,
                subtitle: l10n.maximumSmoothnessUsesMoreBattery,
                selected: appPreferences.refreshRateMode == 'high',
                onTap: () {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setRefreshRateMode('high');
                },
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(l10n.englishForFilipino.searchPlayback, sectionId: 'searchPlayback'),
          SettingsCard(
            children: [
              SelectionSetting(
                icon: LucideIcons.listMusic,
                title: l10n.englishForFilipino.searchResults,
                subtitle: l10n.continueThroughTheSearchResults,
                selected: appPreferences.searchPlaybackMode == 'results',
                onTap: () {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setSearchPlaybackMode('results');
                },
              ),
              const SettingsDivider(),
              SelectionSetting(
                icon: LucideIcons.library,
                title: l10n.englishForFilipino.fullLibrary,
                subtitle: l10n.continueThroughYourEntireLibrary,
                selected: appPreferences.searchPlaybackMode == 'library',
                onTap: () {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setSearchPlaybackMode('library');
                },
              ),
              const SettingsDivider(),
              SelectionSetting(
                icon: LucideIcons.listPlus,
                title: l10n.englishForFilipino.activeQueue,
                subtitle: l10n.insertIntoTheCurrentQueueFallBackToResults,
                selected: appPreferences.searchPlaybackMode == 'queue',
                onTap: () {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setSearchPlaybackMode('queue');
                },
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          SettingsSectionHeader(l10n.englishForFilipino.favoriteRemoval, sectionId: 'favoriteRemoval'),
          SettingsCard(
            children: [
              SelectionSetting(
                icon: LucideIcons.arrowLeftRight,
                title: l10n.englishForFilipino.swipe,
                subtitle: l10n.swipeLeftToUnfavoriteASong,
                selected: appPreferences.favoriteRemovalMode == 'swipe',
                onTap: () {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setFavoriteRemovalMode('swipe');
                },
              ),
              const SettingsDivider(),
              SelectionSetting(
                icon: LucideIcons.mousePointerClick,
                title: l10n.englishForFilipino.longPress,
                subtitle: l10n.holdASongToUnfavorite,
                selected: appPreferences.favoriteRemovalMode == 'longpress',
                onTap: () {
                  ref
                      .read(appPreferencesProvider.notifier)
                      .setFavoriteRemovalMode('longpress');
                },
              ),
            ],
          ),
          const SizedBox(height: AppConstants.spacingLg),
          const SizedBox(height: AppConstants.navBarHeight + 40),
        ],
      ),
    );
  }
}
