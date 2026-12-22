import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/library_source.dart';

/// Persisted library browsing source. Defaults to all music and survives app
/// restarts. Network server removal resets an invalid server selection.
class LibrarySourceNotifier extends Notifier<LibrarySource> {
  static const storageKey = 'library_source_selection';
  bool _restored = false;

  @override
  LibrarySource build() {
    if (!_restored) {
      unawaited(_restore());
    }
    return const AllMusic();
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final restored = LibrarySource.parse(prefs.getString(storageKey));
      if (!ref.mounted) return;
      _restored = true;
      if (restored != state) state = restored;
    } catch (_) {
      _restored = true;
      // Missing prefs must never block library browsing.
    }
  }

  Future<void> select(LibrarySource source) async {
    _restored = true;
    state = source;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(storageKey, source.storageValue);
    } catch (_) {
      // Selection still applies for this session.
    }
  }

  /// Clears a persisted selection if its server was removed.
  void handleServerRemoved(int serverId) {
    if (state is ServerSource &&
        (state as ServerSource).serverId == serverId) {
      unawaited(select(const AllMusic()));
    }
  }
}

final librarySourceProvider =
    NotifierProvider<LibrarySourceNotifier, LibrarySource>(
      LibrarySourceNotifier.new,
    );
