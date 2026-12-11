import 'package:flutter/material.dart';

import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:flick/l10n/english_l10n.dart';
import 'package:flick/models/player_action_button.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/models/player_screen_mode.dart';

/// Shared editor for one player layout profile.
///
/// Both Settings > Player Layout and the in-player layout sheet embed this
/// widget so users see the same controls; the live preview is shared via PlayerLayoutProfilePreview.
class PlayerLayoutProfileEditor extends StatelessWidget {
  const PlayerLayoutProfileEditor({
    super.key,
    required this.profile,
    required this.mode,
    required this.orientation,
    required this.onChanged,
    required this.onReset,
    this.inlineActionChips = false,
  });

  final PlayerLayoutProfile profile;
  final PlayerScreenMode mode;
  final PlayerLayoutOrientation orientation;
  final ValueChanged<PlayerLayoutProfile> onChanged;
  final VoidCallback onReset;

  /// The sheet keeps quick actions in plain sight as chips; Settings opens a
  /// dedicated picker page per slot so the list does not dominate the page.
  final bool inlineActionChips;

  bool get _isArtwork => mode == PlayerScreenMode.artworkCard;

  void _update(PlayerLayoutProfile next) => onChanged(next);

  @override
  Widget build(BuildContext context) {
    final sideChoices = [
      (PlayerPaneSide.left, l10n.playerPaneLeft),
      (PlayerPaneSide.right, l10n.playerPaneRight),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (orientation == PlayerLayoutOrientation.landscape) ...[
          _choiceRow(
            l10n.artworkSide,
            profile.artworkSide,
            sideChoices,
            (value) => _update(profile.copyWith(artworkSide: value)),
          ),
          _choiceRow(l10n.lyricsPlacement, profile.lyricsPlacement, [
            (PlayerLyricsPlacement.albumArt, l10n.lyricsOnAlbumArt),
            (PlayerLyricsPlacement.songInfo, l10n.lyricsOnSongInfo),
          ], (value) => _update(profile.copyWith(lyricsPlacement: value))),
          const SizedBox(height: 14),
        ],
        _sectionTitle(l10n.metadata),
        _buildMetadataSection(),
        const SizedBox(height: 14),
        _sectionTitle(l10n.artwork),
        _buildArtworkSection(),
        const SizedBox(height: 14),
        _buildQuickActionsSection(context),
        const SizedBox(height: 14),
        _sectionTitle(l10n.progressBar),
        _buildProgressSection(),
        const SizedBox(height: 14),
        _sectionTitle('Media controls'),
        _buildControlsSection(),
        const SizedBox(height: 14),
        _sectionTitle('Vertical spacing'),
        _buildSpacingSection(),
        const SizedBox(height: 14),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: onReset,
            icon: const Icon(Icons.restart_alt_rounded, size: 18),
            label: Text(l10n.reset),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Metadata
  // ---------------------------------------------------------------------------

  Widget _buildMetadataSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _toggleRow(
          l10n.showTitle,
          profile.showTitle,
          (value) => _update(profile.copyWith(showTitle: value)),
        ),
        _sliderRow(
          'Title size',
          profile.titleScale,
          0.5,
          1.75,
          25,
          _percent(profile.titleScale),
          (value) => _update(profile.copyWith(titleScale: value)),
        ),
        _textAlignmentRow(
          l10n.title,
          profile.titleAlignment,
          (value) => _update(profile.copyWith(titleAlignment: value)),
        ),
        const SizedBox(height: 8),
        _toggleRow(
          l10n.showArtist,
          profile.showArtist,
          (value) => _update(profile.copyWith(showArtist: value)),
        ),
        _sliderRow(
          'Artist size',
          profile.artistScale,
          0.5,
          1.75,
          25,
          _percent(profile.artistScale),
          (value) => _update(profile.copyWith(artistScale: value)),
        ),
        _textAlignmentRow(
          l10n.artist,
          profile.artistAlignment,
          (value) => _update(profile.copyWith(artistAlignment: value)),
        ),
        const SizedBox(height: 8),
        _toggleRow(
          l10n.showAlbum,
          profile.showAlbum,
          (value) => _update(profile.copyWith(showAlbum: value)),
        ),
        _sliderRow(
          'Album size',
          profile.albumScale,
          0.5,
          1.75,
          25,
          _percent(profile.albumScale),
          (value) => _update(profile.copyWith(albumScale: value)),
        ),
        _textAlignmentRow(
          l10n.album,
          profile.albumAlignment,
          (value) => _update(profile.copyWith(albumAlignment: value)),
        ),
        const SizedBox(height: 8),
        _sliderRow(
          l10n.textPlacement,
          profile.textVerticalOffset,
          -80,
          80,
          32,
          _offsetLabel(profile.textVerticalOffset),
          (value) => _update(profile.copyWith(textVerticalOffset: value)),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Artwork
  // ---------------------------------------------------------------------------

  Widget _buildArtworkSection() {
    if (!_isArtwork) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _sliderRow(
            l10n.fullViewCardSize,
            profile.immersiveFullViewScale,
            0.6,
            1.5,
            18,
            _percent(profile.immersiveFullViewScale),
            (value) => _update(profile.copyWith(immersiveFullViewScale: value)),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _sliderRow(
          l10n.artworkSize,
          profile.artworkScale,
          0.5,
          1.5,
          20,
          _percent(profile.artworkScale),
          (value) => _update(profile.copyWith(artworkScale: value)),
        ),
        _sliderRow(
          l10n.artworkPlacement,
          profile.artworkVerticalOffset,
          -96,
          96,
          24,
          _offsetLabel(profile.artworkVerticalOffset),
          (value) => _update(profile.copyWith(artworkVerticalOffset: value)),
        ),
        _toggleRow(
          l10n.showFrame,
          profile.showFrame,
          (value) => _update(profile.copyWith(showFrame: value)),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Quick actions & file info
  // ---------------------------------------------------------------------------

  Widget _buildQuickActionsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (inlineActionChips)
          _sectionTitle(l10n.quickActions)
        else
          SettingsSectionHeader(l10n.quickActions, sectionId: 'quickActions'),
        _toggleRow(
          l10n.showFileInfo,
          profile.showFileInfo,
          (value) => _update(profile.copyWith(showFileInfo: value)),
        ),
        if (inlineActionChips) ...[
          _slotChips(
            l10n.leftTop,
            profile.leftTopAction,
            (action) => _update(profile.copyWith(leftTopAction: action)),
          ),
          _slotChips(
            l10n.leftBottom,
            profile.leftAction,
            (action) => _update(profile.copyWith(leftAction: action)),
          ),
          _slotChips(
            l10n.rightTop,
            profile.rightTopAction,
            (action) => _update(profile.copyWith(rightTopAction: action)),
          ),
          _slotChips(
            l10n.rightBottom,
            profile.rightAction,
            (action) => _update(profile.copyWith(rightAction: action)),
          ),
        ] else ...[
          _actionPickerRow(
            context,
            l10n.leftTopButton,
            profile.leftTopAction,
            (action) => _update(profile.copyWith(leftTopAction: action)),
          ),
          const SettingsDivider(),
          _actionPickerRow(
            context,
            l10n.leftBottomButton,
            profile.leftAction,
            (action) => _update(profile.copyWith(leftAction: action)),
          ),
          const SettingsDivider(),
          _actionPickerRow(
            context,
            l10n.rightTopButton,
            profile.rightTopAction,
            (action) => _update(profile.copyWith(rightTopAction: action)),
          ),
          const SettingsDivider(),
          _actionPickerRow(
            context,
            l10n.rightBottomButton,
            profile.rightAction,
            (action) => _update(profile.copyWith(rightAction: action)),
          ),
        ],
        _sliderRow(
          'Icon size',
          profile.actionIconScale,
          0.6,
          1.5,
          18,
          _percent(profile.actionIconScale),
          (value) => _update(profile.copyWith(actionIconScale: value)),
        ),
        _sliderRow(
          'Action spacing',
          profile.actionSpacing,
          0,
          24,
          12,
          _dp(profile.actionSpacing),
          (value) => _update(profile.copyWith(actionSpacing: value)),
        ),
        _sliderRow(
          'Badge size',
          profile.fileBadgeScale,
          0.6,
          1.5,
          18,
          _percent(profile.fileBadgeScale),
          (value) => _update(profile.copyWith(fileBadgeScale: value)),
        ),
        _toggleRow(
          'Format badge',
          profile.showFileTypeBadge,
          (value) => _update(profile.copyWith(showFileTypeBadge: value)),
        ),
        _toggleRow(
          'Rate badge',
          profile.showRateBadge,
          (value) => _update(profile.copyWith(showRateBadge: value)),
        ),
        _toggleRow(
          'Quality badge',
          profile.showQualityBadge,
          (value) => _update(profile.copyWith(showQualityBadge: value)),
        ),
      ],
    );
  }

  Widget _slotChips(
    String label,
    PlayerActionButton current,
    ValueChanged<PlayerActionButton> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _rowLabel(label),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final action in PlayerActionButton.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(action.labelFor(l10n)),
                      selected: action == current,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => onChanged(action),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionPickerRow(
    BuildContext context,
    String label,
    PlayerActionButton current,
    ValueChanged<PlayerActionButton> onChanged,
  ) {
    return NavigationSetting(
      icon: current.icon,
      title: label,
      subtitle: current.labelFor(l10n),
      onTap: () => _pickAction(context, label, current, onChanged),
    );
  }

  Future<void> _pickAction(
    BuildContext context,
    String title,
    PlayerActionButton current,
    ValueChanged<PlayerActionButton> onChanged,
  ) async {
    final selected = await Navigator.of(context).push<PlayerActionButton>(
      MaterialPageRoute<PlayerActionButton>(
        builder: (pickerContext) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.chooseAction.toUpperCase())),
            body: ListView.builder(
              itemCount: PlayerActionButton.values.length,
              itemBuilder: (context, index) {
                final action = PlayerActionButton.values[index];
                return ListTile(
                  leading: Icon(action.icon),
                  title: Text(action.labelFor(l10n)),
                  trailing: action == current
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () => Navigator.of(pickerContext).pop(action),
                );
              },
            ),
          );
        },
      ),
    );
    if (selected != null && selected != current) onChanged(selected);
  }

  // ---------------------------------------------------------------------------
  // Progress & time
  // ---------------------------------------------------------------------------

  Widget _buildProgressSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _sliderRow(
          'Progress length',
          profile.progressWidthScale,
          0.35,
          1.0,
          13,
          _percent(profile.progressWidthScale),
          (value) => _update(profile.copyWith(progressWidthScale: value)),
        ),
        _sliderRow(
          'Time size',
          profile.timeTextScale,
          0.6,
          1.8,
          24,
          _percent(profile.timeTextScale),
          (value) => _update(profile.copyWith(timeTextScale: value)),
        ),
        _choiceRow<PlayerTimeMode>('Time labels', profile.timeMode, const [
          (PlayerTimeMode.elapsedTotal, 'Elapsed + total'),
          (PlayerTimeMode.elapsedRemaining, 'Elapsed + remaining'),
        ], (value) => _update(profile.copyWith(timeMode: value))),
        _choiceRow<PlayerDurationFormatMode>(
          'Duration format',
          profile.durationFormat,
          [
            (PlayerDurationFormatMode.auto, l10n.automatic),
            (PlayerDurationFormatMode.compact, 'Compact'),
            (PlayerDurationFormatMode.alwaysHours, 'Always hours'),
          ],
          (value) => _update(profile.copyWith(durationFormat: value)),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Media controls
  // ---------------------------------------------------------------------------

  Widget _buildControlsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _sliderRow(
          'Side buttons',
          profile.sideButtonScale,
          0.6,
          1.4,
          16,
          _percent(profile.sideButtonScale),
          (value) => _update(profile.copyWith(sideButtonScale: value)),
        ),
        _sliderRow(
          'Play button',
          profile.playButtonScale,
          0.6,
          1.4,
          16,
          _percent(profile.playButtonScale),
          (value) => _update(profile.copyWith(playButtonScale: value)),
        ),
        _sliderRow(
          'Spacing',
          profile.controlsSpacing,
          0,
          40,
          20,
          _dp(profile.controlsSpacing),
          (value) => _update(profile.copyWith(controlsSpacing: value)),
        ),
        _choiceRow<PlayerControlsAlignment>(
          'Alignment',
          profile.controlsAlignment,
          [
            (PlayerControlsAlignment.adaptive, l10n.adaptive),
            (PlayerControlsAlignment.left, l10n.left),
            (PlayerControlsAlignment.center, l10n.center),
            (PlayerControlsAlignment.right, l10n.right),
            (PlayerControlsAlignment.spread, 'Spread'),
          ],
          (value) => _update(profile.copyWith(controlsAlignment: value)),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Vertical spacing
  // ---------------------------------------------------------------------------

  Widget _buildSpacingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_isArtwork)
          _sliderRow(
            'Above artwork',
            profile.artworkTopSpacing,
            0,
            64,
            32,
            _dp(profile.artworkTopSpacing),
            (value) => _update(profile.copyWith(artworkTopSpacing: value)),
          ),
        _sliderRow(
          'Above title',
          profile.titleTopSpacing,
          0,
          64,
          32,
          _dp(profile.titleTopSpacing),
          (value) => _update(profile.copyWith(titleTopSpacing: value)),
        ),
        _sliderRow(
          'Above artist',
          profile.artistTopSpacing,
          0,
          64,
          32,
          _dp(profile.artistTopSpacing),
          (value) => _update(profile.copyWith(artistTopSpacing: value)),
        ),
        _sliderRow(
          'Above album',
          profile.albumTopSpacing,
          0,
          64,
          32,
          _dp(profile.albumTopSpacing),
          (value) => _update(profile.copyWith(albumTopSpacing: value)),
        ),
        _sliderRow(
          'Above quick actions',
          profile.actionsTopSpacing,
          0,
          64,
          32,
          _dp(profile.actionsTopSpacing),
          (value) => _update(profile.copyWith(actionsTopSpacing: value)),
        ),
        _sliderRow(
          'Above progress',
          profile.progressTopSpacing,
          0,
          64,
          32,
          _dp(profile.progressTopSpacing),
          (value) => _update(profile.copyWith(progressTopSpacing: value)),
        ),
        _sliderRow(
          'Above time',
          profile.timeTopSpacing,
          0,
          64,
          32,
          _dp(profile.timeTopSpacing),
          (value) => _update(profile.copyWith(timeTopSpacing: value)),
        ),
        _sliderRow(
          'Above controls',
          profile.controlsTopSpacing,
          0,
          64,
          32,
          _dp(profile.controlsTopSpacing),
          (value) => _update(profile.copyWith(controlsTopSpacing: value)),
        ),
        _sliderRow(
          'Bottom spacing',
          profile.bottomSpacing,
          0,
          64,
          32,
          _dp(profile.bottomSpacing),
          (value) => _update(profile.copyWith(bottomSpacing: value)),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Shared building blocks
  // ---------------------------------------------------------------------------

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'GoogleSansFlex',
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: Colors.white70,
        ),
      ),
    );
  }

  Widget _rowLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'GoogleSansFlex',
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: Colors.white.withValues(alpha: 0.75),
      ),
    );
  }

  Widget _toggleRow(String label, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: _rowLabel(label)),
          Switch(
            value: value,
            onChanged: onChanged,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }

  Widget _sliderRow(
    String label,
    double value,
    double min,
    double max,
    int divisions,
    String display,
    ValueChanged<double> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(child: _rowLabel(label)),
              Text(
                display,
                style: TextStyle(
                  fontFamily: 'GoogleSansFlex',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _textAlignmentRow(
    String label,
    PlayerTextAlignment value,
    ValueChanged<PlayerTextAlignment> onChanged,
  ) {
    return _choiceRow<PlayerTextAlignment>(label, value, [
      (PlayerTextAlignment.left, l10n.left),
      (PlayerTextAlignment.center, l10n.center),
      (PlayerTextAlignment.right, l10n.right),
    ], onChanged);
  }

  Widget _choiceRow<T>(
    String label,
    T value,
    List<(T, String)> options,
    ValueChanged<T> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _rowLabel(label),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final option in options)
                ChoiceChip(
                  label: Text(option.$2),
                  selected: value == option.$1,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => onChanged(option.$1),
                ),
            ],
          ),
        ],
      ),
    );
  }

  static String _percent(double value) => '${(value * 100).round()}%';

  static String _dp(double value) => '${value.round()} dp';

  static String _offsetLabel(double value) {
    if (value == 0) return '0 dp';
    return value > 0 ? '+${value.round()} dp' : '${value.round()} dp';
  }
}
