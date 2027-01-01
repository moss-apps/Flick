import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:flick/services/autoeq/opra_parser.dart';
import 'package:flick/services/autoeq_catalog_service.dart';

/// Parsed OPRA snapshot. Entries have already passed strict AutoEq validation.
class OpraCatalog {
  const OpraCatalog(this.entries, {this.rejected = 0});

  final List<AutoEqEntry> entries;
  final int rejected;
}

/// OPRA (Open Profiles for Revealing Audio) online provider.
///
/// The full JSONL database is fetched only after an explicit online search,
/// cached with ETag/expiry, and parsed with the same strict filter validation
/// as AutoEQ. Unsupported or out-of-range profiles are rejected, never clamped.
class OpraSource {
  OpraSource({
    http.Client? client,
    Directory? cacheDirectory,
    DateTime Function()? now,
    Set<String> authors = const {'oratory1990'},
  }) : _client = client ?? http.Client(),
       _cacheDirectoryOverride = cacheDirectory,
       _now = now ?? DateTime.now,
       _authors = authors;

  static const endpoint = 'https://opra.roonlabs.net/database_v1.jsonl';
  static const maxDownloadBytes = 32 * 1024 * 1024;
  static const cacheMaxAge = Duration(days: 7);

  final http.Client _client;
  final Directory? _cacheDirectoryOverride;
  final DateTime Function() _now;
  final Set<String> _authors;

  OpraCatalog? _catalog;
  Map<String, List<AutoEqEntry>>? _index;
  Future<OpraCatalog>? _loading;

  static final _separators = RegExp(r'[^\p{L}\p{N}+]', unicode: true);
  static String _norm(String s) => s.toLowerCase().replaceAll(_separators, '');

  Future<List<AutoEqEntry>> search(
    String query, {
    String? brand,
    int limit = 40,
  }) async {
    final q = query.trim();
    if (q.isEmpty || limit <= 0) return const [];
    final catalog = await _loadCatalog();
    final index = _index ??= _buildIndex(catalog.entries);
    final brandText = brand?.trim() ?? '';

    final qNorm = _norm(q);
    final brandNorm = _norm(brandText);
    final combined = [brandText, q].where((s) => s.isNotEmpty).join(' ');
    final candidates = <String>{
      _norm(combined),
      qNorm,
      if (brandNorm.isNotEmpty &&
          !qNorm.startsWith(brandNorm) &&
          brandNorm.length < qNorm.length)
        '$brandNorm${qNorm.substring(brandNorm.length)}',
      if (brandNorm.isNotEmpty && !qNorm.startsWith(brandNorm))
        '$brandNorm$qNorm',
    }..removeWhere((value) => value.isEmpty);

    final matched = <String>{};
    for (final candidate in candidates) {
      for (final entry in index[candidate] ?? const <AutoEqEntry>[]) {
        matched.add(entry.id);
      }
    }

    var results = catalog.entries
        .where((entry) => matched.contains(entry.id))
        .toList(growable: false);

    if (results.isEmpty) {
      // A partial query can still surface exact-model candidates for the user
      // to pick from. Never choose one automatically.
      final tokens = q
          .split(RegExp(r'\s+'))
          .map(_norm)
          .where((token) => token.isNotEmpty)
          .toList();
      results = catalog.entries
          .where((entry) {
            if (brandNorm.isNotEmpty && _norm(entry.brand) != brandNorm) {
              return false;
            }
            final nameNorm = _norm(entry.displayName);
            if (tokens.isEmpty) return false;
            return tokens.every(nameNorm.contains);
          })
          .toList(growable: false);
    }

    results = [...results]
      ..sort((a, b) {
        final name = a.displayName.toLowerCase().compareTo(
          b.displayName.toLowerCase(),
        );
        if (name != 0) return name;
        final target = (a.target ?? '').toLowerCase().compareTo(
          (b.target ?? '').toLowerCase(),
        );
        return target != 0 ? target : a.id.compareTo(b.id);
      });
    return List.unmodifiable(results.take(limit));
  }

  Future<OpraCatalog> _loadCatalog() {
    final cached = _catalog;
    if (cached != null) return Future.value(cached);
    final pending = _loading;
    if (pending != null) return pending;
    final future = _loadCatalogInternal().whenComplete(() => _loading = null);
    _loading = future;
    return future;
  }

  Future<OpraCatalog> _loadCatalogInternal() async {
    final root = await _cacheRoot();
    final cacheFile = root == null
        ? null
        : File(p.join(root.path, 'database_v1.jsonl'));
    final metaFile = root == null ? null : File(p.join(root.path, 'meta.json'));

    Uint8List? cachedBytes;
    Map<String, dynamic>? meta;
    if (cacheFile != null && await cacheFile.exists()) {
      try {
        cachedBytes = await cacheFile.readAsBytes();
        if (cachedBytes.isEmpty || cachedBytes.length > maxDownloadBytes) {
          cachedBytes = null;
        }
      } catch (_) {
        cachedBytes = null;
      }
    }
    if (metaFile != null && await metaFile.exists()) {
      try {
        final raw = jsonDecode(await metaFile.readAsString());
        if (raw is Map) meta = raw.cast<String, dynamic>();
      } catch (_) {
        meta = null;
      }
    }

    final fetchedAt = DateTime.tryParse((meta?['fetchedAt'] as String?) ?? '');
    final fresh =
        fetchedAt != null &&
        _now().difference(fetchedAt) >= Duration.zero &&
        _now().difference(fetchedAt) < cacheMaxAge;

    if (cachedBytes != null && fresh) {
      try {
        return _catalog = parseCatalogBytes(cachedBytes, authors: _authors);
      } catch (_) {
        // Corrupt cache — refresh below.
      }
    }

    try {
      final refreshed = await _refresh(
        cachedBytes: cachedBytes,
        etag: meta?['etag'] as String?,
        cacheFile: cacheFile,
        metaFile: metaFile,
      );
      return _catalog = parseCatalogBytes(refreshed.bytes, authors: _authors);
    } catch (_) {
      if (cachedBytes != null) {
        try {
          // Offline fallback: stale but validated data is better than no
          // OPRA results, while still failing if the cache is corrupt.
          return _catalog = parseCatalogBytes(cachedBytes, authors: _authors);
        } catch (_) {
          // Fall through to the network error.
        }
      }
      rethrow;
    }
  }

  Future<_RefreshedBytes> _refresh({
    required Uint8List? cachedBytes,
    required String? etag,
    required File? cacheFile,
    required File? metaFile,
  }) async {
    final uri = Uri.parse(endpoint);
    final request = http.Request('GET', uri);
    if (cachedBytes != null && etag != null && etag.isNotEmpty) {
      request.headers['If-None-Match'] = etag;
    }
    final response = await _client
        .send(request)
        .timeout(const Duration(seconds: 20));
    if (response.statusCode == 304 && cachedBytes != null) {
      await _writeMeta(metaFile, {
        'fetchedAt': _now().toUtc().toIso8601String(),
        'etag': etag,
      });
      return _RefreshedBytes(cachedBytes);
    }
    if (response.statusCode != 200) {
      throw HttpException(
        'OPRA database request failed: ${response.statusCode}',
      );
    }
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response.stream.timeout(
      const Duration(seconds: 20),
    )) {
      if (builder.length + chunk.length > maxDownloadBytes) {
        throw const FormatException('OPRA database exceeds size limit');
      }
      builder.add(chunk);
    }
    final bytes = builder.takeBytes();
    if (bytes.isEmpty) {
      throw const FormatException('Empty OPRA database');
    }
    if (cacheFile != null) {
      try {
        await cacheFile.parent.create(recursive: true);
        final temp = File('${cacheFile.path}.tmp');
        await temp.writeAsBytes(bytes, flush: true);
        await temp.rename(cacheFile.path);
      } catch (_) {
        // Cache is best effort; the parsed response is still usable.
      }
    }
    final meta = <String, dynamic>{
      'fetchedAt': _now().toUtc().toIso8601String(),
    };
    final newEtag = response.headers['etag'];
    if (newEtag != null) meta['etag'] = newEtag;
    await _writeMeta(metaFile, meta);
    return _RefreshedBytes(bytes);
  }

  Future<void> _writeMeta(File? metaFile, Map<String, dynamic> meta) async {
    if (metaFile == null) return;
    try {
      await metaFile.parent.create(recursive: true);
      await metaFile.writeAsString(jsonEncode(meta), flush: true);
    } catch (_) {
      // Best effort.
    }
  }

  Future<Directory?> _cacheRoot() async {
    Directory? base = _cacheDirectoryOverride;
    if (base == null) {
      try {
        base = await getApplicationCacheDirectory();
      } catch (_) {
        return null;
      }
    }
    try {
      final root = Directory(p.join(base.path, 'autoeq', 'opra'));
      await root.create(recursive: true);
      return root;
    } catch (_) {
      return null;
    }
  }

  /// Parse an OPRA `database_v1.jsonl` snapshot. Deterministic and reusable by
  /// the offline catalog generator.
  static OpraCatalog parseCatalogBytes(
    Uint8List bytes, {
    Set<String> authors = const {'oratory1990'},
  }) {
    final parsed = parseOpraCatalogBytes(bytes, authors: authors);
    return OpraCatalog(
      List.unmodifiable(
        parsed.entries.map((entry) => AutoEqEntry.fromJson(entry)),
      ),
      rejected: parsed.rejected,
    );
  }

  static Map<String, List<AutoEqEntry>> _buildIndex(List<AutoEqEntry> entries) {
    final index = <String, List<AutoEqEntry>>{};
    for (final entry in entries) {
      final keys = <String>{
        _norm(entry.displayName),
        _norm('${entry.brand}${entry.model}'),
      };
      for (final key in keys) {
        if (key.isEmpty) continue;
        index.putIfAbsent(key, () => []).add(entry);
      }
    }
    return index;
  }
}

class _RefreshedBytes {
  const _RefreshedBytes(this.bytes);
  final Uint8List bytes;
}
