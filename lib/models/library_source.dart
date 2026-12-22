import 'dart:convert';

/// A source boundary for library browsing and search. Playback queues and
/// playlists intentionally do not use this boundary.
sealed class LibrarySource {
  const LibrarySource();

  String get storageValue;

  static LibrarySource parse(String? raw) {
    if (raw == null || raw.isEmpty || raw == 'all') return const AllMusic();
    if (raw == 'device') return const OnDevice();
    if (raw == 'downloaded') return const Downloaded();
    if (raw.startsWith('server:')) {
      final id = int.tryParse(raw.substring('server:'.length));
      if (id != null) return ServerSource(id);
    }
    return const AllMusic();
  }

  Map<String, Object?> toJson() => {'value': storageValue};

  static LibrarySource fromJson(Object? raw) {
    if (raw is String) return parse(raw);
    if (raw is Map && raw['value'] is String) {
      return parse(raw['value'] as String);
    }
    return const AllMusic();
  }

  String get id => storageValue;
}

final class AllMusic extends LibrarySource {
  const AllMusic();

  @override
  String get storageValue => 'all';

  @override
  bool operator ==(Object other) => other is AllMusic;

  @override
  int get hashCode => 0;
}

final class OnDevice extends LibrarySource {
  const OnDevice();

  @override
  String get storageValue => 'device';

  @override
  bool operator ==(Object other) => other is OnDevice;

  @override
  int get hashCode => 1;
}

final class ServerSource extends LibrarySource {
  const ServerSource(this.serverId);

  final int serverId;

  @override
  String get storageValue => 'server:$serverId';

  @override
  bool operator ==(Object other) =>
      other is ServerSource && other.serverId == serverId;

  @override
  int get hashCode => Object.hash('server', serverId);
}

/// Placeholder for permanent offline downloads (activated in Phase 4b).
final class Downloaded extends LibrarySource {
  const Downloaded();

  @override
  String get storageValue => 'downloaded';

  @override
  bool operator ==(Object other) => other is Downloaded;

  @override
  int get hashCode => 2;
}

String librarySourceDebugString(LibrarySource source) =>
    const JsonEncoder().convert(source.toJson());
