import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_update/in_app_update.dart';

import '../core/constants/app_constants.dart';
import '../models/update_channel.dart';
import '../services/build_info_service.dart';
import '../services/github_release_service.dart';
import 'connectivity_provider.dart';
import 'package:flick/l10n/l10n.dart';

class UpdateCheckState {
  const UpdateCheckState({
    this.isOnline = false,
    this.isChecking = false,
    this.hasChecked = false,
    this.updateAvailable = false,
    this.errorMessage,
    this.lastCheckedAt,
    this.isPlayStoreBuild = true,
    this.isCanaryBuild = false,
    this.stableRelease,
    this.betaRelease,
    this.canaryRelease,
  });

  final bool isOnline;
  final bool isChecking;
  final bool hasChecked;
  final bool updateAvailable;
  final String? errorMessage;
  final DateTime? lastCheckedAt;
  final bool isPlayStoreBuild;
  final bool isCanaryBuild;
  final AppRelease? stableRelease;
  final AppRelease? betaRelease;
  final AppRelease? canaryRelease;

  /// Whether the selected [channel] has an update to offer. Play Store builds
  /// keep their existing single-channel behavior; canary builds only follow
  /// the rolling canary release and ignore the channel selector.
  bool hasUpdateForChannel(UpdateChannel channel) {
    if (isCanaryBuild) return canaryRelease != null;
    if (isPlayStoreBuild) return updateAvailable;
    return switch (channel) {
      UpdateChannel.stable => stableRelease != null,
      UpdateChannel.beta => betaRelease != null,
      UpdateChannel.both => stableRelease != null || betaRelease != null,
    };
  }

  /// The newest release available on [channel], preferring the stable release
  /// when both channels point at the same version.
  AppRelease? releaseForChannel(UpdateChannel channel) {
    if (isCanaryBuild) return canaryRelease;
    return switch (channel) {
      UpdateChannel.stable => stableRelease,
      UpdateChannel.beta => betaRelease,
      UpdateChannel.both => _newestRelease(stableRelease, betaRelease),
    };
  }

  static AppRelease? _newestRelease(AppRelease? stable, AppRelease? beta) {
    if (stable == null) return beta;
    if (beta == null) return stable;
    final stableVersion = SemVer.tryParse(stable.version);
    final betaVersion = SemVer.tryParse(beta.version);
    if (stableVersion == null) return beta;
    if (betaVersion == null) return stable;
    return betaVersion.compareTo(stableVersion) > 0 ? beta : stable;
  }

  UpdateCheckState copyWith({
    bool? isOnline,
    bool? isChecking,
    bool? hasChecked,
    bool? updateAvailable,
    String? errorMessage,
    DateTime? lastCheckedAt,
    bool clearErrorMessage = false,
    bool? isPlayStoreBuild,
    bool? isCanaryBuild,
    AppRelease? stableRelease,
    AppRelease? betaRelease,
    AppRelease? canaryRelease,
    bool clearStableRelease = false,
    bool clearBetaRelease = false,
    bool clearCanaryRelease = false,
  }) {
    return UpdateCheckState(
      isOnline: isOnline ?? this.isOnline,
      isChecking: isChecking ?? this.isChecking,
      hasChecked: hasChecked ?? this.hasChecked,
      updateAvailable: updateAvailable ?? this.updateAvailable,
      errorMessage: clearErrorMessage
          ? null
          : errorMessage ?? this.errorMessage,
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
      isPlayStoreBuild: isPlayStoreBuild ?? this.isPlayStoreBuild,
      isCanaryBuild: isCanaryBuild ?? this.isCanaryBuild,
      stableRelease: clearStableRelease
          ? null
          : stableRelease ?? this.stableRelease,
      betaRelease: clearBetaRelease ? null : betaRelease ?? this.betaRelease,
      canaryRelease: clearCanaryRelease
          ? null
          : canaryRelease ?? this.canaryRelease,
    );
  }
}

typedef UpdateHttpGet =
    Future<http.Response> Function(Uri uri, {Map<String, String>? headers});

class UpdateCheckNotifier extends Notifier<UpdateCheckState> {
  UpdateCheckNotifier({
    BuildInfoService? buildInfoService,
    UpdateHttpGet? httpGet,
    Future<AppUpdateInfo> Function()? inAppUpdateCheck,
  }) : _buildInfoService = buildInfoService ?? BuildInfoService(),
       _httpGet = httpGet ?? _defaultHttpGet,
       _inAppUpdateCheck = inAppUpdateCheck ?? InAppUpdate.checkForUpdate;

  static Future<http.Response> _defaultHttpGet(
    Uri uri, {
    Map<String, String>? headers,
  }) => http.get(uri, headers: headers);

  final BuildInfoService _buildInfoService;
  final UpdateHttpGet _httpGet;
  final Future<AppUpdateInfo> Function() _inAppUpdateCheck;

  static const String flickPlayStoreUrl =
      'https://play.google.com/store/apps/details?id=com.mossapps.flick';
  static const String flickPlayStoreMarketUrl =
      'market://details?id=com.mossapps.flick';
  static const String flickWebsiteDownloadUrl =
      'https://www.flick-player.site/';
  static const Duration _automaticRefreshCooldown = Duration(minutes: 30);

  static const Map<String, String> _githubHeaders = {
    'Accept': 'application/vnd.github+json',
    'User-Agent': 'FlickPlayer',
    'X-GitHub-Api-Version': '2022-11-28',
  };

  static final Uri _githubReleasesApiUri = Uri.parse(
    GitHubReleaseService.releasesUri,
  );
  static final Uri _canaryReleaseApiUri = Uri.parse(
    GitHubReleaseService.canaryReleaseUri,
  );

  bool _initialized = false;

  @override
  UpdateCheckState build() {
    if (!_initialized) {
      _initialized = true;
      ref.listen<ConnectivityStatus>(connectivityProvider, (previous, next) {
        if (next == ConnectivityStatus.unknown) {
          return;
        }
        final isOnline = next == ConnectivityStatus.online;
        unawaited(
          _syncConnectivityAndMaybeCheck(
            isOnline,
            forceCheck: previous == ConnectivityStatus.offline && isOnline,
          ),
        );
      });

      // The shared provider may already be resolved when this notifier is
      // first read, in which case no transition will fire.
      final status = ref.read(connectivityProvider);
      if (status == ConnectivityStatus.online) {
        Future<void>.microtask(() => _syncConnectivityAndMaybeCheck(true));
      } else if (status == ConnectivityStatus.offline) {
        Future<void>.microtask(() => _syncConnectivityAndMaybeCheck(false));
      }
    }
    return const UpdateCheckState();
  }

  Future<void> refreshIfOnline({bool force = false}) async {
    final status = ref.read(connectivityProvider);
    final isOnline = switch (status) {
      ConnectivityStatus.online => true,
      ConnectivityStatus.offline => false,
      ConnectivityStatus.unknown =>
        await ref.read(connectivityProvider.notifier).refresh(),
    };
    await _syncConnectivityAndMaybeCheck(isOnline, forceCheck: force);
  }

  Future<void> _syncConnectivityAndMaybeCheck(
    bool isOnline, {
    bool forceCheck = false,
  }) async {
    final wasOnline = state.isOnline;

    state = state.copyWith(isOnline: isOnline, clearErrorMessage: isOnline);

    if (!isOnline) {
      return;
    }

    final shouldCheck = forceCheck || !state.hasChecked || !wasOnline;
    if (!shouldCheck) {
      return;
    }

    if (!forceCheck && _checkedRecently) {
      return;
    }

    await _checkForUpdate();
  }

  bool get _checkedRecently {
    final lastCheckedAt = state.lastCheckedAt;
    if (lastCheckedAt == null) {
      return false;
    }
    return DateTime.now().difference(lastCheckedAt) < _automaticRefreshCooldown;
  }

  Future<void> _checkForUpdate() async {
    if (state.isChecking) {
      return;
    }

    state = state.copyWith(isChecking: true, clearErrorMessage: true);

    final flavor = await _buildInfoService.getBuildFlavor();
    switch (flavor) {
      case 'full':
        await _checkGitHubForUpdate();
      case 'canary':
        await _checkCanaryForUpdate();
      default:
        // Play Store builds, and builds whose flavor cannot be read, must stay
        // on the Play update path. Never fall back to a GitHub APK download.
        await _checkPlayStoreForUpdate();
    }
  }

  Future<void> _checkPlayStoreForUpdate() async {
    state = state.copyWith(
      isPlayStoreBuild: true,
      isCanaryBuild: false,
      clearStableRelease: true,
      clearBetaRelease: true,
      clearCanaryRelease: true,
    );
    try {
      final info = await _inAppUpdateCheck();
      state = state.copyWith(
        isChecking: false,
        hasChecked: true,
        isPlayStoreBuild: true,
        isCanaryBuild: false,
        updateAvailable:
            info.updateAvailability == UpdateAvailability.updateAvailable,
        lastCheckedAt: DateTime.now(),
        clearErrorMessage: true,
        clearStableRelease: true,
        clearBetaRelease: true,
        clearCanaryRelease: true,
      );
    } catch (_) {
      state = state.copyWith(
        isChecking: false,
        hasChecked: true,
        isPlayStoreBuild: true,
        isCanaryBuild: false,
        updateAvailable: false,
        errorMessage: l10n.unableToCheckForUpdatesRight,
        lastCheckedAt: DateTime.now(),
        clearStableRelease: true,
        clearBetaRelease: true,
        clearCanaryRelease: true,
      );
    }
  }

  Future<void> _checkGitHubForUpdate() async {
    state = state.copyWith(
      isPlayStoreBuild: false,
      isCanaryBuild: false,
      clearCanaryRelease: true,
    );
    try {
      final response = await _httpGet(
        _githubReleasesApiUri,
        headers: _githubHeaders,
      );

      if (response.statusCode != 200) {
        throw Exception('GitHub API returned ${response.statusCode}');
      }

      final data = jsonDecode(response.body);
      if (data is! List) {
        throw const FormatException();
      }

      final supportedAbis = await _buildInfoService.getSupportedAbis();
      final updates = GitHubReleaseService.selectUpdates(
        data,
        kAppVersion,
        supportedAbis: supportedAbis,
      );

      state = state.copyWith(
        isChecking: false,
        hasChecked: true,
        isPlayStoreBuild: false,
        isCanaryBuild: false,
        updateAvailable: updates.hasUpdates,
        stableRelease: updates.stable,
        betaRelease: updates.beta,
        clearStableRelease: updates.stable == null,
        clearBetaRelease: updates.beta == null,
        clearCanaryRelease: true,
        lastCheckedAt: DateTime.now(),
        clearErrorMessage: true,
      );
    } catch (_) {
      state = state.copyWith(
        isChecking: false,
        hasChecked: true,
        isPlayStoreBuild: false,
        isCanaryBuild: false,
        updateAvailable: false,
        clearStableRelease: true,
        clearBetaRelease: true,
        clearCanaryRelease: true,
        errorMessage: l10n.unableToCheckForUpdatesRight,
        lastCheckedAt: DateTime.now(),
      );
    }
  }

  Future<void> _checkCanaryForUpdate() async {
    state = state.copyWith(
      isPlayStoreBuild: false,
      isCanaryBuild: true,
      clearStableRelease: true,
      clearBetaRelease: true,
    );
    try {
      final response = await _httpGet(
        _canaryReleaseApiUri,
        headers: _githubHeaders,
      );

      if (response.statusCode == 404) {
        state = state.copyWith(
          isChecking: false,
          hasChecked: true,
          isPlayStoreBuild: false,
          isCanaryBuild: true,
          updateAvailable: false,
          clearStableRelease: true,
          clearBetaRelease: true,
          clearCanaryRelease: true,
          lastCheckedAt: DateTime.now(),
          clearErrorMessage: true,
        );
        return;
      }
      if (response.statusCode != 200) {
        throw Exception('GitHub API returned ${response.statusCode}');
      }

      final data = jsonDecode(response.body);
      final currentVersion =
          await _buildInfoService.getVersionName() ?? kAppVersion;
      final supportedAbis = await _buildInfoService.getSupportedAbis();
      final release = GitHubReleaseService.selectCanaryUpdate(
        data,
        currentVersion,
        supportedAbis: supportedAbis,
      );

      state = state.copyWith(
        isChecking: false,
        hasChecked: true,
        isPlayStoreBuild: false,
        isCanaryBuild: true,
        updateAvailable: release != null,
        canaryRelease: release,
        clearCanaryRelease: release == null,
        clearStableRelease: true,
        clearBetaRelease: true,
        lastCheckedAt: DateTime.now(),
        clearErrorMessage: true,
      );
    } catch (_) {
      state = state.copyWith(
        isChecking: false,
        hasChecked: true,
        isPlayStoreBuild: false,
        isCanaryBuild: true,
        updateAvailable: false,
        clearStableRelease: true,
        clearBetaRelease: true,
        clearCanaryRelease: true,
        errorMessage: l10n.unableToCheckForUpdatesRight,
        lastCheckedAt: DateTime.now(),
      );
    }
  }
}

final updateCheckProvider =
    NotifierProvider<UpdateCheckNotifier, UpdateCheckState>(
      UpdateCheckNotifier.new,
    );
