import 'dart:math' as math;

import 'package:flick/core/theme/flick_outline.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// All geometry is applied at paint time. The cover keeps the same decode
/// constraints while it lifts, rounds off and lands on the spindle.
class CdPlayerTransition extends StatelessWidget {
  const CdPlayerTransition({
    super.key,
    required this.size,
    required this.showFrame,
    required this.load,
    required this.exchange,
    required this.artwork,
    this.cornerRadius,
  });

  final double size;
  final bool showFrame;
  final double load;
  final double exchange;
  final Widget artwork;

  /// Overrides the default square corner radius (e.g. the portrait gallery
  /// cover's tighter corners). When null the historical 28/34 radius is used.
  final double? cornerRadius;

  @override
  Widget build(BuildContext context) {
    const ease = Curves.easeInOutCubic;
    final lift = const Interval(0, .42, curve: ease).transform(load);
    final reveal = const Interval(.12, .45, curve: ease).transform(load);
    final shape = const Interval(.25, .59, curve: ease).transform(load);
    final land = const Interval(.45, .86, curve: ease).transform(load);
    final seat = const Interval(
      .82,
      1,
      curve: Curves.easeInCubic,
    ).transform(load);

    // Reuse one print surface: change albums while the well is exposed.
    final eject = const Interval(.12, .46, curve: ease).transform(exchange);
    final insert = const Interval(.5, .87, curve: ease).transform(exchange);
    final away = eject - insert;
    final visibility = 1 - const Interval(.2, 1).transform(away);
    final clamp =
        seat *
        (1 -
            const Interval(0, .15).transform(exchange) +
            const Interval(
              .84,
              1,
              curve: Curves.easeInCubic,
            ).transform(exchange));
    final small = size < 220;
    final frame = showFrame ? 1 - shape : 0.0;
    final padding = (small ? 5.0 : 7.0) * frame;
    final corner = cornerRadius ?? (small ? 28.0 : 34.0);
    final innerCorner = math.max(0.0, corner - padding);
    final scale = 1 - .44 * lift + (CdPlayerView.discRatio - .56) * land;
    final offset = Offset(
      .2 * (lift - land) + (exchange < .5 ? -.23 : .23) * away,
      -.21 * (lift - land) - .16 * away,
    );

    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        if (reveal > 0)
          Opacity(
            opacity: reveal,
            child: Transform.scale(
              scale: .87 + .13 * reveal,
              child: const RepaintBoundary(child: CdPlayerView()),
            ),
          ),
        Transform.translate(
          key: const ValueKey('cd-print'),
          offset: offset * size,
          child: Transform.scale(
            scale: scale * (1 - .32 * away),
            child: Opacity(
              opacity: visibility,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(
                    corner + (size / 2 - corner) * shape,
                  ),
                  gradient: frame > 0
                      ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withValues(alpha: .16 * frame),
                            Colors.white.withValues(alpha: .06 * frame),
                            Colors.white.withValues(alpha: .02 * frame),
                          ],
                          stops: const [0, .4, 1],
                        )
                      : null,
                  border: frame > 0
                      ? Border.all(
                          color: context.flickOutlineColor(
                            Colors.white.withValues(alpha: .12 * frame),
                          ),
                        )
                      : null,
                  boxShadow: [
                    if (frame > 0 || (lift > 0 && land < 1))
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .32 * (1 - land)),
                        blurRadius: small ? 28 : 36,
                        offset: Offset(0, small ? 14 : 20),
                      ),
                  ],
                ),
                child: Transform.scale(
                  scale: 1 - 2 * padding / size,
                  child: load == 0
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(innerCorner),
                          child: artwork,
                        )
                      : CompactDisc(
                          shape: shape,
                          cornerRadius: innerCorner,
                          clamp: clamp,
                          artwork: artwork,
                        ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Top view of the CD-01. Leave [disc] null to expose the optical pickup.
class CdPlayerView extends StatelessWidget {
  const CdPlayerView({super.key, this.disc});

  static const discRatio = .86;

  final Widget? disc;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        alignment: Alignment.center,
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/cd_player/chassis_silver.webp',
            excludeFromSemantics: true,
          ),
          if (disc != null)
            FractionallySizedBox(
              widthFactor: discRatio,
              heightFactor: discRatio,
              child: disc,
            ),
        ],
      ),
    );
  }
}

/// Printed CD with a clear hub. Only [artwork] should rotate; reflections
/// belong to the light source. A missing cover exposes the silver substrate.
class CompactDisc extends StatelessWidget {
  const CompactDisc({
    super.key,
    this.artwork,
    this.clamp = 0,
    this.shape = 1,
    this.cornerRadius = 0,
  });

  final Widget? artwork;
  final double clamp;
  final double shape;
  final double cornerRadius;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(
        foregroundPainter: _DiscFinish(shape, clamp),
        child: ClipPath(
          clipper: _PrintArea(shape, cornerRadius),
          child: artwork ?? const BlankDiscPrint(),
        ),
      ),
    );
  }
}

class BlankDiscPrint extends StatelessWidget {
  const BlankDiscPrint({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: _silver),
      child: Align(
        alignment: const Alignment(0, -0.62),
        child: FractionallySizedBox(
          heightFactor: 0.1,
          child: SvgPicture.asset(
            'assets/icons/flicklogo_svg.svg',
            colorFilter: const ColorFilter.mode(
              Color(0x60444A50),
              BlendMode.srcIn,
            ),
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}

const _silver = SweepGradient(
  colors: [
    Color(0xFFACB0B5),
    Color(0xFFFDFEFF),
    Color(0xFF92979F),
    Color(0xFFE7EAED),
    Color(0xFFA0A5AB),
    Color(0xFFF9F9FA),
    Color(0xFF9FA3A9),
    Color(0xFFD9DDE2),
    Color(0xFFACB0B5),
  ],
);

// The opening is real: the spindle stays visible until the clamp seats.
class _PrintArea extends CustomClipper<Path> {
  const _PrintArea(this.shape, this.cornerRadius);

  final double shape;
  final double cornerRadius;

  @override
  Path getClip(Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final finish = const Interval(.7, 1).transform(shape);
    final edge = (Offset.zero & size).deflate(radius * .034 * finish);
    final corner = cornerRadius + (radius - cornerRadius) * shape;
    final path = Path()..fillType = PathFillType.evenOdd;
    if (shape == 1) {
      path.addOval(edge);
    } else {
      path.addRRect(RRect.fromRectAndRadius(edge, Radius.circular(corner)));
    }
    if (finish > 0) {
      path.addOval(
        Rect.fromCircle(center: center, radius: radius * .213 * finish),
      );
    }
    return path;
  }

  @override
  bool shouldReclip(_PrintArea oldClipper) =>
      oldClipper.shape != shape || oldClipper.cornerRadius != cornerRadius;
}

class _DiscFinish extends CustomPainter {
  const _DiscFinish(this.shape, this.clamp);

  final double shape;
  final double clamp;

  // Narrow diffraction bands around two opposite highlights.
  static const _prism = SweepGradient(
    colors: [
      Color(0xFF9297A4),
      Color(0xFFF9FAFF),
      Color(0xFF90E4EF),
      Color(0xFFCAAAED),
      Color(0xFFFFC9AE),
      Color(0xFFFFF4C8),
      Color(0xFFBDCED6),
      Color(0xFFF5FAFF),
      Color(0xFF848590),
      Color(0xFF9297A4),
    ],
    stops: [0, .11, .15, .19, .22, .24, .35, .62, .89, 1],
    endAngle: math.pi,
    tileMode: TileMode.repeated,
    transform: GradientRotation(-1.1),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final finish = const Interval(.7, 1).transform(shape);
    if (finish == 0) return;
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final bounds = Offset.zero & size;
    final silver = _silver.createShader(bounds);
    final prism = _prism.createShader(bounds);
    final paint = Paint()..style = PaintingStyle.stroke;

    // Inner and outer radii in fractions of the disc radius.
    void band(double inner, double outer, Color color, [Shader? shader]) {
      paint
        ..strokeWidth = (outer - inner) * radius
        ..color = finish == 1
            ? color
            : color.withValues(alpha: color.a * finish)
        ..shader = shader;
      canvas.drawCircle(center, (inner + outer) * radius / 2, paint);
    }

    const sheen = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0x38FFFFFF),
        Color(0x08FFFFFF),
        Color(0x00FFFFFF),
        Color(0x12FFFFFF),
        Color(0x00FFFFFF),
        Color(0x22000000),
      ],
      stops: [0, .27, .44, .47, .64, 1],
    );
    band(.213, .966, Colors.white, sheen.createShader(bounds));
    band(.964, 1, Colors.white, silver);
    band(.968, .992, Colors.white, prism);
    band(.962, .968, const Color(0x65000000));
    band(.991, .995, const Color(0xAEFFFFFF));
    band(.997, 1, const Color(0x7E14171B));

    // Mirrored matrix ring, translucent polycarbonate and the 15 mm hole.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(finish);
    canvas.translate(-center.dx, -center.dy);
    band(.187, .216, Colors.white, prism);
    band(.208, .212, const Color(0x9A3D424A));
    band(.194, .198, const Color(0xADFFFFFF));
    band(.125, .188, const Color(0x4FFFFFFF), silver);
    band(.182, .189, const Color(0xB51C2026));
    band(.174, .18, const Color(0x99FFFFFF));
    band(.125, .136, Colors.white, silver);
    band(.124, .129, const Color(0x96070A10));
    canvas.restore();

    if (clamp == 0) return;
    // Contact shadow and the turned aluminum magnetic cap.
    canvas.save();
    canvas.translate(center.dx, center.dy - radius * .28 * (1 - clamp));
    canvas.scale(
      const Interval(0, .65, curve: Curves.easeOut).transform(clamp) *
          (1 + .38 * (1 - clamp)),
    );
    canvas.translate(-center.dx, -center.dy);
    canvas.drawCircle(
      center.translate(0, radius * .009),
      radius * .17,
      Paint()..color = const Color(0x99000000),
    );
    band(0, .167, const Color(0xFF13151A));
    band(0, .158, Colors.white, silver);
    band(.145, .15, const Color(0xFF4C5258));
    band(.138, .144, const Color(0xDEFFFFFF));
    for (var i = 1; i < 16; i++) {
      band(i * .008, i * .008 + .002, const Color(0x25313A42));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DiscFinish oldDelegate) =>
      oldDelegate.clamp != clamp || oldDelegate.shape != shape;
}
