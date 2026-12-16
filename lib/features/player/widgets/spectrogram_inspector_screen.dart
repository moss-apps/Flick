import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flick/core/utils/duration_format.dart';
import 'package:flick/l10n/english_l10n.dart';
import 'package:flick/models/song.dart';
import 'package:flick/src/rust/api/audio_analysis.dart';
import 'package:flick/features/player/widgets/spectrogram_image.dart';
import 'package:flutter/material.dart';

class SpectrogramInspectorScreen extends StatefulWidget {
  const SpectrogramInspectorScreen({
    super.key,
    required this.song,
    required this.data,
    required this.durationSeconds,
    this.initialView = SpectrogramChannelView.all,
  });

  final Song song;
  final AudioSourceSpectrogram data;
  final double? durationSeconds;
  final SpectrogramChannelView initialView;

  @override
  State<SpectrogramInspectorScreen> createState() =>
      _SpectrogramInspectorScreenState();
}

class _SpectrogramInspectorScreenState
    extends State<SpectrogramInspectorScreen> {
  static const double _plotHeight = 260;
  static const double _yAxisWidth = 38;

  late SpectrogramChannelView _view;
  final Map<SpectrogramChannelView, ui.Image> _images = {};
  final Set<SpectrogramChannelView> _building = {};
  final Set<SpectrogramChannelView> _failed = {};
  Offset? _cursor;

  AudioSourceSpectrogram get _data => widget.data;
  bool get _hasStereo => _data.rightDb.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _view = _hasStereo ? widget.initialView : SpectrogramChannelView.all;
  }

  @override
  void dispose() {
    for (final image in _images.values) {
      image.dispose();
    }
    super.dispose();
  }

  Future<void> _ensureImage(SpectrogramChannelView view) async {
    if (_images.containsKey(view) ||
        _building.contains(view) ||
        _failed.contains(view)) {
      return;
    }
    _building.add(view);
    try {
      final image = await renderSpectrogramImage(_data, view);
      if (!mounted) {
        image.dispose();
        return;
      }
      setState(() {
        _building.remove(view);
        _images[view] = image;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _building.remove(view);
        _failed.add(view);
      });
    }
  }

  void _selectView(SpectrogramChannelView view) {
    if (_view == view) return;
    setState(() => _view = view);
  }

  void _updateCursor(Offset localPosition, Size plotSize) {
    if (plotSize.width <= 0 || plotSize.height <= 0) return;
    setState(() {
      _cursor = Offset(
        (localPosition.dx / plotSize.width).clamp(0.0, 1.0),
        (localPosition.dy / plotSize.height).clamp(0.0, 1.0),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final textPrimary = context.adaptiveTextPrimary;
    final textSecondary = context.adaptiveTextSecondary;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.spectrogramInspectorTitle,
                          style: TextStyle(
                            fontFamily: 'GoogleSansFlex',
                            fontSize: 21,
                            fontWeight: FontWeight.w600,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.song.title} · ${widget.song.artist}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'GoogleSansFlex',
                            fontSize: 12,
                            color: textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: context.flickOutlineColor(
                            AppColors.glassBorder,
                          ),
                        ),
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.spectrogramInspectorSubtitle,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 12,
                        color: textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _ChannelChip(
                          label: l10n.all,
                          selected: _view == SpectrogramChannelView.all,
                          onTap: () => _selectView(SpectrogramChannelView.all),
                        ),
                        if (_hasStereo) ...[
                          _ChannelChip(
                            label: l10n.left,
                            selected: _view == SpectrogramChannelView.left,
                            onTap: () =>
                                _selectView(SpectrogramChannelView.left),
                          ),
                          _ChannelChip(
                            label: l10n.right,
                            selected: _view == SpectrogramChannelView.right,
                            onTap: () =>
                                _selectView(SpectrogramChannelView.right),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 14),
                    _buildGraph(context),
                    const SizedBox(height: 14),
                    _buildReadout(context),
                    const SizedBox(height: 24),
                    _InfoBlock(
                      title: l10n.spectrogramInspectorWhatShowsTitle,
                      body: l10n.spectrogramInspectorWhatShowsBody,
                    ),
                    _InfoBlock(
                      title: l10n.spectrogramInspectorLimitsTitle,
                      body: l10n.spectrogramInspectorLimitsBody,
                    ),
                    _InfoBlock(
                      title: l10n.spectrogramInspectorMethodTitle,
                      body: l10n.spectrogramInspectorMethodBody,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.audioAnalysisSourceNote,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 11,
                        height: 1.4,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGraph(BuildContext context) {
    final view = _view;
    final image = _images[view];
    final failed = _failed.contains(view);
    if (image == null && !failed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_ensureImage(view));
      });
    }

    final ticks = _frequencyTicks(_data.maxFrequencyHz);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: _plotHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: _yAxisWidth,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final frequency in ticks)
                      Positioned(
                        right: 4,
                        top: _frequencyLabelTop(
                          frequency,
                          _data.minFrequencyHz,
                          _data.maxFrequencyHz,
                        ),
                        child: Text(
                          _frequencyLabel(frequency),
                          style: TextStyle(
                            fontFamily: 'GoogleSansFlex',
                            fontSize: 9,
                            color: context.adaptiveTextSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ColoredBox(
                    color: AppColors.surfaceDark,
                    child: failed || image == null
                        ? Center(
                            child: failed
                                ? Icon(
                                    Icons.broken_image_outlined,
                                    color: context.adaptiveTextSecondary,
                                  )
                                : const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.success,
                                    ),
                                  ),
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              final size = Size(
                                constraints.maxWidth,
                                constraints.maxHeight,
                              );
                              return GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTapDown: (details) =>
                                    _updateCursor(details.localPosition, size),
                                onPanStart: (details) =>
                                    _updateCursor(details.localPosition, size),
                                onPanUpdate: (details) =>
                                    _updateCursor(details.localPosition, size),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    RawImage(
                                      image: image,
                                      fit: BoxFit.fill,
                                      filterQuality: FilterQuality.low,
                                    ),
                                    if (_cursor != null)
                                      IgnorePointer(
                                        child: CustomPaint(
                                          painter: _CrosshairPainter(
                                            fraction: _cursor!,
                                            color: Colors.white.withValues(
                                              alpha: 0.85,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const SizedBox(width: _yAxisWidth),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _axisLabel(context, '0:00'),
                  _axisLabel(context, _midTime(widget.durationSeconds)),
                  _axisLabel(context, _endTime(widget.durationSeconds)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildReadout(BuildContext context) {
    final cursor = _cursor;
    if (cursor == null) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.touch_app_rounded,
            size: 16,
            color: context.adaptiveTextSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.spectrogramInspectorCursorHint,
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 12,
                height: 1.35,
                color: context.adaptiveTextSecondary,
              ),
            ),
          ),
        ],
      );
    }

    final column = ((cursor.dx * _data.columns).floor()).clamp(
      0,
      _data.columns - 1,
    );
    final bin = ((1 - cursor.dy) * (_data.bins - 1)).round().clamp(
      0,
      _data.bins - 1,
    );
    final duration = widget.durationSeconds;
    final timeSeconds = duration != null && duration > 0 && duration.isFinite
        ? duration * cursor.dx
        : null;
    final ratio = _data.maxFrequencyHz / _data.minFrequencyHz;
    final frequency =
        _data.minFrequencyHz *
        math.pow(ratio, bin / math.max(1, _data.bins - 1));
    final index = column * _data.bins + bin;

    final timeValue = timeSeconds == null
        ? '—'
        : formatDuration(
            Duration(microseconds: (timeSeconds * 1000000).round()),
          );
    final frequencyValue = frequency >= 1000
        ? l10n.khz2((frequency / 1000).toStringAsFixed(2))
        : l10n.hz(frequency.round());
    final levelValue = _view == SpectrogramChannelView.all && _hasStereo
        ? 'L ${_dbText(_data.leftDb[index])} · '
              'R ${_dbText(_data.rightDb[index])}'
        : _dbText(
            _view == SpectrogramChannelView.right && _hasStereo
                ? _data.rightDb[index]
                : _data.leftDb[index],
          );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: context.flickOutlineColor(AppColors.glassBorder),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _ReadoutValue(
              label: l10n.spectrogramInspectorTime,
              value: timeValue,
            ),
          ),
          Expanded(
            child: _ReadoutValue(
              label: l10n.spectrogramInspectorFrequency,
              value: frequencyValue,
            ),
          ),
          Expanded(
            flex: 2,
            child: _ReadoutValue(
              label: l10n.spectrogramInspectorLevel,
              value: levelValue,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChannelChip extends StatelessWidget {
  const _ChannelChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.glassBorderStrong : Colors.transparent,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: selected
                ? AppColors.textTertiary
                : context.flickOutlineColor(AppColors.glassBorder),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'GoogleSansFlex',
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected
                ? context.adaptiveTextPrimary
                : context.adaptiveTextSecondary,
          ),
        ),
      ),
    );
  }
}

class _ReadoutValue extends StatelessWidget {
  const _ReadoutValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'GoogleSansFlex',
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
            color: context.adaptiveTextSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'GoogleSansFlex',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: context.adaptiveTextPrimary,
          ),
        ),
      ],
    );
  }
}

class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
              color: context.adaptiveTextSecondary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            body,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 13,
              height: 1.4,
              color: context.adaptiveTextPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CrosshairPainter extends CustomPainter {
  const _CrosshairPainter({required this.fraction, required this.color});

  final Offset fraction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final x = fraction.dx * size.width;
    final y = fraction.dy * size.height;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    canvas.drawCircle(
      Offset(x, y),
      4,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_CrosshairPainter oldDelegate) =>
      oldDelegate.fraction != fraction || oldDelegate.color != color;
}

List<int> _frequencyTicks(double maxFrequencyHz) {
  const candidates = [20, 50, 100, 200, 500, 1000, 2000, 5000, 10000, 20000];
  return [
    for (final frequency in candidates)
      if (frequency <= maxFrequencyHz) frequency,
  ];
}

double _frequencyLabelTop(
  int frequency,
  double minFrequencyHz,
  double maxFrequencyHz,
) {
  final fraction = _logPosition(
    frequency.toDouble(),
    minFrequencyHz,
    maxFrequencyHz,
  );
  final top = (1 - fraction) * 260 - 6;
  return top.clamp(0.0, 260 - 12);
}

double _logPosition(
  double frequency,
  double minFrequencyHz,
  double maxFrequencyHz,
) {
  if (frequency <= minFrequencyHz) return 0;
  if (frequency >= maxFrequencyHz) return 1;
  return math.log(frequency / minFrequencyHz) /
      math.log(maxFrequencyHz / minFrequencyHz);
}

String _frequencyLabel(int frequency) {
  if (frequency >= 1000) return '${frequency ~/ 1000}k';
  return '$frequency';
}

String _midTime(double? seconds) {
  if (seconds == null || !seconds.isFinite || seconds <= 0) return '—';
  return _endTime(seconds / 2);
}

String _endTime(double? seconds) {
  if (seconds == null || !seconds.isFinite || seconds < 0) return '—';
  return formatDuration(Duration(microseconds: (seconds * 1000000).round()));
}

Widget _axisLabel(BuildContext context, String text) {
  return Text(
    text,
    style: TextStyle(
      fontFamily: 'GoogleSansFlex',
      fontSize: 9,
      color: context.adaptiveTextSecondary,
    ),
  );
}

String _dbText(double db) {
  if (!db.isFinite) return '—';
  return '${db.toStringAsFixed(1)} dBFS';
}
