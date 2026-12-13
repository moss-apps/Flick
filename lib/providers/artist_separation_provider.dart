import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flick/services/artist_name_parser.dart';
import 'package:flick/services/artist_separation_preferences_service.dart';
import 'package:flick/services/car/car_bridge.dart';

final artistSeparationPreferencesServiceProvider =
    Provider<ArtistSeparationPreferencesService>((ref) {
      return ArtistSeparationPreferencesService();
    });

class ArtistSeparationNotifier extends Notifier<ArtistSeparationSettings> {
  @override
  ArtistSeparationSettings build() => ArtistNameParser.settings;

  Future<void> setEnabled(bool value) async {
    await _apply(state.copyWith(enabled: value));
  }

  Future<void> setSeparator(ArtistSeparator separator, bool enabled) async {
    final separators = {...state.separators};
    if (enabled) {
      separators.add(separator);
    } else {
      separators.remove(separator);
    }
    await _apply(state.copyWith(separators: separators));
  }

  Future<void> addCustomSeparator(String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty ||
        state.customSeparators.any(
          (separator) => separator.toLowerCase() == trimmed.toLowerCase(),
        )) {
      return;
    }
    await _apply(
      state.copyWith(customSeparators: [...state.customSeparators, trimmed]),
    );
  }

  Future<void> removeCustomSeparator(String value) async {
    await _apply(
      state.copyWith(
        customSeparators: state.customSeparators
            .where((separator) => separator != value)
            .toList(),
      ),
    );
  }

  Future<void> addException(String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    final exists = state.exceptions.any(
      (exception) => exception.toLowerCase() == trimmed.toLowerCase(),
    );
    if (exists) return;
    await _apply(state.copyWith(exceptions: [...state.exceptions, trimmed]));
  }

  Future<void> removeException(String value) async {
    await _apply(
      state.copyWith(
        exceptions: state.exceptions
            .where((exception) => exception != value)
            .toList(),
      ),
    );
  }

  Future<void> reset() => _apply(ArtistSeparationSettings.defaults);

  Future<void> _apply(ArtistSeparationSettings settings) async {
    if (settings == state) return;
    ArtistNameParser.configure(settings);
    CarBridge.instance.notifyLibraryChanged();
    state = settings;
    await ref.read(artistSeparationPreferencesServiceProvider).save(settings);
  }
}

final artistSeparationSettingsProvider =
    NotifierProvider<ArtistSeparationNotifier, ArtistSeparationSettings>(
      ArtistSeparationNotifier.new,
    );
