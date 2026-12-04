import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flick/widgets/common/flick_dialog.dart';
import 'package:flick/widgets/common/flick_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/app_theme.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/core/utils/app_haptics.dart';
import 'package:flick/core/utils/app_log.dart';
import 'package:flick/core/utils/log_redactor.dart';
import 'package:flick/l10n/settings_l10n.dart';

class LogsScreen extends ConsumerStatefulWidget {
  const LogsScreen({super.key});

  @override
  ConsumerState<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends ConsumerState<LogsScreen> {
  final ScrollController _ctrl = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  final Set<LogSource> _sources = {};
  bool _stickToBottom = true;
  bool _isUploading = false;

  @override
  void dispose() {
    _ctrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  List<LogEntry> _filtered(List<LogEntry> all) {
    var result = all;
    if (_sources.isNotEmpty) {
      result = result.where((e) => _sources.contains(e.source)).toList(growable: false);
    }
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      result = result.where((e) => e.message.toLowerCase().contains(q)).toList(growable: false);
    }
    return result;
  }

  void _stickIfWanted() {
    if (!_stickToBottom) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_ctrl.hasClients) return;
      _ctrl.jumpTo(_ctrl.position.maxScrollExtent);
    });
  }

  String _ts(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}:'
      '${t.second.toString().padLeft(2, '0')}.'
      '${t.millisecond.toString().padLeft(3, '0')}';

  String _format(LogEntry e) =>
      '${_ts(e.timestamp)} [${e.source.name}] '
      '${redactSensitiveLogText(e.message)}';

  Color _sourceColor(LogSource s) {
    switch (s) {
      case LogSource.dart:
        return const Color(0xFFB0B0B0);
      case LogSource.rust:
        return const Color(0xFF8BB8FF);
      case LogSource.crash:
        return const Color(0xFFFF6B6B);
      case LogSource.zone:
        return const Color(0xFFFFB454);
      case LogSource.platform:
        return const Color(0xFFC4A3FF);
    }
  }

  Future<void> _copyAll(List<LogEntry> entries) async {
    if (entries.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: entries.map(_format).join('\n')));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showFlickSnackBar(
      SnackBar(content: Text(l10n.logsCopied)),
    );
  }

  Future<void> _shareAll(List<LogEntry> entries) async {
    if (entries.isEmpty) return;
    try {
      final stamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .split('.')
          .first;
      final directory = await getTemporaryDirectory();
      final file = File(p.join(directory.path, 'flick_logs_$stamp.txt'));
      await file.writeAsString(
        entries.map(_format).join('\n'),
        flush: true,
      );
      if (!mounted) return;
      await Share.shareXFiles([XFile(file.path)], subject: l10n.flickLogs);
    } catch (e) {
      _snack(l10n.shareFailed(e));
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showFlickSnackBar(SnackBar(content: Text(message)));
  }

  // ponytail: unlisted dpaste paste, anonymous, 30-day expiry. Not private —
  // anyone with the link reads it — so we warn + consent before upload instead
  // of building a lossy scrubber that would strip diagnostic file paths.
  Future<void> _uploadAsLink(List<LogEntry> entries) async {
    if (entries.isEmpty) return;
    final ok = await FlickDialogs.confirm(
      context,
      title: l10n.englishForFilipino.uploadLogsAsALink,
      message:
          l10n.yourLogsAreUploadedToDpaste,
      confirmLabel: l10n.englishForFilipino.upload,
      icon: Icons.warning_amber_rounded,
    );
    if (!ok) return;

    setState(() => _isUploading = true);
    try {
      final res = await http
          .post(
            Uri.parse('https://dpaste.com/api/v2/'),
            headers: {'User-Agent': 'Flick/$kAppVersionLabel'},
            body: {
              'content': entries.map(_format).join('\n'),
              'syntax': 'text',
              'expiry_days': '30',
            },
          )
          .timeout(const Duration(seconds: 20));
      if (res.statusCode == 201) {
        final url = res.body.trim();
        await Clipboard.setData(ClipboardData(text: url));
        if (!mounted) return;
        _showLinkDialog(url);
      } else {
        _snack(l10n.uploadFailed(res.statusCode));
      }
    } catch (e) {
      _snack(l10n.uploadFailed2(e));
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showLinkDialog(String url) {
    showFlickDialog<void>(
      context: context,
      barrierLabel: l10n.linkReady,
      builder: (ctx) => FlickDialog(
        title: l10n.englishForFilipino.linkReady,
        content: SelectableText(
          url,
          style: TextStyle(
            color: AppColors.accent,
            fontFamily: 'monospace',
          ),
        ),
        actions: [
          FlickDialogButton(
            label: l10n.englishForFilipino.copy,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: url));
              if (ctx.mounted) Navigator.pop(ctx);
            },
          ),
          FlickDialogButton(
            label: l10n.englishForFilipino.share,
            onPressed: () {
              Navigator.pop(ctx);
              Share.share(url, subject: l10n.flickLogs);
            },
          ),
          FlickDialogButton(
            label: l10n.englishForFilipino.done,
            style: FlickDialogButtonStyle.primary,
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
      ),
    );
  }

  Future<void> _saveAsText(List<LogEntry> entries) async {
    if (entries.isEmpty) return;
    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
    final path = await FilePicker.saveFile(
      dialogTitle: l10n.saveLogs,
      fileName: 'flick_logs_$stamp.txt',
      type: FileType.custom,
      allowedExtensions: const ['txt'],
      bytes: Uint8List.fromList(utf8.encode(entries.map(_format).join('\n'))),
    );
    if (path == null || !mounted) return;

    final share = await FlickDialogs.confirm(
      context,
      title: l10n.englishForFilipino.saved,
      message: l10n.savedToNNNshareIt(path),
      confirmLabel: l10n.englishForFilipino.share,
      cancelLabel: l10n.englishForFilipino.no,
    );
    if (share && mounted) {
      await Share.shareXFiles([XFile(path)], subject: l10n.flickLogs);
    }
  }

  Future<void> _confirmClear() async {
    final ok = await FlickDialogs.confirm(
      context,
      title: l10n.englishForFilipino.clearLogs,
      message:
          l10n.thisRemovesAllEntriesFromMemory(AppLog.instance.entries.length),
      confirmLabel: l10n.englishForFilipino.clear,
      destructive: true,
    );
    if (ok) {
      AppLog.instance.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),
            _buildControls(context),
            Expanded(child: _buildList(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingSm,
        vertical: AppConstants.spacingSm,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              AppHaptics.tap();
              Navigator.of(context).pop();
            },
            icon: Icon(LucideIcons.chevronLeft, color: context.adaptiveTextPrimary),
          ),
          Text(
            l10n.englishForFilipino.logs,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: context.adaptiveTextPrimary,
                ),
          ),
          const Spacer(),
          ListenableBuilder(
            listenable: AppLog.instance,
            builder: (context, _) {
              final count = AppLog.instance.entries.length;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: l10n.copy,
                    onPressed: count == 0
                        ? null
                        : () => _copyAll(_filtered(AppLog.instance.entries)),
                    icon: Icon(LucideIcons.copy, color: context.adaptiveTextSecondary),
                  ),
                  IconButton(
                    tooltip: l10n.copyLink,
                    onPressed: (count == 0 || _isUploading)
                        ? null
                        : () => _uploadAsLink(_filtered(AppLog.instance.entries)),
                    icon: _isUploading
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: context.adaptiveTextSecondary,
                            ),
                          )
                        : Icon(LucideIcons.link2, color: context.adaptiveTextSecondary),
                  ),
                  IconButton(
                    tooltip: l10n.share,
                    onPressed: count == 0
                        ? null
                        : () => _shareAll(_filtered(AppLog.instance.entries)),
                    icon: Icon(LucideIcons.share2, color: context.adaptiveTextSecondary),
                  ),
                  PopupMenuButton<String>(
                    tooltip: l10n.more,
                    icon: Icon(LucideIcons.moreVertical, color: context.adaptiveTextSecondary),
                    itemBuilder: (_) => [
                      PopupMenuItem(value: 'save', child: Text(l10n.saveAsText)),
                      PopupMenuItem(value: 'clear', child: Text(l10n.clear)),
                    ],
                    onSelected: (v) {
                      if (v == 'save') {
                        _saveAsText(_filtered(AppLog.instance.entries));
                      } else if (v == 'clear') {
                        _confirmClear();
                      }
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildControls(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppConstants.spacingMd),
      child: Column(
        children: [
          TextField(
            controller: _searchCtrl,
            style: TextStyle(color: context.adaptiveTextPrimary, fontSize: 13),
            decoration: InputDecoration(
              isDense: true,
              hintText: l10n.filterLogs,
              hintStyle: TextStyle(
                color: context.adaptiveTextTertiary,
                fontSize: 13,
              ),
              prefixIcon: Icon(
                LucideIcons.search,
                size: 16,
                color: context.adaptiveTextTertiary,
              ),
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                borderSide: BorderSide(
                  color: context.flickOutlineColor(AppColors.glassBorder),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                borderSide: BorderSide(
                  color: context.flickOutlineColor(AppColors.glassBorder),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                borderSide: BorderSide(color: context.adaptiveAccent),
              ),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: AppConstants.spacingSm),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _chip(context, null, l10n.all),
                for (final s in LogSource.values) _chip(context, s, s.name),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spacingSm),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, LogSource? source, String label) {
    final selected = source == null ? _sources.isEmpty : _sources.contains(source);
    final color = source == null ? context.adaptiveAccent : _sourceColor(source);
    return Padding(
      padding: const EdgeInsets.only(right: AppConstants.spacingXs),
      child: GestureDetector(
        onTap: () {
          AppHaptics.tap();
          setState(() {
            if (source == null) {
              _sources.clear();
            } else if (_sources.contains(source)) {
              _sources.remove(source);
            } else {
              _sources.add(source);
            }
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.18) : AppColors.surface,
            borderRadius: BorderRadius.circular(AppConstants.radiusRound),
            border: Border.all(
              color: selected
                  ? color
                  : context.flickOutlineColor(AppColors.glassBorder),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? color : context.adaptiveTextSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildList(BuildContext context) {
    return ListenableBuilder(
      listenable: AppLog.instance,
      builder: (context, _) {
        final entries = _filtered(AppLog.instance.entries);
        _stickIfWanted();
        if (entries.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spacingXl),
              child: Text(
                AppLog.instance.entries.isEmpty ? l10n.noLogsYet : l10n.noMatches,
                style: TextStyle(color: context.adaptiveTextTertiary),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (!_ctrl.hasClients) return false;
            final max = _ctrl.position.maxScrollExtent;
            final cur = _ctrl.position.pixels;
            final atBottom = (max - cur).abs() < 64;
            if (atBottom != _stickToBottom) {
              setState(() => _stickToBottom = atBottom);
            }
            return false;
          },
          child: ListView.builder(
            controller: _ctrl,
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingMd,
              AppConstants.spacingSm,
              AppConstants.spacingMd,
              AppConstants.spacingXl,
            ),
            itemCount: entries.length,
            itemBuilder: (context, i) {
              final e = entries[i];
              final c = _sourceColor(e.source);
              return Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontFamilyFallback: AppTheme.fontFamilyFallback,
                      fontSize: 11,
                      height: 1.3,
                      color: context.adaptiveTextSecondary,
                    ),
                    children: [
                      TextSpan(
                        text: '${_ts(e.timestamp)} ',
                        style: TextStyle(color: context.adaptiveTextTertiary),
                      ),
                      TextSpan(
                        text: '[${e.source.name}] ',
                        style: TextStyle(color: c, fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: e.message, style: const TextStyle(color: AppColors.textPrimary)),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
