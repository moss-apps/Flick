import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flick/services/tv_listening_service.dart';

final tvListeningServiceProvider = Provider<TvListeningService>(
  (ref) => TvListeningService.instance,
);
