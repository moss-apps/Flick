import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flick/services/autoeq/opra_parser.dart';
import 'package:flick/services/autoeq/opra_source.dart';

Uint8List _sampleDatabase() {
  final rows = [
    {
      'type': 'vendor',
      'id': 'v1',
      'data': {'name': 'Sennheiser'},
    },
    {
      'type': 'product',
      'id': 'p1',
      'data': {
        'vendor_id': 'v1',
        'name': 'Sennheiser HD 650',
        'type': 'headphones',
        'subtype': 'over_the_ear',
      },
    },
    {
      'type': 'eq',
      'id': 'e1',
      'data': {
        'product_id': 'p1',
        'author': 'oratory1990',
        'details': 'Harman Target',
        'link': 'https://example.com/hd650.pdf',
        'type': 'parametric_eq',
        'parameters': {
          'gain_db': -5.5,
          'bands': [
            {'type': 'low_shelf', 'frequency': 105, 'gain_db': 5.5, 'q': 0.71},
            {'type': 'peak_dip', 'frequency': 1000, 'gain_db': -3.0, 'q': 1.2},
            {
              'type': 'high_shelf',
              'frequency': 10000,
              'gain_db': -2.0,
              'q': 0.7,
            },
          ],
        },
      },
    },
    {
      'type': 'eq',
      'id': 'e2',
      'data': {
        'product_id': 'p1',
        'author': 'oratory1990',
        'details': 'Harman Target • Graphic EQ',
        'type': 'parametric_eq',
        'parameters': {
          'gain_db': -4.0,
          'bands': [
            {'type': 'peak_dip', 'frequency': 1000, 'gain_db': -1.0, 'q': 1.41},
          ],
        },
      },
    },
    {
      'type': 'eq',
      'id': 'e3',
      'data': {
        'product_id': 'p1',
        'author': 'oratory1990',
        'details': 'Low pass test',
        'type': 'parametric_eq',
        'parameters': {
          'gain_db': 0.0,
          'bands': [
            {
              'type': 'low_pass',
              'frequency': 1000,
              'gain_db': 0,
              'q': 0.7,
              'slope': 12,
            },
          ],
        },
      },
    },
    {
      'type': 'eq',
      'id': 'e4',
      'data': {
        'product_id': 'p1',
        'author': 'oratory1990',
        'details': 'Out of range',
        'type': 'parametric_eq',
        'parameters': {
          'gain_db': 0.0,
          'bands': [
            {'type': 'peak_dip', 'frequency': 1000, 'gain_db': -21.0, 'q': 1.0},
          ],
        },
      },
    },
    {
      'type': 'eq',
      'id': 'e5',
      'data': {
        'product_id': 'p1',
        'author': 'AutoEQ',
        'details': 'Harman Target',
        'type': 'parametric_eq',
        'parameters': {
          'gain_db': 0.0,
          'bands': [
            {'type': 'peak_dip', 'frequency': 1000, 'gain_db': -1.0, 'q': 1.0},
          ],
        },
      },
    },
  ];
  return Uint8List.fromList(utf8.encode(rows.map(jsonEncode).join('\n')));
}

void main() {
  test('OPRA parser keeps parametric oratory presets and rejects others', () {
    final parsed = parseOpraCatalogBytes(_sampleDatabase());
    expect(parsed.entries, hasLength(1));
    expect(parsed.rejected, 3);
    final entry = parsed.entries.single;
    expect(entry['pr'], 'OPRA');
    expect(entry['a'], 'oratory1990');
    expect(entry['b'], 'Sennheiser');
    expect(entry['m'], 'HD 650');
    expect(entry['n'], 'Sennheiser HD 650');
    expect(entry['t'], 'over-ear');
    expect(entry['s'], 'oratory1990');
    expect(entry['tg'], 'Harman Target');
    expect(entry['l'], 'CC BY-SA 4.0');
    expect(entry['id'], startsWith('opra_'));
    expect(entry['pa'], -5.5);
    expect((entry['g'] as List).map((b) => (b as List)[3]), ['LS', 'PK', 'HS']);
  });

  test('OPRA search uses cache and revalidates with ETag', () async {
    final temp = await Directory.systemTemp.createTemp('flick-opra-test-');
    addTearDown(() => temp.delete(recursive: true));
    final bytes = _sampleDatabase();
    var requests = 0;
    final now = DateTime.utc(2027, 1, 1);
    final client = MockClient((request) async {
      requests++;
      expect(request.url.toString(), OpraSource.endpoint);
      return http.Response.bytes(bytes, 200, headers: {'etag': '"v1"'});
    });

    final source = OpraSource(
      client: client,
      cacheDirectory: temp,
      now: () => now,
    );
    final found = await source.search('Sennheiser HD 650');
    expect(found, hasLength(1));
    expect(found.single.provider, 'OPRA');
    expect(found.single.target, 'Harman Target');
    expect(found.single.preampDb, -5.5);
    expect(requests, 1);

    // Fresh cache: no network request.
    var offlineRequests = 0;
    final offlineClient = MockClient((request) async {
      offlineRequests++;
      throw StateError('Offline');
    });
    final cachedSource = OpraSource(
      client: offlineClient,
      cacheDirectory: temp,
      now: () => now.add(const Duration(days: 2)),
    );
    final cached = await cachedSource.search('Sennheiser HD 650');
    expect(cached.map((e) => e.id), found.map((e) => e.id));
    expect(offlineRequests, 0);

    // Expired cache revalidates and accepts 304.
    final expiredNow = now.add(const Duration(days: 8));
    final revalidatingClient = MockClient((request) async {
      requests++;
      expect(request.headers['If-None-Match'], '"v1"');
      return http.Response('', 304);
    });
    final revalidatingSource = OpraSource(
      client: revalidatingClient,
      cacheDirectory: temp,
      now: () => expiredNow,
    );
    final revalidated = await revalidatingSource.search('Sennheiser HD 650');
    expect(revalidated.map((e) => e.id), found.map((e) => e.id));
    expect(requests, 2);

    // Expired cache still works offline.
    final staleOfflineSource = OpraSource(
      client: offlineClient,
      cacheDirectory: temp,
      now: () => now.add(const Duration(days: 20)),
    );
    final stale = await staleOfflineSource.search('Sennheiser HD 650');
    expect(stale, hasLength(1));
  });

  test(
    'OPRA search matches brand plus model and returns no substitutes',
    () async {
      final temp = await Directory.systemTemp.createTemp('flick-opra-search-');
      addTearDown(() => temp.delete(recursive: true));
      final source = OpraSource(
        client: MockClient(
          (_) async => http.Response.bytes(_sampleDatabase(), 200),
        ),
        cacheDirectory: temp,
      );
      expect(await source.search('HD 650', brand: 'Sennheiser'), hasLength(1));
      expect(await source.search('Unknown Headphone'), isEmpty);
    },
  );
}
