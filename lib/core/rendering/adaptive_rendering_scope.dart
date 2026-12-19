import 'package:flutter/widgets.dart';

import 'package:flick/models/adaptive_rendering_policy.dart';

/// Exposes the current adaptive rendering policy to the whole widget tree.
///
/// Widgets read this through [of], which falls back to
/// [AdaptiveRenderingPolicy.normal] when no scope is mounted. That keeps
/// individual widgets usable in isolated tests and previews while the real app
/// wraps every route at the root.
class AdaptiveRenderingScope extends InheritedWidget {
  const AdaptiveRenderingScope({
    super.key,
    required this.policy,
    required super.child,
  });

  final AdaptiveRenderingPolicy policy;

  static AdaptiveRenderingPolicy of(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<AdaptiveRenderingScope>()
            ?.policy ??
        AdaptiveRenderingPolicy.normal;
  }

  @override
  bool updateShouldNotify(AdaptiveRenderingScope oldWidget) {
    return oldWidget.policy != policy;
  }
}
