import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flick/models/volume_safety_notice.dart';
import 'package:flick/providers/player_provider.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/widgets/uac2/hearing_safety_sheet.dart';

/// Zero-size host that turns [PlayerService.volumeSafetyNoticeNotifier] into
/// the one-time hearing-safety sheet. Mounted once in the app shell.
///
/// The notice can arrive while Flick is in the background (music keeps playing
/// when headphones are plugged in), so it waits for a resumed foreground and
/// for the shell route to be the current one before showing.
class VolumeSafetyNoticeHost extends ConsumerStatefulWidget {
  const VolumeSafetyNoticeHost({super.key});

  @override
  ConsumerState<VolumeSafetyNoticeHost> createState() =>
      _VolumeSafetyNoticeHostState();
}

class _VolumeSafetyNoticeHostState extends ConsumerState<VolumeSafetyNoticeHost>
    with WidgetsBindingObserver {
  static const _coalesceDelay = Duration(milliseconds: 1500);

  PlayerService? _player;
  Timer? _showTimer;
  Timer? _retryTimer;
  bool _showing = false;

  PlayerService get _service {
    final player = _player;
    if (player != null) return player;
    final resolved = ref.read(playerServiceProvider);
    _player = resolved;
    return resolved;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _service.volumeSafetyNoticeNotifier.addListener(_noticeChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _noticeChanged());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _service.volumeSafetyNoticeNotifier.removeListener(_noticeChanged);
    _showTimer?.cancel();
    _retryTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _noticeChanged();
  }

  /// Give a route handoff time to replace the notice with the final level
  /// instead of showing two sheets for one insertion.
  void _noticeChanged() {
    if (!mounted) return;
    if (_service.volumeSafetyNoticeNotifier.value == null) return;
    _showTimer?.cancel();
    _showTimer = Timer(_coalesceDelay, _maybeShow);
  }

  void _maybeShow() {
    _showTimer?.cancel();
    _showTimer = null;
    if (!mounted || _showing) return;
    final notice = _service.volumeSafetyNoticeNotifier.value;
    if (notice == null) return;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) {
      return;
    }
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) {
      // A settings or player page is on top: retry after the user comes back.
      _retryTimer ??= Timer(const Duration(milliseconds: 800), () {
        _retryTimer = null;
        _maybeShow();
      });
      return;
    }
    unawaited(_showNotice(notice));
  }

  Future<void> _showNotice(VolumeSafetyNotice notice) async {
    _showing = true;
    try {
      await HearingSafetySheet.show(context, notice);
    } finally {
      _showing = false;
      if (mounted) {
        if (identical(_service.volumeSafetyNoticeNotifier.value, notice)) {
          _service.volumeSafetyNoticeNotifier.value = null;
        }
        // A newer notice may have arrived while the sheet was open.
        _noticeChanged();
      }
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
