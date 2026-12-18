import 'package:flutter/material.dart';

import 'package:flick/features/settings/widgets/settings_widgets.dart';
import 'package:flick/l10n/english_l10n.dart';
import 'package:flick/widgets/common/flick_dialog.dart';
import 'package:flick/widgets/common/flick_snackbar.dart';
import 'package:flick/models/player_action_button.dart';
import 'package:flick/models/player_layout_profile.dart';
import 'package:flick/models/player_screen_mode.dart';

Future<void> confirmResetAllPlayerLayouts(
  BuildContext context,
  Future<void> Function() reset,
) async {
  final confirmed = await FlickDialogs.confirm(
    context,
    title: l10n.resetToDefaults,
    message: l10n.resetAllPlayerLayoutsDescription,
    confirmLabel: l10n.reset,
    icon: Icons.restart_alt_rounded,
  );
  if (!confirmed || !context.mounted) return;
  String message;
  try {
    await reset();
    message = l10n.playerLayoutsReset;
  } catch (_) {
    message = l10n.failedToSave;
  }
  if (!context.mounted) return;
  ScaffoldMessenger.maybeOf(
    context,
  )?.showFlickSnackBar(SnackBar(content: Text(message)));
}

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
    this.inlineActionChips = false,
    this.activeSliderId,
    this.onSliderInteractionStart,
    this.onSliderInteractionEnd,
  });

  final PlayerLayoutProfile profile;
  final PlayerScreenMode mode;
  final PlayerLayoutOrientation orientation;
  final ValueChanged<PlayerLayoutProfile> onChanged;

  /// The sheet keeps quick actions in plain sight as chips; Settings opens a
  /// dedicated picker page per slot so the list does not dominate the page.
  final bool inlineActionChips;

  /// Slider label currently being dragged, used by the player sheet to keep
  /// that control readable while the rest of the sheet fades away.
  final String? activeSliderId;
  final ValueChanged<String>? onSliderInteractionStart;
  final ValueChanged<String>? onSliderInteractionEnd;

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
        if (profile.usesAdaptiveSizing)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              l10n.adaptivePlayerLayoutSizeHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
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
        _choiceRow<PlayerFileInfoArrangement>(
          l10n.fileInfoLayout,
          profile.fileInfoArrangement,
          [
            (PlayerFileInfoArrangement.stacked, l10n.fileInfoStacked),
            (
              PlayerFileInfoArrangement.stackedFlipped,
              l10n.fileInfoStackedFlipped,
            ),
            (PlayerFileInfoArrangement.inline, l10n.fileInfoInline),
          ],
          (value) => _update(profile.copyWith(fileInfoArrangement: value)),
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
          _spacing(
            profile.actionSpacing,
            PlayerLayoutProfile.defaultActionSpacing,
          ),
          (value) => _update(profile.copyWith(actionSpacing: value)),
        ),
        _sliderRow(
          l10n.fileBadgeSize,
          profile.fileBadgeScale,
          0.6,
          1.5,
          18,
          _percent(profile.fileBadgeScale),
          (value) => _update(profile.copyWith(fileBadgeScale: value)),
        ),
        _toggleRow(
          l10n.formatBadge,
          profile.showFileTypeBadge,
          (value) => _update(profile.copyWith(showFileTypeBadge: value)),
        ),
        _toggleRow(
          l10n.rateBadge,
          profile.showRateBadge,
          (value) => _update(profile.copyWith(showRateBadge: value)),
        ),
        _toggleRow(
          l10n.playbackStatusBadge,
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
          _spacing(
            profile.controlsSpacing,
            PlayerLayoutProfile.defaultControlsSpacing,
          ),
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
            _spacing(profile.artworkTopSpacing),
            (value) => _update(profile.copyWith(artworkTopSpacing: value)),
          ),
        _sliderRow(
          'Above title',
          profile.titleTopSpacing,
          0,
          64,
          32,
          _spacing(profile.titleTopSpacing),
          (value) => _update(profile.copyWith(titleTopSpacing: value)),
        ),
        _sliderRow(
          'Above artist',
          profile.artistTopSpacing,
          0,
          64,
          32,
          _spacing(profile.artistTopSpacing),
          (value) => _update(profile.copyWith(artistTopSpacing: value)),
        ),
        _sliderRow(
          'Above album',
          profile.albumTopSpacing,
          0,
          64,
          32,
          _spacing(profile.albumTopSpacing),
          (value) => _update(profile.copyWith(albumTopSpacing: value)),
        ),
        _sliderRow(
          'Above quick actions',
          profile.actionsTopSpacing,
          0,
          64,
          32,
          _spacing(profile.actionsTopSpacing),
          (value) => _update(profile.copyWith(actionsTopSpacing: value)),
        ),
        _sliderRow(
          'Above progress',
          profile.progressTopSpacing,
          0,
          64,
          32,
          _spacing(profile.progressTopSpacing),
          (value) => _update(profile.copyWith(progressTopSpacing: value)),
        ),
        _sliderRow(
          'Above time',
          profile.timeTopSpacing,
          0,
          64,
          32,
          _spacing(profile.timeTopSpacing),
          (value) => _update(profile.copyWith(timeTopSpacing: value)),
        ),
        _sliderRow(
          'Above controls',
          profile.controlsTopSpacing,
          0,
          64,
          32,
          _spacing(profile.controlsTopSpacing),
          (value) => _update(profile.copyWith(controlsTopSpacing: value)),
        ),
        _sliderRow(
          'Bottom spacing',
          profile.bottomSpacing,
          0,
          64,
          32,
          _spacing(profile.bottomSpacing),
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
    return _PlayerLayoutSliderRow(
      label: label,
      value: value,
      min: min,
      max: max,
      divisions: divisions,
      display: display,
      active: activeSliderId == label,
      onChanged: onChanged,
      onInteractionStart: () => onSliderInteractionStart?.call(label),
      onInteractionEnd: () => onSliderInteractionEnd?.call(label),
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

  String _spacing(double value, [double baseline = 0]) {
    if (!profile.usesAdaptiveSizing) return '${value.round()} dp';
    final adjustment = value - baseline;
    return adjustment == 0 ? l10n.defaultLabel : _offsetLabel(adjustment);
  }

  static String _offsetLabel(double value) {
    if (value == 0) return '0 dp';
    return value > 0 ? '+${value.round()} dp' : '${value.round()} dp';
  }
}

class _PlayerLayoutSliderRow extends StatefulWidget {
  const _PlayerLayoutSliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.display,
    required this.active,
    required this.onChanged,
    required this.onInteractionStart,
    required this.onInteractionEnd,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String display;
  final bool active;
  final ValueChanged<double> onChanged;
  final VoidCallback onInteractionStart;
  final VoidCallback onInteractionEnd;

  @override
  State<_PlayerLayoutSliderRow> createState() => _PlayerLayoutSliderRowState();
}

class _PlayerLayoutSliderRowState extends State<_PlayerLayoutSliderRow> {
  final OverlayPortalController _portal = OverlayPortalController();
  final LayerLink _link = LayerLink();
  bool _portalShown = false;

  @override
  void initState() {
    super.initState();
    if (widget.active) _schedulePortalUpdate();
  }

  @override
  void didUpdateWidget(covariant _PlayerLayoutSliderRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active != oldWidget.active) _schedulePortalUpdate();
  }

  void _schedulePortalUpdate() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.active == _portalShown) return;
      _portalShown = widget.active;
      if (_portalShown) {
        _portal.show();
      } else {
        _portal.hide();
      }
    });
  }

  Widget _buildContent({required bool interactive}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.label,
                style: TextStyle(
                  fontFamily: 'GoogleSansFlex',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.75),
                ),
              ),
            ),
            Text(
              widget.display,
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
          key: interactive
              ? ValueKey('player_layout_slider_${widget.label}')
              : null,
          value: widget.value,
          min: widget.min,
          max: widget.max,
          divisions: widget.divisions,
          onChanged: interactive ? widget.onChanged : (_) {},
          onChangeStart: interactive
              ? (_) => widget.onInteractionStart()
              : null,
          onChangeEnd: interactive ? (_) => widget.onInteractionEnd() : null,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: CompositedTransformTarget(
        link: _link,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return OverlayPortal(
              controller: _portal,
              overlayChildBuilder: (context) {
                return CompositedTransformFollower(
                  link: _link,
                  showWhenUnlinked: false,
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      // The overlay fills the viewport; let only the row and
                      // its padding determine the highlight's painted bounds.
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Transform.translate(
                          offset: const Offset(-12, -12),
                          child: SizedBox(
                            width: constraints.maxWidth + 24,
                            child: DecoratedBox(
                              key: const ValueKey(
                                'player_layout_active_slider',
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1B1B1F),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.32),
                                    blurRadius: 18,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  12,
                                  12,
                                  8,
                                ),
                                child: _buildContent(interactive: false),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
              child: _buildContent(interactive: true),
            );
          },
        ),
      ),
    );
  }
}
