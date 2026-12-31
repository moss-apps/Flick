import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:flick/services/autoeq/frequency_curve.dart';

class SquiglinkSite {
  const SquiglinkSite({
    required this.username,
    required this.name,
    required this.urlType,
    required this.dbs,
  });

  final String username;
  final String name;
  final String urlType;
  final List<SquiglinkDatabase> dbs;

  String get baseUrl => urlType == 'labFolder'
      ? 'https://squig.link/lab/$username'
      : 'https://$username.squig.link';
}

class SquiglinkDatabase {
  const SquiglinkDatabase({
    required this.site,
    required this.type,
    required this.folder,
  });

  final SquiglinkSite site;
  final String type;
  final String folder;

  String get dataBase {
    final normalizedFolder = folder.startsWith('/') ? folder : '/$folder';
    final withSlash = normalizedFolder.endsWith('/')
        ? normalizedFolder
        : '$normalizedFolder/';
    return '${site.baseUrl}$withSlash';
  }

  String get phoneBookUrl => '${dataBase}data/phone_book.json';
}

class SquiglinkMeasurement {
  const SquiglinkMeasurement({
    required this.id,
    required this.siteName,
    required this.username,
    required this.databaseType,
    required this.baseUrl,
    required this.dataBase,
    required this.file,
    required this.brand,
    required this.model,
    required this.displayName,
    this.variant = '',
  });

  final String id;
  final String siteName;
  final String username;
  final String databaseType;
  final String baseUrl;
  final String dataBase;
  final String file;
  final String brand;
  final String model;
  final String displayName;
  final String variant;

  String get sourceUrl => baseUrl;
}

class SquiglinkMeasurementData {
  const SquiglinkMeasurementData({
    required this.measurement,
    required this.curve,
    required this.channelCount,
    required this.sourceUrls,
  });

  final SquiglinkMeasurement measurement;
  final MeasurementCurve curve;
  final int channelCount;
  final List<String> sourceUrls;
}

/// Opt-in Squiglink provider. It only browses the public phone books and loads
/// raw measurements on demand; no raw measurement curve is bundled in the APK.
class SquiglinkSource {
  SquiglinkSource({
    http.Client? client,
    Directory? cacheDirectory,
    DateTime Function()? now,
    Set<String>? curatedUsernames,
  }) : _client = client ?? http.Client(),
       _cacheDirectoryOverride = cacheDirectory,
       _now = now ?? DateTime.now,
       _curatedUsernames = curatedUsernames ?? defaultCuratedUsernames;

  static const sitesUrl = 'https://squig.link/squigsites.json';
  static const defaultCuratedUsernames = <String>{
    'achoreviews',
    'crinacle',
    'oratory1990',
    'rtings',
    'super-review',
    'superreview',
    'jaytiss',
    'tonedeafmonk',
    'squiglink',
  };

  final http.Client _client;
  final Directory? _cacheDirectoryOverride;
  final DateTime Function() _now;
  final Set<String> _curatedUsernames;

  final _sitesMemory = <SquiglinkSite>[];
  final _phoneBookMemory = <String, List<SquiglinkMeasurement>>{};
  final _measurementMemory = <String, SquiglinkMeasurementData>{};

  static final _separators = RegExp(r'[^\p{L}\p{N}+]', unicode: true);
  static String _norm(String s) => s.toLowerCase().replaceAll(_separators, '');

  Future<List<SquiglinkSite>> loadSites() async {
    if (_sitesMemory.isNotEmpty) return List.unmodifiable(_sitesMemory);
    final text = await _getCachedText(
      sitesUrl,
      key: 'squigsites.json',
      ttl: const Duration(days: 7),
    );
    final decoded = jsonDecode(text);
    if (decoded is! List) {
      throw const FormatException('Invalid squigsites.json');
    }
    final sites = <SquiglinkSite>[];
    for (final raw in decoded) {
      if (raw is! Map) continue;
      final username = (raw['username'] as String?)?.trim() ?? '';
      if (username.isEmpty) continue;
      final name = (raw['name'] as String?)?.trim() ?? username;
      final urlType = (raw['urlType'] as String?) ?? 'subdomain';
      final dbsRaw = raw['dbs'];
      if (dbsRaw is! List) continue;
      // Create the site first, then attach databases (site holds the base URL).
      final site = SquiglinkSite(
        username: username,
        name: name,
        urlType: urlType,
        dbs: const [],
      );
      final dbs = <SquiglinkDatabase>[];
      for (final dbRaw in dbsRaw) {
        if (dbRaw is! Map) continue;
        final type = (dbRaw['type'] as String?)?.trim() ?? 'Other';
        final folder = (dbRaw['folder'] as String?)?.trim() ?? '/';
        dbs.add(SquiglinkDatabase(site: site, type: type, folder: folder));
      }
      if (dbs.isEmpty) continue;
      sites.add(
        SquiglinkSite(
          username: username,
          name: name,
          urlType: urlType,
          dbs: List.unmodifiable(dbs),
        ),
      );
    }
    if (sites.isEmpty) {
      throw const FormatException('No Squiglink sites');
    }
    _sitesMemory
      ..clear()
      ..addAll(sites);
    return List.unmodifiable(sites);
  }

  /// Search public phone books for measurements matching [query]. Only a small
  /// curated set of sites is queried by default; callers can pass explicit
  /// [usernames]. Site/database failures are isolated and never fail the whole
  /// search.
  Future<List<SquiglinkMeasurement>> searchMeasurements(
    String query, {
    Set<String>? usernames,
    int maxDatabases = 8,
    int limit = 30,
  }) async {
    final q = query.trim();
    if (q.isEmpty || limit <= 0) return const [];
    final qNorm = _norm(q);
    final tokens = q
        .split(RegExp(r'\s+'))
        .map(_norm)
        .where((t) => t.isNotEmpty)
        .toList();
    if (qNorm.isEmpty) return const [];

    final sites = await loadSites();
    final wanted = usernames ?? _curatedUsernames;
    var selected = sites.where((site) => wanted.contains(site.username));
    if (!selected.any((_) => true)) {
      selected = sites;
    }
    final databases = <SquiglinkDatabase>[];
    for (final site in selected) {
      for (final db in site.dbs) {
        if (databases.length >= maxDatabases) break;
        databases.add(db);
      }
      if (databases.length >= maxDatabases) break;
    }
    if (databases.isEmpty) return const [];

    final loaded = await Future.wait(
      databases.map((db) async {
        try {
          return await _loadPhoneBook(db);
        } catch (_) {
          return const <SquiglinkMeasurement>[];
        }
      }),
    );

    final scored = <(int, SquiglinkMeasurement)>[];
    final seen = <String>{};
    for (final list in loaded) {
      for (final measurement in list) {
        if (!seen.add(measurement.id)) continue;
        final haystack = _norm(
          '${measurement.brand} ${measurement.model} '
          '${measurement.displayName} ${measurement.file}',
        );
        if (!tokens.every(haystack.contains)) continue;
        var score = 100;
        final display = _norm(measurement.displayName);
        final brandModel = _norm(
          '${measurement.brand}${measurement.model}${measurement.variant}',
        );
        final fileNorm = _norm(measurement.file);
        if (display == qNorm ||
            brandModel == qNorm ||
            fileNorm == qNorm ||
            _norm('${measurement.brand}${measurement.model}') == qNorm) {
          score = 1000;
        } else if (display.startsWith(qNorm) || fileNorm.startsWith(qNorm)) {
          score = 500;
        } else if (display.contains(qNorm) || fileNorm.contains(qNorm)) {
          score = 300;
        }
        scored.add((score, measurement));
      }
    }
    scored.sort((a, b) {
      final score = b.$1.compareTo(a.$1);
      if (score != 0) return score;
      final name = a.$2.displayName.toLowerCase().compareTo(
        b.$2.displayName.toLowerCase(),
      );
      if (name != 0) return name;
      return a.$2.id.compareTo(b.$2.id);
    });
    return List.unmodifiable(scored.take(limit).map((item) => item.$2));
  }

  Future<List<SquiglinkMeasurement>> _loadPhoneBook(
    SquiglinkDatabase db,
  ) async {
    final url = db.phoneBookUrl;
    final memory = _phoneBookMemory[url];
    if (memory != null) return memory;
    final text = await _getCachedText(
      url,
      key: 'phonebook_${sha256.convert(utf8.encode(url))}.json',
      ttl: const Duration(hours: 24),
      maxBytes: 4 * 1024 * 1024,
    );
    final decoded = jsonDecode(text);
    if (decoded is! List) {
      throw const FormatException('Invalid Squiglink phone book');
    }
    final out = <SquiglinkMeasurement>[];
    for (final groupRaw in decoded) {
      if (groupRaw is! Map) continue;
      final brand = (groupRaw['name'] as String?)?.trim() ?? '';
      final phones = groupRaw['phones'];
      if (brand.isEmpty || phones is! List) continue;
      for (final phoneRaw in phones) {
        if (phoneRaw is String) {
          _addMeasurement(out, db, brand, phoneRaw, phoneRaw, '');
          continue;
        }
        if (phoneRaw is! Map) continue;
        final phoneName = (phoneRaw['name'] as String?)?.trim() ?? '';
        final fileRaw = phoneRaw['file'];
        final suffixRaw = phoneRaw['suffix'];
        if (fileRaw is String) {
          final suffix = suffixRaw is String ? suffixRaw.trim() : '';
          _addMeasurement(
            out,
            db,
            brand,
            phoneName.isEmpty ? fileRaw : phoneName,
            fileRaw,
            suffix,
          );
        } else if (fileRaw is List) {
          for (var i = 0; i < fileRaw.length; i++) {
            final file = fileRaw[i];
            if (file is! String) continue;
            final suffix = suffixRaw is List && i < suffixRaw.length
                ? (suffixRaw[i] as String?)?.trim() ?? ''
                : suffixRaw is String
                ? suffixRaw.trim()
                : '';
            _addMeasurement(
              out,
              db,
              brand,
              phoneName.isEmpty ? file : phoneName,
              file,
              suffix,
            );
          }
        }
      }
    }
    final unmodifiable = List<SquiglinkMeasurement>.unmodifiable(out);
    _phoneBookMemory[url] = unmodifiable;
    return unmodifiable;
  }

  void _addMeasurement(
    List<SquiglinkMeasurement> out,
    SquiglinkDatabase db,
    String brand,
    String model,
    String file,
    String suffix,
  ) {
    if (file.trim().isEmpty) return;
    final display = '$brand $model${suffix.isEmpty ? '' : ' $suffix'}';
    final id = sha256.convert(utf8.encode('${db.phoneBookUrl}|$file|$suffix'));
    out.add(
      SquiglinkMeasurement(
        id: 'squiglink_${id.toString().substring(0, 24)}',
        siteName: db.site.name,
        username: db.site.username,
        databaseType: db.type,
        baseUrl: db.site.baseUrl,
        dataBase: db.dataBase,
        file: file,
        brand: brand,
        model: model,
        displayName: display,
        variant: suffix,
      ),
    );
  }

  /// Load raw L/R curves on demand, average available channels and normalize
  /// to 0 dB over 500 Hz–1 kHz.
  Future<SquiglinkMeasurementData> fetchMeasurement(
    SquiglinkMeasurement measurement,
  ) async {
    final cached = _measurementMemory[measurement.id];
    if (cached != null) return cached;
    final encoded = Uri.encodeComponent(measurement.file);
    final leftUrl = '${measurement.dataBase}data/$encoded L.txt';
    final rightUrl = '${measurement.dataBase}data/$encoded R.txt';
    final singleUrl = '${measurement.dataBase}data/$encoded.txt';

    final results = await Future.wait([
      _tryCurve(leftUrl),
      _tryCurve(rightUrl),
    ]);
    final curves = <MeasurementCurve>[];
    final sourceUrls = <String>[];
    if (results[0] != null) {
      curves.add(results[0]!);
      sourceUrls.add(leftUrl);
    }
    if (results[1] != null) {
      curves.add(results[1]!);
      sourceUrls.add(rightUrl);
    }
    if (curves.isEmpty) {
      final single = await _tryCurve(singleUrl);
      if (single != null) {
        curves.add(single);
        sourceUrls.add(singleUrl);
      }
    }
    if (curves.isEmpty) {
      throw const FormatException('Could not load a valid Squiglink curve');
    }
    final averaged = MeasurementCurve.average(curves).normalized();
    final data = SquiglinkMeasurementData(
      measurement: measurement,
      curve: averaged,
      channelCount: curves.length,
      sourceUrls: List.unmodifiable(sourceUrls),
    );
    _measurementMemory[measurement.id] = data;
    return data;
  }

  Future<MeasurementCurve?> _tryCurve(String url) async {
    try {
      final resp = await _client
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode != 200 || resp.bodyBytes.isEmpty) return null;
      if (resp.bodyBytes.length > 2 * 1024 * 1024) return null;
      return parseRewCurve(utf8.decode(resp.bodyBytes));
    } catch (_) {
      return null;
    }
  }

  Future<String> _getCachedText(
    String url, {
    required String key,
    required Duration ttl,
    int maxBytes = 2 * 1024 * 1024,
  }) async {
    final root = await _cacheRoot();
    File? cacheFile;
    File? metaFile;
    if (root != null) {
      cacheFile = File(p.join(root.path, key));
      metaFile = File(p.join(root.path, '$key.meta'));
      if (await cacheFile.exists() && await metaFile.exists()) {
        try {
          final metaRaw = jsonDecode(await metaFile.readAsString());
          final fetchedAt = metaRaw is Map
              ? DateTime.tryParse((metaRaw['fetchedAt'] as String?) ?? '')
              : null;
          final fresh =
              fetchedAt != null &&
              _now().difference(fetchedAt) >= Duration.zero &&
              _now().difference(fetchedAt) < ttl;
          if (fresh) {
            final bytes = await cacheFile.readAsBytes();
            if (bytes.isNotEmpty && bytes.length <= maxBytes) {
              return utf8.decode(bytes);
            }
          }
        } catch (_) {
          // Corrupt cache — fetch below.
        }
      }
    }
    final resp = await _client
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 20));
    if (resp.statusCode != 200) {
      throw HttpException('Squiglink request failed: ${resp.statusCode}');
    }
    if (resp.bodyBytes.length > maxBytes) {
      throw const FormatException('Squiglink response exceeds size limit');
    }
    final text = utf8.decode(resp.bodyBytes);
    if (cacheFile != null && metaFile != null) {
      try {
        await cacheFile.parent.create(recursive: true);
        final temp = File('${cacheFile.path}.tmp');
        await temp.writeAsBytes(resp.bodyBytes, flush: true);
        await temp.rename(cacheFile.path);
        await metaFile.writeAsString(
          jsonEncode({'fetchedAt': _now().toUtc().toIso8601String()}),
          flush: true,
        );
      } catch (_) {
        // Best effort cache.
      }
    }
    return text;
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
      final root = Directory(p.join(base.path, 'autoeq', 'squiglink'));
      await root.create(recursive: true);
      return root;
    } catch (_) {
      return null;
    }
  }
}
