import 'package:flick/widgets/common/flick_dialog.dart';
import 'package:flick/widgets/common/flick_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flick/core/theme/flick_outline.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flick/core/constants/app_constants.dart';
import 'package:flick/core/theme/app_colors.dart';
import 'package:flick/core/theme/adaptive_color_provider.dart';
import 'package:flick/models/song.dart';
import 'package:flick/services/metadata_editor_service.dart';
import 'package:flick/services/player_service.dart';
import 'package:flick/src/rust/api/metadata_editor.dart' as rust_metadata;
import 'package:flick/providers/providers.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flick/l10n/l10n.dart';

/// Deprecated: use [MetadataEditorBottomSheet] (`lib/features/songs/widgets/metadata_editor_bottom_sheet.dart:12`).
///
/// Kept temporarily for backward compatibility; will be deleted once the
/// bottom-sheet rollout is confirmed. New code should call
/// `MetadataEditorBottomSheet.show(context, song)`.
@Deprecated(
  'Use MetadataEditorBottomSheet.show instead – full-screen editor will be removed',
)
class MetadataEditorScreen extends ConsumerStatefulWidget {
  final Song song;

  const MetadataEditorScreen({super.key, required this.song});

  @override
  ConsumerState<MetadataEditorScreen> createState() =>
      _MetadataEditorScreenState();
}

class _MetadataEditorScreenState extends ConsumerState<MetadataEditorScreen> {
  late TextEditingController _titleController;
  late TextEditingController _artistController;
  late TextEditingController _albumController;
  late TextEditingController _albumArtistController;
  late TextEditingController _genreController;
  late TextEditingController _yearController;
  late TextEditingController _trackNumberController;
  late TextEditingController _discNumberController;

  late FocusNode _titleFocus;
  bool _isSaving = false;
  String? _error;

  bool get _isEditable =>
      widget.song.filePath != null &&
      widget.song.startOffsetMs == null &&
      !widget.song.isExternal;

  @override
  void initState() {
    super.initState();
    final s = widget.song;
    _titleController = TextEditingController(text: s.title);
    _artistController = TextEditingController(text: s.artist);
    _albumController = TextEditingController(text: s.album ?? '');
    _albumArtistController = TextEditingController(text: s.albumArtist ?? '');
    _genreController = TextEditingController(text: s.genre ?? '');
    _yearController =
        TextEditingController(text: s.year?.toString() ?? '');
    _trackNumberController =
        TextEditingController(text: s.trackNumber?.toString() ?? '');
    _discNumberController =
        TextEditingController(text: s.discNumber?.toString() ?? '');

    _titleFocus = FocusNode();

    for (final c in [
      _titleController,
      _artistController,
      _albumController,
      _albumArtistController,
      _genreController,
      _yearController,
      _trackNumberController,
      _discNumberController,
    ]) {
      c.addListener(() {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _artistController.dispose();
    _albumController.dispose();
    _albumArtistController.dispose();
    _genreController.dispose();
    _yearController.dispose();
    _trackNumberController.dispose();
    _discNumberController.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  bool get _hasChanges {
    final s = widget.song;
    return _titleController.text != s.title ||
        _artistController.text != s.artist ||
        _albumController.text != (s.album ?? '') ||
        _albumArtistController.text != (s.albumArtist ?? '') ||
        _genreController.text != (s.genre ?? '') ||
        _yearController.text != (s.year?.toString() ?? '') ||
        _trackNumberController.text != (s.trackNumber?.toString() ?? '') ||
        _discNumberController.text != (s.discNumber?.toString() ?? '');
  }

  String? _yearError() {
    final t = _yearController.text.trim();
    if (t.isEmpty) return null;
    final n = int.tryParse(t);
    if (n == null || n < 1 || n > 9999) return l10n.enterAYear19999;
    return null;
  }

  String? _trackError() => _positiveIntError(_trackNumberController, 'track');
  String? _discError() => _positiveIntError(_discNumberController, 'disc');

  String? _positiveIntError(TextEditingController c, String label) {
    final t = c.text.trim();
    if (t.isEmpty) return null;
    final n = int.tryParse(t);
    if (n == null || n < 0) return l10n.enterAValidNumber(label);
    return null;
  }

  bool get _hasInvalidFields =>
      _yearError() != null || _trackError() != null || _discError() != null;

  Future<void> _save() async {
    if (!_hasChanges || _isSaving || _hasInvalidFields) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });

    final artist = _artistController.text.trim();
    final fields = rust_metadata.TagEditFields(
      title: _titleController.text.trim().isNotEmpty
          ? _titleController.text.trim()
          : null,
      artist: artist.isNotEmpty && artist != widget.song.artist.trim()
          ? artist
          : null,
      album: _albumController.text.trim().isNotEmpty
          ? _albumController.text.trim()
          : null,
      albumArtist: _albumArtistController.text.trim().isNotEmpty
          ? _albumArtistController.text.trim()
          : null,
      genre: _genreController.text.trim().isNotEmpty
          ? _genreController.text.trim()
          : null,
      year: int.tryParse(_yearController.text.trim()),
      trackNumber: int.tryParse(_trackNumberController.text.trim()),
      discNumber: int.tryParse(_discNumberController.text.trim()),
    );

    final result =
        await MetadataEditorService.instance.writeTags(widget.song, fields);

    if (!mounted) return;

    if (result.saved) {
      final messenger = ScaffoldMessenger.of(context);
      final path = widget.song.filePath;
      if (path != null && path.isNotEmpty) {
        PlayerService().syncSongMetadata(
          filePath: path,
          title: fields.title,
          artist: fields.artist,
          album: fields.album,
          albumArtist: fields.albumArtist,
          genre: fields.genre,
          year: fields.year,
          trackNumber: fields.trackNumber,
          discNumber: fields.discNumber,
        );
      }
      ref.invalidate(songsProvider);
      Navigator.of(context).pop(true);
      if (result.verified) {
        messenger.showFlickSnackBar(
          SnackBar(
            content: Text(l10n.englishForFilipino.savedAndVerified),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      } else {
        messenger.showFlickSnackBar(
          SnackBar(
            content: Text(result.message ?? l10n.englishForFilipino.savedVerificationPending),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } else {
      setState(() {
        _isSaving = false;
        _error = result.message ?? l10n.failedToSaveMetadata2;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.adaptiveTextPrimary;
    final canSave =
        _isEditable && _hasChanges && !_isSaving && !_hasInvalidFields;

    return PopScope(
      canPop: !_isSaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _hasChanges && !_isSaving) {
          _showDiscardDialog(context);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          leading: IconButton(
            icon: Icon(LucideIcons.x, color: accent),
            onPressed: () {
              if (_hasChanges && !_isSaving) {
                _showDiscardDialog(context);
              } else {
                Navigator.of(context).pop(false);
              }
            },
          ),
          title: Text(
            l10n.editMetadata,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: accent,
            ),
          ),
        ),
        body: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          behavior: HitTestBehavior.translucent,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              AppConstants.spacingLg,
              AppConstants.spacingSm,
              AppConstants.spacingLg,
              AppConstants.spacingXl + AppConstants.spacingXxl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!_isEditable) ...[
                  _buildLockBanner(context),
                  const SizedBox(height: AppConstants.spacingLg),
                ],
                if (_error != null) ...[
                  _buildErrorBanner(context),
                  const SizedBox(height: AppConstants.spacingMd),
                ],
                _buildField(context, l10n.title, _titleController,
                    focusNode: _titleFocus,
                    enabled: _isEditable && !_isSaving,
                    textInputAction: TextInputAction.next),
                _buildField(context, l10n.artist, _artistController,
                    enabled: _isEditable && !_isSaving),
                _buildField(context, l10n.album, _albumController,
                    enabled: _isEditable && !_isSaving),
                _buildField(context, l10n.albumArtist, _albumArtistController,
                    enabled: _isEditable && !_isSaving),
                _buildField(context, l10n.genre, _genreController,
                    enabled: _isEditable && !_isSaving),
                _buildField(context, l10n.year, _yearController,
                    enabled: _isEditable && !_isSaving,
                    keyboardType: TextInputType.number,
                    errorText: _yearError()),
                _buildField(context, l10n.track3, _trackNumberController,
                    enabled: _isEditable && !_isSaving,
                    keyboardType: TextInputType.number,
                    errorText: _trackError()),
                _buildField(context, l10n.disc2, _discNumberController,
                    enabled: _isEditable && !_isSaving,
                    keyboardType: TextInputType.number,
                    errorText: _discError()),
                const SizedBox(height: AppConstants.spacingXl),
                _buildReadOnlyInfo(context),
              ],
            ),
          ),
        ),
        bottomNavigationBar: _isEditable ? _buildSaveBar(context, canSave) : null,
      ),
    );
  }

  Widget _buildLockBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        border: Border.all(
          color: context.flickOutlineColor(AppColors.glassBorder),
        ),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.lock, size: 16, color: AppColors.textTertiary),
          const SizedBox(width: AppConstants.spacingSm),
          Expanded(
            child: Text(
              widget.song.isExternal
                  ? l10n.externalSongsCannotBeEdited2
                  : l10n.cueSheetTracksCannotBeEdited2,
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      decoration: BoxDecoration(
        color: Colors.redAccent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.circleAlert, size: 16, color: Colors.redAccent),
          const SizedBox(width: AppConstants.spacingSm),
          Expanded(
            child: Text(
              _error!,
              style: const TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 13,
                color: Colors.redAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField(
    BuildContext context,
    String label,
    TextEditingController controller, {
    FocusNode? focusNode,
    bool enabled = true,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction? textInputAction,
    String? errorText,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppConstants.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.adaptiveTextSecondary,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            style: TextStyle(
              fontFamily: 'GoogleSansFlex',
              fontSize: 15,
              color: enabled
                  ? context.adaptiveTextPrimary
                  : AppColors.textTertiary,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: enabled
                  ? AppColors.surfaceLight
                  : AppColors.surfaceLight.withValues(alpha: 0.5),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppConstants.spacingMd,
                vertical: AppConstants.spacingSm + 2,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                borderSide: BorderSide(color: AppColors.accent, width: 1.5),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                borderSide: BorderSide(
                  color: context.flickOutlineColor(AppColors.glassBorder),
                ),
              ),
              errorText: errorText,
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                borderSide: BorderSide(color: Colors.redAccent, width: 1.2),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                borderSide: BorderSide(color: Colors.redAccent, width: 1.5),
              ),
              errorStyle: const TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 11,
                color: Colors.redAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnlyInfo(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 1, color: AppColors.glassBorderStrong),
        const SizedBox(height: AppConstants.spacingLg),
        Text(
          l10n.fileInformation,
          style: TextStyle(
            fontFamily: 'GoogleSansFlex',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: context.adaptiveTextSecondary,
          ),
        ),
        const SizedBox(height: AppConstants.spacingSm),
        _buildInfoRow(context, l10n.duration, widget.song.formattedDuration),
        _buildInfoRow(
            context, l10n.format, widget.song.fileType.toUpperCase()),
        if (widget.song.resolution != null)
          _buildInfoRow(context, l10n.resolution, widget.song.resolution!),
        if (widget.song.filePath != null)
          _buildInfoRow(context, l10n.filePath, widget.song.filePath!),
      ],
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.adaptiveTextSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'GoogleSansFlex',
                fontSize: 13,
                color: context.adaptiveTextPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveBar(BuildContext context, bool canSave) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppConstants.spacingLg,
          AppConstants.spacingSm,
          AppConstants.spacingLg,
          AppConstants.spacingSm,
        ),
        decoration: BoxDecoration(
          color: AppColors.background,
          border: Border(
            top: BorderSide(
              color: AppColors.glassBorder,
              width: 1,
            ),
          ),
        ),
        child: AnimatedSize(
          duration: AppConstants.animationFast,
          alignment: Alignment.center,
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: canSave ? _save : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                disabledBackgroundColor:
                    AppColors.surfaceLight.withValues(alpha: 0.6),
                foregroundColor: AppColors.background,
                disabledForegroundColor: AppColors.textTertiary,
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(AppConstants.radiusMd),
                ),
                padding: EdgeInsets.zero,
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(AppColors.background),
                      ),
                    )
                  : Text(
                      l10n.saveChanges,
                      style: TextStyle(
                        fontFamily: 'GoogleSansFlex',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showDiscardDialog(BuildContext context) async {
    final confirmed = await FlickDialogs.confirm(
      context,
      title: l10n.discardChanges2,
      message:
          l10n.youHaveUnsavedChangesAreYou,
      confirmLabel: l10n.discard,
      destructive: true,
    );
    if (confirmed && context.mounted) {
      Navigator.of(context).pop(false);
    }
  }
}
