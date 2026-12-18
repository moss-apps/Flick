import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/providers/providers.dart';
import 'package:flick/l10n/l10n.dart';

class Uac2HotplugMonitor extends ConsumerStatefulWidget {
  const Uac2HotplugMonitor({super.key});

  @override
  ConsumerState<Uac2HotplugMonitor> createState() =>
      _Uac2HotplugMonitorState();
}

class _Uac2HotplugMonitorState extends ConsumerState<Uac2HotplugMonitor> {
  StreamSubscription<void>? _attachSubscription;
  StreamSubscription<String?>? _detachSubscription;
  Timer? _hideTimer;
  bool _lastEventConnected = false;
  String? _lastEventMessage;
  DateTime? _lastEventTime;

  @override
  void initState() {
    super.initState();
    final service = ref.read(uac2ServiceProvider);
    _attachSubscription = service.deviceAttachedEvents.listen((_) {
      _showEvent(connected: true);
    });
    _detachSubscription = service.deviceDetachedEvents.listen((_) {
      _showEvent(connected: false);
    });
  }

  @override
  void dispose() {
    _attachSubscription?.cancel();
    _detachSubscription?.cancel();
    _hideTimer?.cancel();
    super.dispose();
  }

  void _showEvent({required bool connected}) {
    if (!mounted) return;
    _hideTimer?.cancel();
    setState(() {
      _lastEventConnected = connected;
      _lastEventMessage = connected
          ? l10n.deviceConnected
          : l10n.deviceDisconnected;
      _lastEventTime = DateTime.now();
    });
    _hideTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      setState(() {
        _lastEventMessage = null;
        _lastEventTime = null;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_lastEventMessage == null || _lastEventTime == null) {
      return const SizedBox.shrink();
    }

    final timeSinceEvent = DateTime.now().difference(_lastEventTime!);
    if (timeSinceEvent.inSeconds > 5) {
      return const SizedBox.shrink();
    }

    final isConnected = _lastEventConnected;

    return Container(
      margin: const EdgeInsets.only(bottom: AppConstants.spacingMd),
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      decoration: BoxDecoration(
        color: (isConnected ? Colors.green : Colors.orange)
            .withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(
          color: isConnected ? Colors.green : Colors.orange,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isConnected ? LucideIcons.plugZap : LucideIcons.unplug,
            color: isConnected ? Colors.green : Colors.orange,
            size: 20,
          ),
          const SizedBox(width: AppConstants.spacingMd),
          Expanded(
            child: Text(
              _lastEventMessage!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.adaptiveTextPrimary,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
          Text(
            l10n.sAgo(timeSinceEvent.inSeconds),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.adaptiveTextTertiary,
                ),
          ),
        ],
      ),
    );
  }
}
