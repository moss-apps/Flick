import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show BoxHitTestResult, PaintingContext, RenderBox, RenderProxyBox;

/// Vertical room available to the artwork-card details beside the stage.
///
/// The identity pane uses this to tighten its own typography and spacing
/// before scaling the details to fit.
enum LandscapeDetailsDensity { roomy, compact, tight }

/// Shares the landscape pane's space decision with the widgets built for it.
class LandscapeDetailsScope extends InheritedWidget {
  final LandscapeDetailsDensity density;

  const LandscapeDetailsScope({
    super.key,
    required this.density,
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

  @override
  bool updateShouldNotify(LandscapeDetailsScope oldWidget) =>
      oldWidget.density != density;
}

/// A bounded listening composition, not two columns stretched to the window.
/// The identity and playback stay together.
///
/// Short side panes never scroll: they tighten their own spacing and
/// typography to fit the measured height, and only scale the details as a
/// last resort. Taller immersive panes keep their scroll fallback because
/// their identity can legitimately be taller than a short window.
class LandscapePlayerLayout extends StatelessWidget {
  static const _headerHeight = 48.0;
  static const _headerGap = 4.0;

  final Widget stage;
  final Widget identity;
  final Widget? actions;
  final Widget playback;

  /// In short landscape windows, the right pane owns the header and footer.
  final Widget? compactHeader;
  final bool artworkCard;
  final bool lyricsMode;

  /// Content-placement offset in logical pixels. Positive moves the details
  /// down. Only the short-window artwork-card pane has a measured details
  /// region to move the non-scrolling group within.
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
    this.compactHeader,
    this.artworkCard = false,
    this.lyricsMode = false,
    this.contentOffset = 0.0,
    this.actionsTopSpacing = 0.0,
    this.playbackTopSpacing = 0.0,
    this.bottomSpacing = 0.0,
  });

  /// The shared horizontal geometry for the panes and the immersive scrim.
  static ({double width, double stage, double gap, double controls}) paneWidths(
    double availableWidth, {
    required bool lyricsMode,
  }) {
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

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final (:width, stage: stageWidth, :gap, controls: controlsWidth) =
            paneWidths(constraints.maxWidth, lyricsMode: lyricsMode);
        final height = constraints.maxHeight;
        final artExtent = math.min(400.0, stageWidth);
        final header = compactHeader;
        final detailsPaneHeight =
            height - (header == null ? 0 : _headerHeight + _headerGap);

        // Short side panes are a single, non-scrolling composition. Pick the
        // densest arrangement that still has room to breathe.
        final fitDetails = artworkCard || header != null;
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

        final detailsRegion = fitDetails
            ? Flexible(
                fit: header != null ? FlexFit.tight : FlexFit.loose,
                child: header != null
                    ? _OffsetFitDetails(
                        offset: contentOffset,
                        child: SizedBox(width: controlsWidth, child: details),
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.center,
                        child: SizedBox(width: controlsWidth, child: details),
                      ),
              )
            : Flexible(
                child: SingleChildScrollView(
                  key: const ValueKey('landscape-player-details'),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: details,
                ),
              );

        return Center(
          child: SizedBox(
            width: width,
            child: Row(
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
                  child: LandscapeDetailsScope(
                    density: density,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (header != null) ...[
                          SizedBox(height: _headerHeight, child: header),
                          const SizedBox(height: _headerGap),
                        ],
                        detailsRegion,
                        SizedBox(height: detailsToPlaybackGap),
                        playback,
                        if (bottomSpacing > 0) SizedBox(height: bottomSpacing),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Fits a details group that must not scroll into the measured pane and lets
/// the content-placement preference move it inside the leftover room.
///
/// Layout keeps the natural width while scaling down only when the group is
/// taller than the pane. The group is then centred and offset within the
/// remaining slack, clamped so it can never collide with the header or the
/// pinned playback controls.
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
