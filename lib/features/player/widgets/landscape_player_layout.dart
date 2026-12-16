import 'dart:math' as math;

import 'package:flick/features/player/widgets/adaptive_player_layout.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show
        BoxHitTestResult,
        BoxParentData,
        PaintingContext,
        RenderBox,
        RenderProxyBox,
        RenderShiftedBox;

/// Vertical room available to the player details beside the stage.
///
/// The identity pane uses this to tighten its own typography and spacing
/// before scaling the details to fit.
enum LandscapeDetailsDensity { roomy, compact, tight }

/// Shares the landscape pane's space decision with the widgets built for it.
class LandscapeDetailsScope extends InheritedWidget {
  final LandscapeDetailsDensity density;
  final bool tightImmersive;

  const LandscapeDetailsScope({
    super.key,
    required this.density,
    this.tightImmersive = false,
    required super.child,
  });

  static LandscapeDetailsDensity of(BuildContext context) {
    return maybeOf(context) ?? LandscapeDetailsDensity.roomy;
  }

  static LandscapeDetailsDensity? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<LandscapeDetailsScope>()
        ?.density;
  }

  static bool isTightImmersive(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<LandscapeDetailsScope>()
          ?.tightImmersive ??
      false;

  @override
  bool updateShouldNotify(LandscapeDetailsScope oldWidget) =>
      oldWidget.density != density ||
      oldWidget.tightImmersive != tightImmersive;
}

/// A bounded listening composition, not two columns stretched to the window.
/// The pane opposite the artwork or lyrics owns the identity and playback.
///
/// Adaptive profiles measure the playback region and keep its touch targets
/// intact. Saved legacy profiles retain their original fitting rules.
class LandscapePlayerLayout extends StatelessWidget {
  static const contentPadding = EdgeInsets.fromLTRB(24, 0, 24, 8);
  static const _headerHeight = 48.0;
  static const _headerGap = 4.0;

  final Widget stage;
  final Widget identity;
  final Widget? actions;
  final Widget playback;

  /// Bounded lyrics that replace the identity and badges inside the controls
  /// pane while the stage keeps showing the artwork.
  final Widget? paneLyrics;

  /// In short landscape windows the controls pane also owns the header.
  final Widget? compactHeader;
  final bool artworkCard;
  final bool lyricsMode;
  final bool adaptive;
  final PlayerPaneSide stageSide;

  /// Content-placement offset in logical pixels. Positive moves the identity
  /// down within its measured region in a short-window artwork-card pane.
  final double contentOffset;
  final double actionsTopSpacing;
  final double playbackTopSpacing;
  final double bottomSpacing;

  const LandscapePlayerLayout({
    super.key,
    required this.stage,
    required this.identity,
    required this.playback,
    this.actions,
    this.paneLyrics,
    this.compactHeader,
    this.artworkCard = false,
    this.lyricsMode = false,
    this.adaptive = false,
    this.stageSide = PlayerPaneSide.left,
    this.contentOffset = 0.0,
    this.actionsTopSpacing = 0.0,
    this.playbackTopSpacing = 0.0,
    this.bottomSpacing = 0.0,
  });

  static ({double width, double stage, double gap, double controls})
  _paneWidths(double availableWidth, {required bool lyricsMode}) {
    final width = math.min(1080.0, availableWidth);
    final gap = width >= 800 ? 40.0 : 20.0;
    final controls = math.min(
      500.0,
      math.max(248.0, width * (lyricsMode ? 0.48 : 0.52)),
    );
    return (
      width: width,
      stage: math.max(0.0, width - controls - gap),
      gap: gap,
      controls: controls,
    );
  }

  /// Distance from the artwork or lyrics edge of the full window to the
  /// controls pane, including the system insets and the gap between panes.
  static double controlsStartFromStageEdge(
    double windowWidth, {
    required EdgeInsets padding,
    required PlayerPaneSide stageSide,
    required bool lyricsMode,
  }) {
    final available = math.max(0.0, windowWidth - padding.horizontal);
    final panes = _paneWidths(available, lyricsMode: lyricsMode);
    final inset = stageSide == PlayerPaneSide.left
        ? padding.left
        : padding.right;
    return (inset + (available - panes.width) / 2 + panes.stage + panes.gap)
        .clamp(0.0, windowWidth);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final (:width, stage: stageWidth, :gap, controls: controlsWidth) =
            _paneWidths(constraints.maxWidth, lyricsMode: lyricsMode);
        final height = constraints.maxHeight;
        final artExtent = math.min(400.0, stageWidth);
        final composition = Center(
          child: SizedBox(
            width: width,
            child: Row(
              // Reorder the physical panes without changing text direction or
              // the order of the buttons within each pane.
              textDirection: stageSide == PlayerPaneSide.left
                  ? TextDirection.ltr
                  : TextDirection.rtl,
              children: [
                SizedBox(
                  width: stageWidth,
                  child: Center(
                    child: artworkCard && !lyricsMode
                        ? SizedBox(
                            width: artExtent,
                            height: math.min(artExtent, height),
                            child: stage,
                          )
                        : stage,
                  ),
                ),
                SizedBox(width: gap),
                SizedBox(
                  width: controlsWidth,
                  child: adaptive
                      ? _buildAdaptivePane()
                      : _buildLegacyPane(context, controlsWidth, height),
                ),
              ],
            ),
          ),
        );
        return adaptive
            ? PlayerLayoutMetrics(
                size: Size(controlsWidth, height),
                sidePane: true,
                child: composition,
              )
            : composition;
      },
    );
  }

  Widget _buildAdaptivePane() {
    final details =
        paneLyrics ??
        LayoutBuilder(
          builder: (context, constraints) {
            final limit = constraints.maxHeight * 0.2;
            final offset = contentOffset.clamp(-limit, limit);
            return SingleChildScrollView(
              key: compactHeader == null
                  ? const ValueKey('landscape-player-details')
                  : null,
              primary: false,
              child: _PositionIdentity(
                viewportHeight: constraints.maxHeight,
                offset: offset,
                child: identity,
              ),
            );
          },
        );
    return PlayerLayoutBands(
      header: compactHeader == null
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(bottom: _headerGap),
              child: compactHeader,
            ),
      body: actions == null
          ? details
          : PlayerLayoutBands(
              body: details,
              footer: actions!,
              minimumBodyHeight: 40,
              keepFooterVisible: true,
            ),
      footer: playback,
      minimumBodyHeight: paneLyrics == null ? 32 : 84,
      keepFooterVisible: true,
    );
  }

  Widget _buildLegacyPane(
    BuildContext context,
    double controlsWidth,
    double height,
  ) {
    final header = compactHeader;
    final compact = header != null;
    // Large accessibility text makes the pinned action row taller than the
    // leftover pane on very short windows. Fall back to scaling the whole
    // details group instead of overflowing.
    final splitCompact =
        compact && MediaQuery.textScalerOf(context).scale(1.0) <= 1.3;
    final detailsPaneHeight =
        height - (compact ? _headerHeight + _headerGap : 0.0);

    // Short side panes are a single, non-scrolling composition. Pick the
    // densest arrangement that still has room to breathe.
    final fitDetails = artworkCard || compact;
    final density = !fitDetails
        ? LandscapeDetailsDensity.roomy
        : detailsPaneHeight >= 440
        ? LandscapeDetailsDensity.roomy
        : detailsPaneHeight >= 320
        ? LandscapeDetailsDensity.compact
        : LandscapeDetailsDensity.tight;
    // The artwork card's file row sits directly below the identity block;
    // give that pairing more air than the immersive header needs.
    final identityToActionsGap =
        (artworkCard
            ? switch (density) {
                LandscapeDetailsDensity.roomy => 24.0,
                LandscapeDetailsDensity.compact => 12.0,
                LandscapeDetailsDensity.tight => 8.0,
              }
            : switch (density) {
                LandscapeDetailsDensity.roomy => 12.0,
                LandscapeDetailsDensity.compact => 10.0,
                LandscapeDetailsDensity.tight => 8.0,
              }) +
        actionsTopSpacing;
    final detailsToPlaybackGap =
        (density == LandscapeDetailsDensity.tight
            ? 6.0
            : density == LandscapeDetailsDensity.compact
            ? 10.0
            : 12.0) +
        playbackTopSpacing;

    final details = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        identity,
        if (actions != null) ...[
          SizedBox(height: identityToActionsGap),
          actions!,
        ],
      ],
    );

    // Compact panes compose the identity and actions separately so the
    // quick-action row can rest just above playback while the identity
    // stays in the upper pane. Large text uses the scalable group; taller
    // panes keep the centered group.
    final Widget? detailsRegion;
    if (splitCompact) {
      detailsRegion = null;
    } else if (compact) {
      detailsRegion = Flexible(
        fit: FlexFit.tight,
        child: _OffsetFitDetails(
          offset: contentOffset,
          child: SizedBox(width: controlsWidth, child: details),
        ),
      );
    } else if (fitDetails) {
      detailsRegion = Flexible(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: SizedBox(width: controlsWidth, child: details),
        ),
      );
    } else {
      detailsRegion = Flexible(
        child: SingleChildScrollView(
          key: const ValueKey('landscape-player-details'),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: details,
        ),
      );
    }

    return LandscapeDetailsScope(
      density: density,
      tightImmersive: !artworkCard && density == LandscapeDetailsDensity.tight,
      child: Column(
        mainAxisAlignment: paneLyrics != null
            ? MainAxisAlignment.start
            : MainAxisAlignment.center,
        children: [
          if (paneLyrics != null) ...[
            if (compact) ...[
              SizedBox(height: _headerHeight, child: header),
              const SizedBox(height: _headerGap),
            ],
            Expanded(child: paneLyrics!),
            if (actions != null) ...[
              SizedBox(height: identityToActionsGap),
              actions!,
            ],
            SizedBox(height: detailsToPlaybackGap),
            playback,
          ] else if (splitCompact) ...[
            SizedBox(height: _headerHeight, child: header),
            const SizedBox(height: _headerGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _OffsetFitDetails(
                      offset: contentOffset,
                      child: SizedBox(width: controlsWidth, child: identity),
                    ),
                  ),
                  if (actions != null) ...[
                    if (actionsTopSpacing > 0)
                      SizedBox(height: actionsTopSpacing),
                    SizedBox(width: controlsWidth, child: actions!),
                  ],
                ],
              ),
            ),
            SizedBox(height: detailsToPlaybackGap),
            playback,
          ] else if (compact) ...[
            SizedBox(height: _headerHeight, child: header),
            const SizedBox(height: _headerGap),
            detailsRegion!,
            SizedBox(height: detailsToPlaybackGap),
            playback,
          ] else ...[
            detailsRegion!,
            SizedBox(height: detailsToPlaybackGap),
            playback,
          ],
          if (bottomSpacing > 0) SizedBox(height: bottomSpacing),
        ],
      ),
    );
  }
}

/// Centers natural-height metadata before applying a logical-pixel offset.
/// Large text and positive offsets can extend the scrollable identity region.
class _PositionIdentity extends SingleChildRenderObjectWidget {
  const _PositionIdentity({
    required this.viewportHeight,
    required this.offset,
    required super.child,
  });

  final double viewportHeight;
  final double offset;

  @override
  _RenderPositionIdentity createRenderObject(BuildContext context) =>
      _RenderPositionIdentity(viewportHeight, offset);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPositionIdentity renderObject,
  ) => renderObject.update(viewportHeight, offset);
}

class _RenderPositionIdentity extends RenderShiftedBox {
  _RenderPositionIdentity(this._viewportHeight, this._offset) : super(null);

  double _viewportHeight;
  double _offset;

  void update(double viewportHeight, double offset) {
    if (_viewportHeight == viewportHeight && _offset == offset) return;
    _viewportHeight = viewportHeight;
    _offset = offset;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final identity = child!;
    identity.layout(
      BoxConstraints.tightFor(width: constraints.maxWidth),
      parentUsesSize: true,
    );
    final centeredTop = math.max(
      0.0,
      (_viewportHeight - identity.size.height) / 2,
    );
    final top = math.max(0.0, centeredTop + _offset);
    (identity.parentData! as BoxParentData).offset = Offset(0, top);
    size = constraints.constrain(
      Size(
        identity.size.width,
        math.max(_viewportHeight, top + identity.size.height),
      ),
    );
  }
}

/// Fits a non-scrolling identity block into the measured pane and lets the
/// content-placement preference move it inside the leftover room.
///
/// Layout keeps the natural width while scaling down only when the block is
/// taller than the region. The block is centered in the space above the pinned
/// quick-action row; the offset is clamped so it cannot collide with the
/// header or the action row.
class _OffsetFitDetails extends SingleChildRenderObjectWidget {
  const _OffsetFitDetails({required this.offset, required super.child});

  final double offset;

  @override
  _RenderOffsetFitDetails createRenderObject(BuildContext context) {
    return _RenderOffsetFitDetails(offset: offset);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderOffsetFitDetails renderObject,
  ) {
    renderObject.offset = offset;
  }
}

class _RenderOffsetFitDetails extends RenderProxyBox {
  _RenderOffsetFitDetails({required double offset}) : _offset = offset;

  double _offset;
  double _scale = 1.0;

  double get _scaledWidth => (child?.size.width ?? 0.0) * _scale;
  double get _scaledHeight => (child?.size.height ?? 0.0) * _scale;

  double get _dx => (size.width - _scaledWidth) / 2.0;
  double get _slack => math.max(0.0, size.height - _scaledHeight);
  double get _dy => (_slack / 2.0 + _offset).clamp(0.0, _slack).toDouble();

  set offset(double value) {
    if (_offset == value) return;
    _offset = value;
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  void _applyTransform(Matrix4 transform) {
    transform
      ..translateByDouble(_dx, _dy, 0.0, 1.0)
      ..scaleByDouble(_scale, _scale, 1.0, 1.0);
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }

    final width = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : child.getMaxIntrinsicWidth(double.infinity);
    child.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);

    final childHeight = child.size.height;
    final height = constraints.hasBoundedHeight
        ? constraints.maxHeight
        : childHeight;
    size = constraints.constrain(Size(width, height));
    _scale = childHeight > size.height && childHeight > 0.0
        ? size.height / childHeight
        : 1.0;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null || size.isEmpty) return;

    final transform = Matrix4.identity();
    _applyTransform(transform);
    context.pushTransform(
      needsCompositing,
      offset,
      transform,
      (context, offset) => child.paint(context, offset),
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;

    final transform = Matrix4.identity();
    _applyTransform(transform);
    return result.addWithPaintTransform(
      transform: transform,
      position: position,
      hitTest: (result, position) => child.hitTest(result, position: position),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    _applyTransform(transform);
  }
}
