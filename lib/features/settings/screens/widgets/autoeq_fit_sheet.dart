import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flick/l10n/settings_l10n.dart';
import 'package:flick/services/autoeq/frequency_curve.dart';
import 'package:flick/services/autoeq/peq_fitter.dart';
import 'package:flick/services/autoeq/squiglink_source.dart';
import 'package:flick/services/autoeq_catalog_service.dart';
import 'package:flick/widgets/common/glass_bottom_sheet.dart';

Future<AutoEqEntry?> showAutoEqFitSheet(
  BuildContext context, {
  required SquiglinkSource source,
  required SquiglinkMeasurement measurement,
}) {
  return showModalBottomSheet<AutoEqEntry>(
    useRootNavigator: true,
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: AppBottomSheetSurface(
        maxHeightRatio: 0.92,
        padding: EdgeInsets.zero,
        child: _AutoEqFitSheet(source: source, measurement: measurement),
      ),
    ),
  );
}

class _AutoEqFitSheet extends StatefulWidget {
  const _AutoEqFitSheet({required this.source, required this.measurement});

  final SquiglinkSource source;
  final SquiglinkMeasurement measurement;

  @override
  State<_AutoEqFitSheet> createState() => _AutoEqFitSheetState();
}

class _AutoEqFitSheetState extends State<_AutoEqFitSheet> {
  SquiglinkMeasurementData? _data;
  bool _loading = true;
  bool _failed = false;
  bool _fitting = false;
  TargetCurve _target = TargetCurve.flat;
  FitResult? _result;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await widget.source.fetchMeasurement(widget.measurement);
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _fit() async {
    final data = _data;
    if (data == null || _fitting) return;
    setState(() {
      _fitting = true;
      _failed = false;
    });
    try {
      final result = await Future<FitResult>(
        () => PeqFitter.fit(measurement: data, target: _target),
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _fitting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _fitting = false;
        _failed = true;
      });
    }
  }

  Future<void> _importTarget() async {
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['txt', 'csv'],
        withData: true,
      );
      if (picked == null || picked.files.isEmpty) return;
      final file = picked.files.first;
      final bytes =
          file.bytes ??
          (file.path == null ? null : await File(file.path!).readAsBytes());
      if (bytes == null) {
        throw const FormatException();
      }
      final curve = parseRewCurve(utf8.decode(bytes, allowMalformed: true));
      if (!mounted) return;
      setState(() {
        _target = TargetCurve.imported(file.name, curve);
        _result = null;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.autoeqTargetImportFailed)));
    }
  }

  void _apply() {
    final result = _result;
    if (result == null) return;
    Navigator.of(context).pop(result.entry);
  }

  @override
  Widget build(BuildContext context) {
    final measurement = widget.measurement;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spacingLg,
            AppConstants.spacingSm,
            AppConstants.spacingSm,
            AppConstants.spacingXs,
          ),
          child: Row(
            children: [
              Icon(
                Icons.graphic_eq_rounded,
                color: context.adaptiveTextPrimary,
                size: 22,
              ),
              const SizedBox(width: AppConstants.spacingSm),
              Expanded(
                child: Text(
                  l10n.autoeqFitSheetTitle,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: context.adaptiveTextPrimary,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                icon: Icon(
                  Icons.close_rounded,
                  color: context.adaptiveTextSecondary,
                ),
              ),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingLg,
              0,
              AppConstants.spacingLg,
              AppConstants.spacingMd,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  measurement.displayName,
                  style: TextStyle(
                    color: context.adaptiveTextPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: AppConstants.spacingXs),
                if (_loading)
                  Padding(
                    padding: const EdgeInsets.all(AppConstants.spacingLg),
                    child: Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: context.adaptiveTextPrimary,
                      ),
                    ),
                  )
                else if (_data == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppConstants.spacingLg,
                    ),
                    child: Text(
                      l10n.autoeqFitFailed,
                      style: TextStyle(color: AppColors.error),
                    ),
                  )
                else ...[
                  _buildTargetRow(context),
                  const SizedBox(height: AppConstants.spacingSm),
                  Container(
                    height: 190,
                    decoration: BoxDecoration(
                      color: AppColors.glassBackground,
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusMd,
                      ),
                      border: Border.all(
                        color: context.flickOutlineColor(AppColors.glassBorder),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusMd,
                      ),
                      child: CustomPaint(
                        painter: _FitCurvePainter(
                          measured: _data!.curve,
                          target: _target,
                          result: _result,
                          gridColor: context.flickOutlineColor(
                            AppColors.glassBorder,
                          ),
                          measuredColor: context.adaptiveTextTertiary,
                          targetColor: AppColors.accent,
                          correctedColor: AppColors.success,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingSm),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _fitting ? null : _importTarget,
                          icon: const Icon(Icons.file_open_outlined, size: 18),
                          label: Text(l10n.autoeqImportTarget),
                        ),
                      ),
                      const SizedBox(width: AppConstants.spacingSm),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _fitting ? null : _fit,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: AppColors.background,
                          ),
                          icon: _fitting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.auto_fix_high_rounded,
                                  size: 18,
                                ),
                          label: Text(
                            _fitting
                                ? l10n.autoeqFitting
                                : l10n.autoeqFitAction,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_failed) ...[
                    const SizedBox(height: AppConstants.spacingSm),
                    Text(
                      l10n.autoeqFitFailed,
                      style: TextStyle(color: AppColors.error),
                    ),
                  ],
                  if (_result != null) ...[
                    const SizedBox(height: AppConstants.spacingSm),
                    Text(
                      l10n.autoeqFitResult(
                        _result!.entry.bands.length,
                        _result!.rmsResidualDb.toStringAsFixed(2),
                        _result!.preampDb.toStringAsFixed(1),
                      ),
                      style: TextStyle(
                        color: context.adaptiveTextSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppConstants.spacingSm),
                  Text(
                    l10n.autoeqMeasurementAttribution(
                      measurement.siteName,
                      measurement.username,
                    ),
                    style: TextStyle(
                      color: context.adaptiveTextTertiary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spacingLg,
            AppConstants.spacingSm,
            AppConstants.spacingLg,
            AppConstants.spacingMd,
          ),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: AppColors.glassBorder, width: 1),
            ),
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _result == null ? null : _apply,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                disabledBackgroundColor: AppColors.surfaceLight.withValues(
                  alpha: 0.6,
                ),
                foregroundColor: AppColors.background,
                disabledForegroundColor: AppColors.textTertiary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
              ),
              child: Text(l10n.apply),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTargetRow(BuildContext context) {
    return Wrap(
      spacing: AppConstants.spacingXs,
      runSpacing: AppConstants.spacingXs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ChoiceChip(
          label: Text(l10n.autoeqFlatTarget),
          selected: _target.id == TargetCurve.flat.id,
          onSelected: (_) {
            setState(() {
              _target = TargetCurve.flat;
              _result = null;
            });
          },
        ),
        if (_target.id != TargetCurve.flat.id)
          ChoiceChip(
            label: Text(_target.name),
            selected: true,
            onSelected: (_) {},
          ),
      ],
    );
  }
}

class _FitCurvePainter extends CustomPainter {
  _FitCurvePainter({
    required this.measured,
    required this.target,
    required this.result,
    required this.gridColor,
    required this.measuredColor,
    required this.targetColor,
    required this.correctedColor,
  });

  final MeasurementCurve measured;
  final TargetCurve target;
  final FitResult? result;
  final Color gridColor;
  final Color measuredColor;
  final Color targetColor;
  final Color correctedColor;

  static const _minHz = 20.0;
  static const _maxHz = 20000.0;
  static const _minDb = -18.0;
  static const _maxDb = 18.0;

  double _x(double hz, double width) {
    final clamped = hz.clamp(_minHz, _maxHz);
    final t =
        (math.log(clamped) - math.log(_minHz)) /
        (math.log(_maxHz) - math.log(_minHz));
    return t * width;
  }

  double _y(double db, double height) {
    final clamped = db.clamp(_minDb, _maxDb);
    final t = (clamped - _minDb) / (_maxDb - _minDb);
    return height - t * height;
  }

  Path _path(MeasurementCurve curve, double width, double height) {
    final path = Path();
    var first = true;
    for (final point in curve.points) {
      final x = _x(point.frequencyHz, width);
      final y = _y(point.db, height);
      if (first) {
        path.moveTo(x, y);
        first = false;
      } else {
        path.lineTo(x, y);
      }
    }
    return path;
  }

  Path _targetPath(MeasurementCurve curve, double width, double height) {
    final path = Path();
    var first = true;
    for (final point in curve.points) {
      final y = _y(target.dbAt(point.frequencyHz), height);
      final x = _x(point.frequencyHz, width);
      if (first) {
        path.moveTo(x, y);
        first = false;
      } else {
        path.lineTo(x, y);
      }
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final hz in [
      20.0,
      50.0,
      100.0,
      200.0,
      500.0,
      1000.0,
      2000.0,
      5000.0,
      10000.0,
      20000.0,
    ]) {
      final x = _x(hz, size.width);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var db = -18.0; db <= 18.0; db += 6.0) {
      final y = _y(db, size.height);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final measuredPaint = Paint()
      ..color = measuredColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawPath(_path(measured, size.width, size.height), measuredPaint);

    final targetPaint = Paint()
      ..color = targetColor.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final targetCurve =
        result?.target ??
        MeasurementCurve([
          for (final p in measured.points)
            FrequencyPoint(p.frequencyHz, target.dbAt(p.frequencyHz)),
        ]);
    canvas.drawPath(
      _targetPath(targetCurve, size.width, size.height),
      targetPaint,
    );

    final fit = result;
    if (fit != null) {
      final correctedPaint = Paint()
        ..color = correctedColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawPath(
        _path(fit.corrected, size.width, size.height),
        correctedPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FitCurvePainter oldDelegate) =>
      oldDelegate.measured != measured ||
      oldDelegate.target != target ||
      oldDelegate.result != result;
}
