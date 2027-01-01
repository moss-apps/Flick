import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:flick/models/eq_provenance.dart';
import 'package:flick/providers/equalizer_provider.dart';
import 'package:flick/services/autoeq/opra_source.dart';
import 'package:flick/services/autoeq/squiglink_source.dart';
import 'package:flick/services/autoeq_format.dart';
import 'package:flick/services/eq_preset_service.dart';

const Map<String, ParametricBandType> _kCodeToBandType = {
  'PK': ParametricBandType.peaking,
  'LS': ParametricBandType.lowShelf,
  'HS': ParametricBandType.highShelf,
};

class AutoEqEntry {
  const AutoEqEntry({
    required this.id,
    required this.brand,
    required this.model,
    required this.type,
    required this.source,
    required this.preampDb,
    required this.bands,
    this.upstreamName,
    this.rig,
    this.upstreamPath,
    this.upstreamRevision,
    this.upstreamSha256,
    this.target,
    this.provider = 'AutoEq',
    this.author,
    this.sourceUrl,
    this.license,
    this.details,
    this.generated = false,
    this.measurementId,
    this.targetId,
  });

  final String id;
  final String brand;
  final String model;
  final String type; // in-ear, earbud, over-ear, ...
  final String source; // measurement campaign
  final double preampDb;
  final List<ParametricBand> bands;
  final String? upstreamName;
  final String? rig;
  final String? upstreamPath;
  final String? upstreamRevision;
  final String? upstreamSha256;
  // Null means upstream did not identify a target unambiguously. Never infer
  // a Harman version from headphone category alone.
  final String? target;
  final String provider;
  final String? author;
  final String? sourceUrl;
  final String? license;
  final String? details;
  final bool generated;
  final String? measurementId;
  final String? targetId;

  String get displayName => upstreamName ?? '$brand $model';

  EqProvenance get provenance => EqProvenance(
    provider: provider,
    author: author ?? source,
    sourceUrl: sourceUrl,
    license: license,
    details: details ?? target,
    generated: generated,
    measurementId: measurementId,
    targetId: targetId,
  );

  factory AutoEqEntry.fromJson(Map<String, dynamic> j) {
    final profile = AutoEqProfile.fromJson(j);
    String requiredString(String key) {
      final value = j[key];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('Missing AutoEq field: $key');
      }
      return value;
    }

    return AutoEqEntry(
      id: requiredString('id'),
      brand: requiredString('b'),
      model: requiredString('m'),
      type: requiredString('t'),
      source: requiredString('s'),
      preampDb: profile.preampDb,
      bands: List.unmodifiable(
        profile.filters.map(
          (filter) => ParametricBand(
            frequencyHz: filter.frequencyHz,
            gainDb: filter.gainDb,
            q: filter.q,
            type: _kCodeToBandType[filter.type]!,
          ),
        ),
      ),
      upstreamName: j['n'] as String?,
      rig: j['r'] as String?,
      upstreamPath: j['p'] as String?,
      upstreamRevision: j['c'] as String?,
      upstreamSha256: j['h'] as String?,
      target: j['tg'] as String?,
      provider: (j['pr'] as String?) ?? 'AutoEq',
      author: j['a'] as String?,
      sourceUrl: j['u'] as String?,
      license: j['l'] as String?,
      details: j['d'] as String?,
      generated: (j['gen'] as bool?) ?? false,
      measurementId: j['mid'] as String?,
      targetId: j['tid'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'b': brand,
    'm': model,
    't': type,
    's': source,
    'pa': preampDb,
    'g': [
      for (final band in bands)
        [
          band.frequencyHz,
          band.gainDb,
          band.q,
          switch (band.type) {
            ParametricBandType.peaking => 'PK',
            ParametricBandType.lowShelf => 'LS',
            ParametricBandType.highShelf => 'HS',
            _ => throw StateError('Unsupported catalog band type'),
          },
        ],
    ],
    if (upstreamName != null) 'n': upstreamName,
    if (rig != null) 'r': rig,
    if (upstreamPath != null) 'p': upstreamPath,
    if (upstreamRevision != null) 'c': upstreamRevision,
    if (upstreamSha256 != null) 'h': upstreamSha256,
    if (target != null) 'tg': target,
    if (provider != 'AutoEq') 'pr': provider,
    if (author != null) 'a': author,
    if (sourceUrl != null) 'u': sourceUrl,
    if (license != null) 'l': license,
    if (details != null) 'd': details,
    if (generated) 'gen': true,
    if (measurementId != null) 'mid': measurementId,
    if (targetId != null) 'tid': targetId,
  };

  EqPreset toEqPreset() => EqPreset(
    id: 'autoeq_$id',
    name: displayName,
    enabled: true,
    mode: EqMode.parametric,
    preampDb: preampDb,
    graphicGainsDb: List<double>.filled(10, 0.0, growable: false),
    parametricBands: List.unmodifiable(bands),
    provenance: provenance,
  );
}

class AutoEqSearchResult {
  final AutoEqEntry entry;
  final int score;
  const AutoEqSearchResult(this.entry, this.score);
}

/// Combined result of an explicit online search across independent providers.
class AutoEqOnlineResults {
  const AutoEqOnlineResults({
    this.autoEq = const [],
    this.opra = const [],
    this.squiglink = const [],
    this.failedProviders = const [],
  });

  final List<AutoEqEntry> autoEq;
  final List<AutoEqEntry> opra;
  final List<SquiglinkMeasurement> squiglink;
  final List<String> failedProviders;

  List<AutoEqEntry> get allEntries => [...autoEq, ...opra];

  bool get isEmpty => autoEq.isEmpty && opra.isEmpty && squiglink.isEmpty;
}

class AutoEqCatalogService {
  AutoEqCatalogService({
    AssetBundle? bundle,
    http.Client? client,
    Directory? cacheDirectory,
    OpraSource? opraSource,
    SquiglinkSource? squiglinkSource,
  }) : _bundle = bundle ?? rootBundle,
       _client = client ?? http.Client(),
       _cacheDirectoryOverride = cacheDirectory,
       _opraSourceOverride = opraSource,
       _squiglinkSourceOverride = squiglinkSource;
  static final AutoEqCatalogService instance = AutoEqCatalogService();

  final AssetBundle _bundle;
  final http.Client _client;
  final Directory? _cacheDirectoryOverride;
  final OpraSource? _opraSourceOverride;
  final SquiglinkSource? _squiglinkSourceOverride;
  OpraSource? _opraSource;
  SquiglinkSource? _squiglinkSource;

  OpraSource get opraSource => _opraSource ??=
      _opraSourceOverride ??
      OpraSource(client: _client, cacheDirectory: _cacheDirectoryOverride);

  SquiglinkSource get squiglinkSource => _squiglinkSource ??=
      _squiglinkSourceOverride ??
      SquiglinkSource(client: _client, cacheDirectory: _cacheDirectoryOverride);

  static const _catalogAsset = 'assets/autoeq/autoeq_catalog.json';
  static const _brandsAsset = 'assets/autoeq/autoeq_brands.json';
  static const _opraCatalogAsset = 'assets/autoeq/opra_catalog.json';

  List<AutoEqEntry>? _entriesCache;
  List<String>? _brandsCache;

  _OnlineIndex? _onlineIndex;
  static const _repoOwner = 'jaakkopasanen';
  static const _repoName = 'AutoEq';
  static const _maxOnlineVariants = 20;

  /// Pinned to `tool/autoeq_catalog.lock.json`. Fetching raw files at a fixed
  /// commit avoids GitHub's anonymous API rate limit and keeps the index and
  /// profile from the same revision. Update both together deliberately.
  static const upstreamRevision = '7ae0f56d53074872b028649617a22bbb4232feb7';

  Future<List<AutoEqEntry>> loadBundled() async {
    final cached = _entriesCache;
    if (cached != null) return cached;
    final raw = await _bundle.loadString(_catalogAsset);
    final list = jsonDecode(raw) as List;
    final entries = list
        .map((e) => AutoEqEntry.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
    try {
      final opraRaw = await _bundle.loadString(_opraCatalogAsset);
      final opraList = jsonDecode(opraRaw) as List;
      entries.addAll(
        opraList.map(
          (e) => AutoEqEntry.fromJson((e as Map).cast<String, dynamic>()),
        ),
      );
    } catch (_) {
      // Optional offline OPRA bundle; existing installs/tests without the
      // asset still get the AutoEQ catalog.
    }
    if (entries.map((e) => e.id).toSet().length != entries.length) {
      throw const FormatException('Duplicate AutoEq catalog IDs');
    }
    return _entriesCache = List.unmodifiable(entries);
  }

  Future<List<String>> loadBrands() async {
    final cached = _brandsCache;
    if (cached != null) return cached;
    final raw = await _bundle.loadString(_brandsAsset);
    final list = (jsonDecode(raw) as List).cast<String>();
    return _brandsCache = List.unmodifiable(list);
  }

  static final _separators = RegExp(r'[^\p{L}\p{N}+]', unicode: true);
  static String _norm(String s) => s.toLowerCase().replaceAll(_separators, '');

  /// Substring + token matching. Empty [query] returns everything (optionally
  /// filtered by [brand]). Score ranks exact-model and brand hits higher.
  List<AutoEqSearchResult> search(
    String query, {
    String? brand,
    int limit = 60,
  }) {
    if (limit <= 0) return const [];
    final entries = _entriesCache ?? const <AutoEqEntry>[];
    final brandNorm = brand == null || brand.isEmpty ? null : _norm(brand);
    final q = query.trim();
    final qNorm = _norm(q);
    // Tokenize before stripping separators, so reordered/partial multi-word
    // queries still work. Require every token, not just an unrelated brand hit.
    final qTokens = q
        .split(RegExp(r'\s+'))
        .map(_norm)
        .where((token) => token.isNotEmpty)
        .toList();

    final results = <AutoEqSearchResult>[];
    for (final e in entries) {
      if (brandNorm != null && _norm(e.brand) != brandNorm) continue;

      if (qNorm.isEmpty) {
        results.add(AutoEqSearchResult(e, 0));
        continue;
      }

      final modelNorm = _norm(e.model);
      final brandNormE = _norm(e.brand);
      final nameNorm = _norm(e.displayName);
      var score = 0;
      if ('$brandNormE$modelNorm' == qNorm || nameNorm == qNorm) {
        score = 1000;
      } else if (modelNorm == qNorm) {
        score = 800;
      } else if (modelNorm.contains(qNorm)) {
        score = 500;
      } else if ('$brandNormE$modelNorm'.contains(qNorm)) {
        score = 300;
      } else if (qTokens.isNotEmpty) {
        var matched = 0;
        for (final t in qTokens) {
          if (modelNorm.contains(t) ||
              brandNormE.contains(t) ||
              nameNorm.contains(t)) {
            matched++;
          }
        }
        if (matched != qTokens.length) continue;
        score = 50 * matched;
      } else {
        continue;
      }
      results.add(AutoEqSearchResult(e, score));
    }

    results.sort((a, b) {
      final c = b.score.compareTo(a.score);
      if (c != 0) return c;
      final name = a.entry.displayName.toLowerCase().compareTo(
        b.entry.displayName.toLowerCase(),
      );
      return name != 0 ? name : a.entry.id.compareTo(b.entry.id);
    });
    return results.take(limit).toList(growable: false);
  }

  /// Fetch a model not in the bundled catalog from the AutoEq repo.
  /// Searches the recommended and full result indexes at the pinned revision,
  /// returning every exact variant with recommended entries ranked first.
  /// Requests happen only here, after the user explicitly chooses online search.
  /// Returns an empty list for unavailable, ambiguous or unsupported profiles;
  /// invalid profiles are skipped rather than substituted or clamped.
  Future<List<AutoEqEntry>> fetchOnline(String brand, String model) =>
      _fetchOnline(brand, model, throwOnFailure: false);

  Future<List<AutoEqEntry>> _fetchOnline(
    String brand,
    String model, {
    required bool throwOnFailure,
  }) async {
    if (_norm(model).isEmpty) return const [];
    final index = await _loadOnlineIndex(throwOnFailure: throwOnFailure);
    if (index == null) return const [];

    final manufacturers = index.manufacturers;
    final brandNorm = _norm(brand);
    final modelNorm = _norm(model);
    if (modelNorm.isEmpty) return const [];
    // Strip a duplicated brand prefix before trying aliases. A manufacturer's
    // canonical upstream name may add words (Simgot -> Simgot Audio), so match
    // both the user's spelling and the canonical one.
    final modelBody = brandNorm.isNotEmpty && modelNorm.startsWith(brandNorm)
        ? modelNorm.substring(brandNorm.length)
        : modelNorm;
    // A model-only candidate is valid when no brand was supplied or the model
    // already includes it. Otherwise a mismatched brand must not be ignored.
    final candidates = <String>{
      if (brandNorm.isEmpty || modelNorm.startsWith(brandNorm)) modelNorm,
    };
    void addCandidate(String normalizedBrand) {
      if (normalizedBrand.isNotEmpty && modelBody.isNotEmpty) {
        candidates.add('$normalizedBrand$modelBody');
      }
    }

    addCandidate(brandNorm);
    final canonicalBrand = manufacturers.canonicalBrand(brand);
    if (canonicalBrand != null) addCandidate(_norm(canonicalBrand));

    // Also resolve a full "brand model" string through the manufacturer table.
    // This covers an empty brand field and aliases such as 7Hertz -> 7Hz.
    final combined = [
      brand.trim(),
      model.trim(),
    ].where((part) => part.isNotEmpty).join(' ');
    if (combined.isNotEmpty) {
      try {
        final (resolvedBrand, resolvedModel) = manufacturers.split(combined);
        candidates.add(_norm('$resolvedBrand$resolvedModel'));
      } on FormatException {
        // Unknown manufacturer: the raw candidates above may still match.
      }
    }

    final matchedDirectories = <String>{};
    for (final candidate in candidates) {
      for (final entry in index.byName[candidate] ?? const []) {
        matchedDirectories.add(entry.directory);
      }
    }
    // Never silently substitute e.g. HD 650 for HD 650 (different earpads):
    // return every exact variant and let the user choose.
    final matches = index.entries
        .where((entry) => matchedDirectories.contains(entry.directory))
        .take(_maxOnlineVariants)
        .toList(growable: false);
    if (matches.isEmpty) return const [];
    final fetched = await Future.wait(
      matches.map((match) => _fetchMatch(index, match)),
    );
    return List.unmodifiable(fetched.whereType<AutoEqEntry>());
  }

  /// Run the explicit online search across AutoEQ, OPRA and optionally
  /// Squiglink. Each provider is isolated so one failure does not hide results
  /// from the others; failed provider names are returned for a partial-failure
  /// banner. Never called on startup or while typing.
  Future<AutoEqOnlineResults> fetchOnlineAll(
    String brand,
    String model, {
    bool includeOpra = true,
    bool includeSquiglink = false,
  }) async {
    final autoEq = <AutoEqEntry>[];
    final opra = <AutoEqEntry>[];
    final squiglink = <SquiglinkMeasurement>[];
    final failed = <String>[];
    final tasks = <Future<void>>[
      () async {
        try {
          autoEq.addAll(
            await _fetchOnline(brand, model, throwOnFailure: true),
          );
        } catch (_) {
          failed.add('AutoEq');
        }
      }(),
      if (includeOpra)
        () async {
          try {
            opra.addAll(await opraSource.search(model, brand: brand));
          } catch (_) {
            failed.add('OPRA');
          }
        }(),
      if (includeSquiglink)
        () async {
          try {
            squiglink.addAll(
              await squiglinkSource.searchMeasurements(
                [
                  brand.trim(),
                  model.trim(),
                ].where((part) => part.isNotEmpty).join(' '),
              ),
            );
          } catch (_) {
            failed.add('Squiglink');
          }
        }(),
    ];
    await Future.wait(tasks);
    return AutoEqOnlineResults(
      autoEq: List.unmodifiable(autoEq),
      opra: List.unmodifiable(opra),
      squiglink: List.unmodifiable(squiglink),
      failedProviders: List.unmodifiable(failed),
    );
  }

  Future<AutoEqEntry?> _fetchMatch(
    _OnlineIndex index,
    AutoEqRecommendation match,
  ) async {
    final cacheKey = 'presets/${sha256.convert(utf8.encode(match.path))}.txt';
    final cached = await _readCacheBytes(cacheKey);
    if (cached != null) {
      try {
        final entry = _entryForMatch(
          index,
          match,
          cached,
          AutoEqProfile.parse(utf8.decode(cached)),
        );
        return entry;
      } catch (_) {
        // Corrupt cache entry; fetch the pinned upstream file again.
      }
    }
    final uri = Uri.https(
      'raw.githubusercontent.com',
      '/$_repoOwner/$_repoName/${index.revision}/${match.path}',
    );
    try {
      final resp = await _client.get(uri).timeout(const Duration(seconds: 15));
      if (resp.statusCode != 200) return null;
      final bytes = resp.bodyBytes;
      final entry = _entryForMatch(
        index,
        match,
        bytes,
        AutoEqProfile.parse(utf8.decode(bytes)),
      );
      await _writeCacheBytes(cacheKey, bytes);
      return entry;
    } catch (_) {
      return null;
    }
  }

  AutoEqEntry _entryForMatch(
    _OnlineIndex index,
    AutoEqRecommendation match,
    List<int> bodyBytes,
    AutoEqProfile profile,
  ) {
    final (resolvedBrand, resolvedModel) = index.manufacturers.split(
      match.name,
    );
    return AutoEqEntry.fromJson({
      'id': sha256.convert(utf8.encode(match.path)).toString(),
      'b': resolvedBrand,
      'm': resolvedModel,
      'n': match.name,
      't': match.type,
      's': match.source,
      'r': match.rig,
      'p': match.path,
      'c': index.revision,
      'h': sha256.convert(bodyBytes).toString(),
      ...profile.toJson(),
    });
  }

  Future<_OnlineIndex?> _loadOnlineIndex({bool throwOnFailure = false}) async {
    final cached = _onlineIndex;
    if (cached != null) return cached;
    try {
      final results = await Future.wait<Object?>([
        _loadIndexDocument(
          remotePath: 'results/README.md',
          cacheKey: 'recommended_index.md',
        ),
        _loadIndexDocument(
          remotePath: 'results/INDEX.md',
          cacheKey: 'full_index.md',
        ),
        _loadManufacturers(),
      ]);
      final recommended = results[0] as List<AutoEqRecommendation>?;
      final full = results[1] as List<AutoEqRecommendation>?;
      final manufacturers = results[2] as AutoEqManufacturers?;
      if (manufacturers == null || (recommended == null && full == null)) {
        if (throwOnFailure) {
          throw StateError('AutoEq online index unavailable');
        }
        return null;
      }
      final seen = <String>{};
      final entries = <AutoEqRecommendation>[];
      for (final list in [
        recommended ?? const <AutoEqRecommendation>[],
        full ?? const <AutoEqRecommendation>[],
      ]) {
        for (final entry in list) {
          if (seen.add(entry.directory)) entries.add(entry);
        }
      }
      if (entries.isEmpty) {
        if (throwOnFailure) {
          throw StateError('AutoEq online index unavailable');
        }
        return null;
      }
      return _onlineIndex = _OnlineIndex(
        upstreamRevision,
        List.unmodifiable(entries),
        manufacturers,
      );
    } catch (_) {
      if (throwOnFailure) {
        throw StateError('AutoEq online index unavailable');
      }
      return null;
    }
  }

  Future<List<AutoEqRecommendation>?> _loadIndexDocument({
    required String remotePath,
    required String cacheKey,
  }) async {
    final cached = await _readCacheBytes(cacheKey);
    if (cached != null) {
      try {
        return AutoEqRecommendation.parseIndex(utf8.decode(cached));
      } catch (_) {
        // Corrupt or stale cache; fall through to the pinned upstream file.
      }
    }
    try {
      final uri = Uri.https(
        'raw.githubusercontent.com',
        '/$_repoOwner/$_repoName/$upstreamRevision/$remotePath',
      );
      final resp = await _client.get(uri).timeout(const Duration(seconds: 20));
      if (resp.statusCode != 200) return null;
      final entries = AutoEqRecommendation.parseIndex(
        utf8.decode(resp.bodyBytes),
      );
      await _writeCacheBytes(cacheKey, resp.bodyBytes);
      return entries;
    } catch (_) {
      return null;
    }
  }

  Future<AutoEqManufacturers?> _loadManufacturers() async {
    const cacheKey = 'manufacturers.tsv';
    final cached = await _readCacheBytes(cacheKey);
    if (cached != null) {
      try {
        final text = utf8.decode(cached);
        if (text.trim().isNotEmpty) return AutoEqManufacturers(text);
      } catch (_) {
        // Corrupt cache; refetch below.
      }
    }
    try {
      final uri = Uri.https(
        'raw.githubusercontent.com',
        '/$_repoOwner/$_repoName/$upstreamRevision/dbtools/manufacturers.tsv',
      );
      final resp = await _client.get(uri).timeout(const Duration(seconds: 20));
      if (resp.statusCode != 200) return null;
      final text = utf8.decode(resp.bodyBytes);
      if (text.trim().isEmpty) return null;
      final manufacturers = AutoEqManufacturers(text);
      await _writeCacheBytes(cacheKey, resp.bodyBytes);
      return manufacturers;
    } catch (_) {
      return null;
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
      final root = Directory(
        p.join(base.path, 'autoeq_online', upstreamRevision),
      );
      await root.create(recursive: true);
      return root;
    } catch (_) {
      return null;
    }
  }

  Future<List<int>?> _readCacheBytes(String relativePath) async {
    final root = await _cacheRoot();
    if (root == null) return null;
    try {
      final file = File(p.join(root.path, relativePath));
      if (!await file.exists()) return null;
      return await file.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCacheBytes(String relativePath, List<int> bytes) async {
    final root = await _cacheRoot();
    if (root == null) return;
    try {
      final file = File(p.join(root.path, relativePath));
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes, flush: true);
    } catch (_) {
      // Best effort: an unavailable cache must not fail online search.
    }
  }
}

class _OnlineIndex {
  _OnlineIndex(this.revision, this.entries, this.manufacturers)
    : byName = _buildByName(entries, manufacturers);

  final String revision;
  final List<AutoEqRecommendation> entries;
  final AutoEqManufacturers manufacturers;
  final Map<String, List<AutoEqRecommendation>> byName;

  static Map<String, List<AutoEqRecommendation>> _buildByName(
    List<AutoEqRecommendation> entries,
    AutoEqManufacturers manufacturers,
  ) {
    final byName = <String, List<AutoEqRecommendation>>{};
    for (final entry in entries) {
      final keys = <String>{AutoEqCatalogService._norm(entry.name)};
      try {
        final (brand, model) = manufacturers.split(entry.name);
        keys.add(AutoEqCatalogService._norm('$brand$model'));
      } on FormatException {
        // The raw display name is still searchable.
      }
      for (final key in keys) {
        if (key.isEmpty) continue;
        byName.putIfAbsent(key, () => []).add(entry);
      }
    }
    return byName;
  }
}
