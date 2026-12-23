import 'dart:convert';
import 'dart:ui' show Size;

import 'package:flick/models/player_action_button.dart';
import 'package:flick/models/player_screen_mode.dart';

enum PlayerLayoutOrientation {
  portrait,
  landscape;

  static PlayerLayoutOrientation forSize(Size size) =>
      size.width > size.height ? landscape : portrait;
}

enum PlayerTextAlignment { left, center, right }

enum PlayerPaneSide { left, right }

/// Which part of the landscape player the lyrics replace.
enum PlayerLyricsPlacement { albumArt, songInfo }

enum PlayerTimeMode { elapsedTotal, elapsedRemaining }

enum PlayerDurationFormatMode { auto, compact, alwaysHours }

enum PlayerControlsAlignment { adaptive, left, center, right, spread }

/// Arrangement of the file format, rate and playback status in the player action row.
enum PlayerFileInfoArrangement { stacked, stackedFlipped, inline }

/// Customization for one player style in one orientation.
///
/// A profile is deliberately self-contained: the full player resolves the
/// active profile once and threads it through the metadata, quick-action,
/// timeline and transport widgets.
class PlayerLayoutProfile {
  static const defaultActionSpacing = 6.0;
  static const defaultControlsSpacing = 16.0;
  static const double _defaultLayoutScale = 0.85;
  static const int _currentSizingVersion = 4;

  final int sizingVersion;
  bool get usesAdaptiveSizing => sizingVersion >= 2;

  final bool showTitle;
  final bool showArtist;
  final bool showAlbum;
  final double titleScale;
  final double artistScale;
  final double albumScale;
  final PlayerTextAlignment titleAlignment;
  final PlayerTextAlignment artistAlignment;
  final PlayerTextAlignment albumAlignment;

  final double artworkScale;
  final double artworkVerticalOffset;
  final double immersiveFullViewScale;
  final double textVerticalOffset;
  final bool showFrame;
  final bool showFileInfo;
  final PlayerPaneSide artworkSide;
  final PlayerLyricsPlacement lyricsPlacement;

  final PlayerActionButton leftAction;
  final PlayerActionButton rightAction;
  final PlayerActionButton leftTopAction;
  final PlayerActionButton rightTopAction;
  final double actionIconScale;
  final double actionSpacing;
  final double fileBadgeScale;
  final bool showFileTypeBadge;
  final bool showRateBadge;
  final bool showQualityBadge;
  final PlayerFileInfoArrangement fileInfoArrangement;

  final double progressWidthScale;
  final double timeTextScale;
  final PlayerTimeMode timeMode;
  final PlayerDurationFormatMode durationFormat;

  final double sideButtonScale;
  final double playButtonScale;
  final double controlsSpacing;
  final PlayerControlsAlignment controlsAlignment;

  final double artworkTopSpacing;
  final double titleTopSpacing;
  final double artistTopSpacing;
  final double albumTopSpacing;
  final double actionsTopSpacing;
  final double progressTopSpacing;
  final double timeTopSpacing;
  final double controlsTopSpacing;
  final double bottomSpacing;

  const PlayerLayoutProfile({
    this.sizingVersion = 1,
    this.showTitle = true,
    this.showArtist = true,
    this.showAlbum = false,
    this.titleScale = 1.0,
    this.artistScale = 1.0,
    this.albumScale = 1.0,
    this.titleAlignment = PlayerTextAlignment.left,
    this.artistAlignment = PlayerTextAlignment.left,
    this.albumAlignment = PlayerTextAlignment.left,
    this.artworkScale = 1.0,
    this.artworkVerticalOffset = 0.0,
    this.immersiveFullViewScale = 1.0,
    this.textVerticalOffset = 0.0,
    this.showFrame = true,
    this.showFileInfo = true,
    this.artworkSide = PlayerPaneSide.left,
    this.lyricsPlacement = PlayerLyricsPlacement.albumArt,
    this.leftAction = PlayerActionButton.lyrics,
    this.rightAction = PlayerActionButton.favorites,
    this.leftTopAction = PlayerActionButton.none,
    this.rightTopAction = PlayerActionButton.none,
    this.actionIconScale = 1.0,
    this.actionSpacing = defaultActionSpacing,
    this.fileBadgeScale = 1.0,
    this.showFileTypeBadge = true,
    this.showRateBadge = true,
    this.showQualityBadge = true,
    this.fileInfoArrangement = PlayerFileInfoArrangement.stacked,
    this.progressWidthScale = 1.0,
    this.timeTextScale = 1.0,
    this.timeMode = PlayerTimeMode.elapsedTotal,
    this.durationFormat = PlayerDurationFormatMode.auto,
    this.sideButtonScale = 1.0,
    this.playButtonScale = 1.0,
    this.controlsSpacing = defaultControlsSpacing,
    this.controlsAlignment = PlayerControlsAlignment.adaptive,
    this.artworkTopSpacing = 0.0,
    this.titleTopSpacing = 0.0,
    this.artistTopSpacing = 0.0,
    this.albumTopSpacing = 0.0,
    this.actionsTopSpacing = 0.0,
    this.progressTopSpacing = 0.0,
    this.timeTopSpacing = 0.0,
    this.controlsTopSpacing = 0.0,
    this.bottomSpacing = 0.0,
  });

  /// Factory visibility and neutral adjustments for the selected layout.
  factory PlayerLayoutProfile.defaultsFor(PlayerScreenMode mode) {
    final alignment = mode == PlayerScreenMode.artworkCard
        ? PlayerTextAlignment.center
        : PlayerTextAlignment.left;
    return PlayerLayoutProfile(
      sizingVersion: _currentSizingVersion,
      showAlbum: mode == PlayerScreenMode.artworkCard,
      titleScale: _defaultLayoutScale,
      artistScale: _defaultLayoutScale,
      albumScale: _defaultLayoutScale,
      titleAlignment: alignment,
      artistAlignment: alignment,
      albumAlignment: alignment,
      artworkScale: _defaultLayoutScale,
      actionIconScale: _defaultLayoutScale,
      fileBadgeScale: _defaultLayoutScale,
      progressWidthScale: 1.0,
      timeTextScale: _defaultLayoutScale,
      sideButtonScale: _defaultLayoutScale,
      playButtonScale: _defaultLayoutScale,
      bottomSpacing: 10.0,
    );
  }

  /// Upgrade untouched layouts without reinterpreting any saved adjustments.
  PlayerLayoutProfile resolveDefaults(PlayerScreenMode mode) {
    final showAlbum = mode == PlayerScreenMode.artworkCard;
    if (sizingVersion == 1 &&
        this == PlayerLayoutProfile(showAlbum: showAlbum)) {
      return PlayerLayoutProfile.defaultsFor(mode);
    }
    if (sizingVersion == 2 &&
        this ==
            PlayerLayoutProfile(
              sizingVersion: 2,
              showAlbum: showAlbum,
              titleAlignment: PlayerTextAlignment.center,
              artistAlignment: PlayerTextAlignment.center,
              albumAlignment: PlayerTextAlignment.center,
            )) {
      return PlayerLayoutProfile.defaultsFor(mode);
    }
    if (sizingVersion == 3 &&
        this ==
            PlayerLayoutProfile(
              sizingVersion: 3,
              showAlbum: showAlbum,
              titleScale: _defaultLayoutScale,
              artistScale: _defaultLayoutScale,
              albumScale: _defaultLayoutScale,
              titleAlignment: PlayerTextAlignment.center,
              artistAlignment: PlayerTextAlignment.center,
              albumAlignment: PlayerTextAlignment.center,
              artworkScale: _defaultLayoutScale,
              actionIconScale: _defaultLayoutScale,
              fileBadgeScale: _defaultLayoutScale,
              progressWidthScale: _defaultLayoutScale,
              timeTextScale: _defaultLayoutScale,
              sideButtonScale: _defaultLayoutScale,
              playButtonScale: _defaultLayoutScale,
            )) {
      return PlayerLayoutProfile.defaultsFor(mode);
    }
    return this;
  }

  factory PlayerLayoutProfile.seed({
    required PlayerScreenMode mode,
    required PlayerLayoutOrientation orientation,
    required double artworkCardArtworkScale,
    required double artworkCardTextScale,
    required double artworkCardVerticalOffset,
    required double artworkCardArtworkOffset,
    required bool artworkCardShowTitle,
    required bool artworkCardShowArtist,
    required bool artworkCardShowAlbum,
    required bool artworkCardShowFileInfo,
    required bool artworkCardShowFrame,
    required double immersiveTextScale,
    required double immersiveVerticalOffset,
    required double immersiveFullViewScale,
    required bool immersiveShowTitle,
    required bool immersiveShowArtist,
    required bool immersiveShowFileInfo,
    required String leftActionButton,
    required String rightActionButton,
    required String leftTopActionButton,
    required String rightTopActionButton,
  }) {
    final isArtwork = mode == PlayerScreenMode.artworkCard;
    final textScale = isArtwork ? artworkCardTextScale : immersiveTextScale;
    const alignment = PlayerTextAlignment.left;
    return PlayerLayoutProfile(
      showTitle: isArtwork ? artworkCardShowTitle : immersiveShowTitle,
      showArtist: isArtwork ? artworkCardShowArtist : immersiveShowArtist,
      showAlbum: isArtwork ? artworkCardShowAlbum : false,
      titleScale: textScale,
      artistScale: textScale,
      albumScale: textScale,
      titleAlignment: alignment,
      artistAlignment: alignment,
      albumAlignment: alignment,
      artworkScale: isArtwork ? artworkCardArtworkScale : 1.0,
      artworkVerticalOffset: isArtwork ? artworkCardArtworkOffset : 0.0,
      immersiveFullViewScale: isArtwork ? 1.0 : immersiveFullViewScale,
      textVerticalOffset: isArtwork
          ? artworkCardVerticalOffset
          : immersiveVerticalOffset,
      showFrame: isArtwork ? artworkCardShowFrame : true,
      showFileInfo: isArtwork ? artworkCardShowFileInfo : immersiveShowFileInfo,
      leftAction: PlayerActionButtonX.fromStorageValue(leftActionButton),
      rightAction: PlayerActionButtonX.fromStorageValue(rightActionButton),
      leftTopAction: PlayerActionButtonX.fromStorageValue(leftTopActionButton),
      rightTopAction: PlayerActionButtonX.fromStorageValue(
        rightTopActionButton,
      ),
    );
  }

  static String keyFor(
    PlayerScreenMode mode,
    PlayerLayoutOrientation orientation,
  ) => '${mode.storageValue}_${orientation.name}';

  PlayerLayoutProfile copyWith({
    bool? showTitle,
    bool? showArtist,
    bool? showAlbum,
    double? titleScale,
    double? artistScale,
    double? albumScale,
    PlayerTextAlignment? titleAlignment,
    PlayerTextAlignment? artistAlignment,
    PlayerTextAlignment? albumAlignment,
    double? artworkScale,
    double? artworkVerticalOffset,
    double? immersiveFullViewScale,
    double? textVerticalOffset,
    bool? showFrame,
    bool? showFileInfo,
    PlayerPaneSide? artworkSide,
    PlayerLyricsPlacement? lyricsPlacement,
    PlayerActionButton? leftAction,
    PlayerActionButton? rightAction,
    PlayerActionButton? leftTopAction,
    PlayerActionButton? rightTopAction,
    double? actionIconScale,
    double? actionSpacing,
    double? fileBadgeScale,
    bool? showFileTypeBadge,
    bool? showRateBadge,
    bool? showQualityBadge,
    PlayerFileInfoArrangement? fileInfoArrangement,
    double? progressWidthScale,
    double? timeTextScale,
    PlayerTimeMode? timeMode,
    PlayerDurationFormatMode? durationFormat,
    double? sideButtonScale,
    double? playButtonScale,
    double? controlsSpacing,
    PlayerControlsAlignment? controlsAlignment,
    double? artworkTopSpacing,
    double? titleTopSpacing,
    double? artistTopSpacing,
    double? albumTopSpacing,
    double? actionsTopSpacing,
    double? progressTopSpacing,
    double? timeTopSpacing,
    double? controlsTopSpacing,
    double? bottomSpacing,
  }) {
    return PlayerLayoutProfile.fromJson({
      ...toJson(),
      'showTitle': ?showTitle,
      'showArtist': ?showArtist,
      'showAlbum': ?showAlbum,
      'titleScale': ?titleScale,
      'artistScale': ?artistScale,
      'albumScale': ?albumScale,
      'titleAlignment': ?titleAlignment?.name,
      'artistAlignment': ?artistAlignment?.name,
      'albumAlignment': ?albumAlignment?.name,
      'artworkScale': ?artworkScale,
      'artworkVerticalOffset': ?artworkVerticalOffset,
      'immersiveFullViewScale': ?immersiveFullViewScale,
      'textVerticalOffset': ?textVerticalOffset,
      'showFrame': ?showFrame,
      'showFileInfo': ?showFileInfo,
      'artworkSide': ?artworkSide?.name,
      'lyricsPlacement': ?lyricsPlacement?.name,
      'leftAction': ?leftAction?.storageValue,
      'rightAction': ?rightAction?.storageValue,
      'leftTopAction': ?leftTopAction?.storageValue,
      'rightTopAction': ?rightTopAction?.storageValue,
      'actionIconScale': ?actionIconScale,
      'actionSpacing': ?actionSpacing,
      'fileBadgeScale': ?fileBadgeScale,
      'showFileTypeBadge': ?showFileTypeBadge,
      'showRateBadge': ?showRateBadge,
      'showQualityBadge': ?showQualityBadge,
      'fileInfoArrangement': ?fileInfoArrangement?.name,
      'progressWidthScale': ?progressWidthScale,
      'timeTextScale': ?timeTextScale,
      'timeMode': ?timeMode?.name,
      'durationFormat': ?durationFormat?.name,
      'sideButtonScale': ?sideButtonScale,
      'playButtonScale': ?playButtonScale,
      'controlsSpacing': ?controlsSpacing,
      'controlsAlignment': ?controlsAlignment?.name,
      'artworkTopSpacing': ?artworkTopSpacing,
      'titleTopSpacing': ?titleTopSpacing,
      'artistTopSpacing': ?artistTopSpacing,
      'albumTopSpacing': ?albumTopSpacing,
      'actionsTopSpacing': ?actionsTopSpacing,
      'progressTopSpacing': ?progressTopSpacing,
      'timeTopSpacing': ?timeTopSpacing,
      'controlsTopSpacing': ?controlsTopSpacing,
      'bottomSpacing': ?bottomSpacing,
    });
  }

  Map<String, Object> toJson() => {
    'sizingVersion': sizingVersion,
    'showTitle': showTitle,
    'showArtist': showArtist,
    'showAlbum': showAlbum,
    'titleScale': titleScale,
    'artistScale': artistScale,
    'albumScale': albumScale,
    'titleAlignment': titleAlignment.name,
    'artistAlignment': artistAlignment.name,
    'albumAlignment': albumAlignment.name,
    'artworkScale': artworkScale,
    'artworkVerticalOffset': artworkVerticalOffset,
    'immersiveFullViewScale': immersiveFullViewScale,
    'textVerticalOffset': textVerticalOffset,
    'showFrame': showFrame,
    'showFileInfo': showFileInfo,
    'artworkSide': artworkSide.name,
    'lyricsPlacement': lyricsPlacement.name,
    'leftAction': leftAction.storageValue,
    'rightAction': rightAction.storageValue,
    'leftTopAction': leftTopAction.storageValue,
    'rightTopAction': rightTopAction.storageValue,
    'actionIconScale': actionIconScale,
    'actionSpacing': actionSpacing,
    'fileBadgeScale': fileBadgeScale,
    'showFileTypeBadge': showFileTypeBadge,
    'showRateBadge': showRateBadge,
    'showQualityBadge': showQualityBadge,
    'fileInfoArrangement': fileInfoArrangement.name,
    'progressWidthScale': progressWidthScale,
    'timeTextScale': timeTextScale,
    'timeMode': timeMode.name,
    'durationFormat': durationFormat.name,
    'sideButtonScale': sideButtonScale,
    'playButtonScale': playButtonScale,
    'controlsSpacing': controlsSpacing,
    'controlsAlignment': controlsAlignment.name,
    'artworkTopSpacing': artworkTopSpacing,
    'titleTopSpacing': titleTopSpacing,
    'artistTopSpacing': artistTopSpacing,
    'albumTopSpacing': albumTopSpacing,
    'actionsTopSpacing': actionsTopSpacing,
    'progressTopSpacing': progressTopSpacing,
    'timeTopSpacing': timeTopSpacing,
    'controlsTopSpacing': controlsTopSpacing,
    'bottomSpacing': bottomSpacing,
  };

  factory PlayerLayoutProfile.fromJson(Map<String, dynamic> json) {
    double number(String key, double fallback, double min, double max) {
      final value = json[key];
      if (value is num && value.isFinite) {
        return value.toDouble().clamp(min, max).toDouble();
      }
      return fallback;
    }

    bool flag(String key, bool fallback) {
      final value = json[key];
      return value is bool ? value : fallback;
    }

    T choice<T extends Enum>(String key, List<T> values, T fallback) {
      final value = json[key];
      for (final candidate in values) {
        if (candidate.name == value) return candidate;
      }
      return fallback;
    }

    final alignment = choice(
      'textAlignment',
      PlayerTextAlignment.values,
      PlayerTextAlignment.left,
    );
    PlayerActionButton storedAction(String key, PlayerActionButton fallback) {
      final value = json[key];
      if (value is! String) return fallback;
      return PlayerActionButton.values.firstWhere(
        (action) => action.storageValue == value,
        orElse: () => fallback,
      );
    }

    return PlayerLayoutProfile(
      sizingVersion: switch (json['sizingVersion']) {
        2 => 2,
        3 => 3,
        4 => _currentSizingVersion,
        _ => 1,
      },
      showTitle: flag('showTitle', true),
      showArtist: flag('showArtist', true),
      showAlbum: flag('showAlbum', false),
      titleScale: number('titleScale', 1.0, 0.5, 1.75),
      artistScale: number('artistScale', 1.0, 0.5, 1.75),
      albumScale: number('albumScale', 1.0, 0.5, 1.75),
      titleAlignment: choice(
        'titleAlignment',
        PlayerTextAlignment.values,
        alignment,
      ),
      artistAlignment: choice(
        'artistAlignment',
        PlayerTextAlignment.values,
        alignment,
      ),
      albumAlignment: choice(
        'albumAlignment',
        PlayerTextAlignment.values,
        alignment,
      ),
      artworkScale: number('artworkScale', 1.0, 0.5, 1.5),
      artworkVerticalOffset: number('artworkVerticalOffset', 0.0, -96.0, 96.0),
      immersiveFullViewScale: number('immersiveFullViewScale', 1.0, 0.6, 1.5),
      textVerticalOffset: number('textVerticalOffset', 0.0, -80.0, 80.0),
      showFrame: flag('showFrame', true),
      showFileInfo: flag('showFileInfo', true),
      artworkSide: choice(
        'artworkSide',
        PlayerPaneSide.values,
        PlayerPaneSide.left,
      ),
      lyricsPlacement: choice(
        'lyricsPlacement',
        PlayerLyricsPlacement.values,
        PlayerLyricsPlacement.albumArt,
      ),
      leftAction: storedAction('leftAction', PlayerActionButton.lyrics),
      rightAction: storedAction('rightAction', PlayerActionButton.favorites),
      leftTopAction: storedAction('leftTopAction', PlayerActionButton.none),
      rightTopAction: storedAction('rightTopAction', PlayerActionButton.none),
      actionIconScale: number('actionIconScale', 1.0, 0.6, 1.5),
      actionSpacing: number('actionSpacing', defaultActionSpacing, 0.0, 24.0),
      fileBadgeScale: number('fileBadgeScale', 1.0, 0.6, 1.5),
      showFileTypeBadge: flag('showFileTypeBadge', true),
      showRateBadge: flag('showRateBadge', true),
      showQualityBadge: flag('showQualityBadge', true),
      fileInfoArrangement: choice(
        'fileInfoArrangement',
        PlayerFileInfoArrangement.values,
        PlayerFileInfoArrangement.stacked,
      ),
      progressWidthScale: number('progressWidthScale', 1.0, 0.35, 1.0),
      timeTextScale: number('timeTextScale', 1.0, 0.6, 1.8),
      timeMode: choice(
        'timeMode',
        PlayerTimeMode.values,
        PlayerTimeMode.elapsedTotal,
      ),
      durationFormat: choice(
        'durationFormat',
        PlayerDurationFormatMode.values,
        PlayerDurationFormatMode.auto,
      ),
      sideButtonScale: number('sideButtonScale', 1.0, 0.6, 1.4),
      playButtonScale: number('playButtonScale', 1.0, 0.6, 1.4),
      controlsSpacing: number(
        'controlsSpacing',
        defaultControlsSpacing,
        0.0,
        40.0,
      ),
      controlsAlignment: choice(
        'controlsAlignment',
        PlayerControlsAlignment.values,
        PlayerControlsAlignment.adaptive,
      ),
      artworkTopSpacing: number('artworkTopSpacing', 0.0, 0.0, 64.0),
      titleTopSpacing: number('titleTopSpacing', 0.0, 0.0, 64.0),
      artistTopSpacing: number('artistTopSpacing', 0.0, 0.0, 64.0),
      albumTopSpacing: number('albumTopSpacing', 0.0, 0.0, 64.0),
      actionsTopSpacing: number('actionsTopSpacing', 0.0, 0.0, 64.0),
      progressTopSpacing: number('progressTopSpacing', 0.0, 0.0, 64.0),
      timeTopSpacing: number('timeTopSpacing', 0.0, 0.0, 64.0),
      controlsTopSpacing: number('controlsTopSpacing', 0.0, 0.0, 64.0),
      bottomSpacing: number('bottomSpacing', 0.0, 0.0, 64.0),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PlayerLayoutProfile &&
      jsonEncode(toJson()) == jsonEncode(other.toJson());

  @override
  int get hashCode => jsonEncode(toJson()).hashCode;
}
