import 'package:flick/models/player_layout_profile.dart';

String formatDurationWithMode(
  Duration duration,
  PlayerDurationFormatMode mode,
) {
  String twoDigits(int n) => n.toString().padLeft(2, '0');
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  final seconds = twoDigits(duration.inSeconds.remainder(60));
  switch (mode) {
    case PlayerDurationFormatMode.compact:
      if (hours > 0) return '$hours:${twoDigits(minutes)}:$seconds';
      return '$minutes:$seconds';
    case PlayerDurationFormatMode.alwaysHours:
      final mm = twoDigits(minutes);
      return '$hours:$mm:$seconds';
    case PlayerDurationFormatMode.auto:
      return formatDuration(duration);
  }
}

String formatDuration(Duration duration) {
  String twoDigits(int n) => n.toString().padLeft(2, '0');
  final hours = duration.inHours;
  final minutes = twoDigits(duration.inMinutes.remainder(60));
  final seconds = twoDigits(duration.inSeconds.remainder(60));
  if (hours > 0) {
    return '$hours:$minutes:$seconds';
  }
  return '$minutes:$seconds';
}
