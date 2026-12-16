import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flick/core/utils/adaptive_layout.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// How the text-placement slider moves the metadata for the current window.
///
/// Moving text down cannot intrude on the quick actions, so positive offsets
/// use the gap above the action row and part of the stage's bottom inset.
/// Moving text up has free room above the metadata and shrinks the artwork
/// region only when the layout is height-constrained.
class PlayerTextPlacement {
  const PlayerTextPlacement({
    required this.up,
    required this.down,
    required this.actionGapReclaim,
  });

  static const none = PlayerTextPlacement(up: 0, down: 0, actionGapReclaim: 0);

  /// Requested upward travel in logical pixels.
  final double up;

  /// Actual downward travel in logical pixels, mapped across the available
  /// space so the whole slider half remains responsive.
  final double down;

  /// Portion of [down] made room for by shrinking the actions' top gap.
  final double actionGapReclaim;

  /// Portion of [down] taken from the stage's bottom inset.
  double get bottomInsetReduction => down - actionGapReclaim;
}

/// Recommended sizes in logical pixels for the measured player region. In
/// landscape [size] is the controls pane, not the entire window.
class PlayerLayoutMetrics extends InheritedWidget {
  PlayerLayoutMetrics({
    super.key,
    required this.size,
    this.sidePane = false,
    this.hasActionGap = false,
    required super.child,
  }) : density = math
           .sqrt(
             (size.width / (sidePane ? 360 : 390)) *
                 (size.height / (sidePane ? 480 : 800)),
           )
           .clamp(0.85, 1.15),
       room = ((size.height - (sidePane ? 270 : 480)) / (sidePane ? 210 : 320))
           .clamp(0.0, 1.0);

  final Size size;
  final bool sidePane;

  /// Whether this composition includes an action row whose top gap belongs to
  /// the flexible stage above it.
  final bool hasActionGap;
  final double density;

  /// More vertical breathing room as the window grows. This is independent
  /// of width so a wide, short window never inherits tablet-height gaps.
  final double room;

  static PlayerLayoutMetrics? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PlayerLayoutMetrics>();

  static PlayerLayoutMetrics of(BuildContext context) => maybeOf(context)!;

  static bool useSideLayout(Size window, EdgeInsets insets) =>
      AdaptiveLayout.usePlayerSideLayout(window) &&
      // Even with insets, leave room for the 248dp controls pane, its gap,
      // and a usable artwork pane.
      window.width - insets.horizontal >= 480;

  static bool compactChrome(Size size, TextScaler textScaler) =>
      size.width < 360 ||
      size.height < AdaptiveLayout.shortHeight ||
      textScaler.scale(14) > 19;

  static EdgeInsets chromePadding({required bool compact}) => compact
      ? EdgeInsets.zero
      : const EdgeInsets.symmetric(horizontal: 12, vertical: 6);

  double _sized(double base, double minimum, double maximum) =>
      (base * density).clamp(minimum, maximum);

  double _space(double compact, double roomy) =>
      lerpDouble(compact, roomy, room)!;

  double get playSize => _sized(72, 56, _space(62, 88));
  double get sideButtonSize => _sized(44, 36, _space(44, 52));
  double get actionSize => _sized(40, 32, _space(40, 48));
  // Keep enlarged buttons from pushing the transport below a short viewport.
  double get maxTransportExtent => _space(sidePane ? 60 : 58, 124);
  double get titleSize => _sized(24, 18, 30);
  double get artistSize => _sized(17, 14, 21);
  double get albumSize => _sized(14, 12, 18);
  double get timeSize => _sized(12, 11, 15);
  double get badgeSize => _sized(10, 9, 12);
  double get maxWaveformHeight => _space(40, 96);

  double get horizontalPadding => sidePane
      ? 0
      : math.min(
          _sized(24, 12, 40),
          // Leave room for five touch targets before adding decorative inset.
          math.max(0, (size.width - 264) / 2),
        );
  double get headerGap => _space(4, 10);
  double get artworkGap => _space(6, 18);
  double get metadataGap => _space(3, 7);
  double get actionsGap => _space(4, 12);
  double get progressGap => _space(sidePane ? 2 : 6, 12);
  double get timeGap => _space(2, 6);
  double get transportGap => _space(4, 10);
  // The side layout already has an outer bottom inset.
  double get bottomGap => sidePane ? 0 : _space(8, 24);

  double controlsGap(PlayerLayoutProfile profile) => math.max(
    0,
    _space(sidePane ? 6 : 8, 16) +
        profile.controlsSpacing -
        PlayerLayoutProfile.defaultControlsSpacing,
  );

  double actionGap(PlayerLayoutProfile profile) => math.max(
    0,
    _space(4, 6) +
        profile.actionSpacing -
        PlayerLayoutProfile.defaultActionSpacing,
  );

  PlayerTextPlacement textPlacement(PlayerLayoutProfile profile) {
    final value = profile.textVerticalOffset.clamp(-80.0, 80.0);
    final hasText =
        profile.showTitle || profile.showArtist || profile.showAlbum;
    if (value == 0 || !hasText) return PlayerTextPlacement.none;
    if (value < 0) {
      return PlayerTextPlacement(up: -value, down: 0, actionGapReclaim: 0);
    }
    final actionBudget = hasActionGap
        ? math.max(
            0.0,
            actionGap(profile) +
                profile.actionsTopSpacing * extraSpacingScale(profile),
          )
        : 0.0;
    final insetRoom = math.max(0.0, metadataGap - 2.0);
    final down = value / 80.0 * (actionBudget + insetRoom);
    return PlayerTextPlacement(
      up: 0,
      down: down,
      actionGapReclaim: math.min(down, actionBudget),
    );
  }

  /// Spend spare height on custom gaps without crowding the fixed controls.
  double extraSpacingScale(PlayerLayoutProfile profile) {
    final requested =
        profile.actionsTopSpacing +
        profile.progressTopSpacing +
        profile.timeTopSpacing +
        profile.controlsTopSpacing +
        profile.bottomSpacing;
    if (requested == 0) return 1;
    final spare = math.max(0, size.height - (sidePane ? 310 : 480));
    return math.min(1, spare / requested);
  }

  @override
  bool updateShouldNotify(PlayerLayoutMetrics oldWidget) =>
      oldWidget.size != size ||
      oldWidget.sidePane != sidePane ||
      oldWidget.hasActionGap != hasActionGap;
}

/// A stacked player with the chrome and playback measured before allocating
/// the stage. The same safe-area constraints are used by the live preview.
class AdaptiveStackedPlayer extends StatelessWidget {
  const AdaptiveStackedPlayer({
    super.key,
    required this.header,
    required this.stage,
    required this.playback,
    required this.minimumStageHeight,
    this.actions,
  });

  final Widget header;
  final Widget stage;
  final Widget? actions;
  final Widget playback;
  final double minimumStageHeight;

  static const maxWidth = 600.0;

  static double stageMinimum({required bool lyrics, required bool artwork}) =>
      lyrics ? 120.0 : (artwork ? 84.0 : 64.0);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return PlayerLayoutMetrics(
              size: constraints.biggest,
              hasActionGap: actions != null,
              child: Builder(
                builder: (context) => PlayerLayoutBands(
                  header: Padding(
                    padding: EdgeInsets.only(
                      bottom: PlayerLayoutMetrics.of(context).headerGap,
                    ),
                    child: header,
                  ),
                  body: actions == null
                      ? stage
                      : PlayerLayoutBands(
                          body: stage,
                          footer: actions!,
                          minimumBodyHeight: minimumStageHeight,
                          keepFooterVisible: true,
                        ),
                  footer: playback,
                  minimumBodyHeight: actions == null ? minimumStageHeight : 48,
                  keepFooterVisible: true,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Shared seek, time, and transport spacing for both player compositions.
class AdaptivePlayerPlayback extends StatelessWidget {
  const AdaptivePlayerPlayback({
    super.key,
    required this.profile,
    this.waveform,
    required this.timeLabels,
    required this.transport,
  });

  final PlayerLayoutProfile profile;
  final Widget? waveform;
  final Widget timeLabels;
  final Widget transport;

  @override
  Widget build(BuildContext context) {
    final metrics = PlayerLayoutMetrics.of(context);
    final extra = metrics.extraSpacingScale(profile);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: metrics.horizontalPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (waveform != null) ...[
            SizedBox(
              height: metrics.progressGap + profile.progressTopSpacing * extra,
            ),
            waveform!,
          ],
          SizedBox(height: metrics.timeGap + profile.timeTopSpacing * extra),
          timeLabels,
          SizedBox(
            height: metrics.transportGap + profile.controlsTopSpacing * extra,
          ),
          transport,
          SizedBox(height: metrics.bottomGap + profile.bottomSpacing * extra),
        ],
      ),
    );
  }
}

class AdaptivePlayerActions extends StatelessWidget {
  const AdaptivePlayerActions({
    super.key,
    required this.profile,
    required this.child,
  });

  final PlayerLayoutProfile profile;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final metrics = PlayerLayoutMetrics.of(context);
    final inset = metrics.horizontalPadding;
    final topGap =
        metrics.actionsGap +
        profile.actionsTopSpacing * metrics.extraSpacingScale(profile);
    final reclaim = metrics.textPlacement(profile).actionGapReclaim;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        inset,
        math.max(0.0, topGap - reclaim),
        inset,
        0,
      ),
      child: child,
    );
  }
}

/// Measures the fixed bands at natural height, then gives the flexible body
/// the exact remaining space. Scrolls only if even the minimum body cannot fit.
class PlayerLayoutBands extends StatelessWidget {
  const PlayerLayoutBands({
    super.key,
    this.header = const SizedBox.shrink(),
    required this.body,
    this.footer = const SizedBox.shrink(),
    required this.minimumBodyHeight,
    this.keepFooterVisible = false,
  });

  final Widget header;
  final Widget body;
  final Widget footer;
  final double minimumBodyHeight;
  final bool keepFooterVisible;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        primary: false,
        reverse: keepFooterVisible,
        child: _MeasuredBands(
          viewportHeight: constraints.maxHeight,
          minimumBodyHeight: minimumBodyHeight,
          children: [header, body, footer],
        ),
      ),
    );
  }
}

class _MeasuredBands extends MultiChildRenderObjectWidget {
  const _MeasuredBands({
    required this.viewportHeight,
    required this.minimumBodyHeight,
    required super.children,
  });

  final double viewportHeight;
  final double minimumBodyHeight;

  @override
  _RenderMeasuredBands createRenderObject(BuildContext context) =>
      _RenderMeasuredBands(viewportHeight, minimumBodyHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMeasuredBands renderObject,
  ) {
    renderObject.update(viewportHeight, minimumBodyHeight);
  }
}

class _MeasuredBandParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderMeasuredBands extends RenderBox
    with
        ContainerRenderObjectMixin<
          RenderBox,
          ContainerBoxParentData<RenderBox>
        >,
        RenderBoxContainerDefaultsMixin<
          RenderBox,
          ContainerBoxParentData<RenderBox>
        > {
  _RenderMeasuredBands(this._viewportHeight, this._minimumBodyHeight);

  double _viewportHeight;
  double _minimumBodyHeight;

  void update(double viewportHeight, double minimumBodyHeight) {
    if (_viewportHeight == viewportHeight &&
        _minimumBodyHeight == minimumBodyHeight) {
      return;
    }
    _viewportHeight = viewportHeight;
    _minimumBodyHeight = minimumBodyHeight;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    child.parentData = _MeasuredBandParentData();
  }

  @override
  void performLayout() {
    final header = firstChild!;
    final body = childAfter(header)!;
    final footer = lastChild!;
    final bandConstraints = BoxConstraints.tightFor(
      width: constraints.maxWidth,
    );
    header.layout(bandConstraints, parentUsesSize: true);
    footer.layout(bandConstraints, parentUsesSize: true);
    final bodyHeight = math.max(
      _minimumBodyHeight,
      _viewportHeight - header.size.height - footer.size.height,
    );
    body.layout(
      bandConstraints.tighten(height: bodyHeight),
      parentUsesSize: true,
    );
    (body.parentData! as ContainerBoxParentData<RenderBox>).offset = Offset(
      0,
      header.size.height,
    );
    (footer.parentData! as ContainerBoxParentData<RenderBox>).offset = Offset(
      0,
      header.size.height + body.size.height,
    );
    size = Size(
      constraints.maxWidth,
      header.size.height + body.size.height + footer.size.height,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
