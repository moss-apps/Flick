import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flick/services/autoeq/frequency_curve.dart';
import 'package:flick/services/autoeq/squiglink_source.dart';

String _rewCurve({double offset = 0, double tilt = 0}) {
  final buffer = StringBuffer('* Frequency Response\n');
  for (var i = 0; i < 40; i++) {
    final hz = 20.0 * math.pow(1000.0, i / 39.0).toDouble();
    final db = offset + tilt * math.log(hz / 1000.0) / math.ln10;
    buffer.writeln('${hz.toStringAsFixed(2)}\t${db.toStringAsFixed(3)}\t0.0');
  }
  return buffer.toString();
}

double _meanInBand(MeasurementCurve curve, double lo, double hi) {
  var sum = 0.0;
  const count = 20;
  for (var i = 0; i < count; i++) {
    final hz = lo * math.pow(hi / lo, i / (count - 1)).toDouble();
    sum += curve.dbAt(hz);
  }
  return sum / count;
}

void main() {
  test('REW parser averages duplicate frequencies and normalizes', () {
    final lines = <String>[
      '* comment',
      'Frequency\tSPL\tPhase',
      for (var i = 0; i < 30; i++)
        '${(20.0 * math.pow(1000.0, i / 29.0)).toStringAsFixed(2)}\t${(90 + i * 0.1).toStringAsFixed(2)}\t0',
      '1000.00\t91.5\t0',
      '1000.00\t92.5\t0',
    ];
    final curve = parseRewCurve(lines.join('\n'));
    expect(curve.points.length, 31);
    final atOneK = curve.points.firstWhere((p) => p.frequencyHz == 1000);
    expect(atOneK.db, 92.0);
    final normalized = curve.normalized();
    expect(_meanInBand(normalized, 500, 1000).abs(), lessThan(0.05));
    expect(curve.dbAt(10), curve.points.first.db);
    expect(curve.dbAt(50000), curve.points.last.db);
    expect(() => parseRewCurve('1 2\n3 4'), throwsFormatException);
    expect(
      () => parseRewCurve(
        List.generate(20, (i) => '${100 + i * 10} 80').join('\n'),
      ),
      throwsFormatException,
    );
  });

  test('curve averaging interpolates channels on a shared grid', () {
    final a = MeasurementCurve(const [
      FrequencyPoint(20, 0),
      FrequencyPoint(1000, 0),
    ]);
    final b = MeasurementCurve(const [
      FrequencyPoint(20, 2),
      FrequencyPoint(1000, 2),
    ]);
    final avg = MeasurementCurve.average([a, b]);
    expect(avg.dbAt(100), closeTo(1, 1e-9));
    final single = MeasurementCurve.average([a]);
    expect(identical(single, a), isTrue);
  });

  test('Squiglink search, phone book variants and L/R fetching', () async {
    final temp = await Directory.systemTemp.createTemp('flick-squig-test-');
    addTearDown(() => temp.delete(recursive: true));
    final sitesJson = jsonEncode([
      {
        'username': 'achoreviews',
        'name': 'Acho Reviews',
        'urlType': 'subdomain',
        'dbs': [
          {'type': 'IEMs', 'folder': '/'},
        ],
      },
      {
        'username': 'labperson',
        'name': 'Lab Person',
        'urlType': 'labFolder',
        'dbs': [
          {'type': 'Headphones', 'folder': '/headphones/'},
        ],
      },
    ]);
    final phoneBookJson = jsonEncode([
      {
        'name': '7Hz',
        'phones': [
          {'name': 'Aero', 'file': '7Hz Aero'},
        ],
      },
      {
        'name': 'Audeze',
        'phones': [
          {
            'name': 'iSine LX',
            'file': ['Audeze iSine LX'],
            'suffix': ['(Spinfit Tips)'],
          },
          'Mystery',
        ],
      },
    ]);
    final requested = <String>[];
    final client = MockClient((request) async {
      requested.add(request.url.toString());
      final url = request.url.toString();
      if (url == SquiglinkSource.sitesUrl) {
        return http.Response(sitesJson, 200);
      }
      if (url == 'https://achoreviews.squig.link/data/phone_book.json') {
        return http.Response(phoneBookJson, 200);
      }
      final segment = request.url.pathSegments.last;
      if (segment == '7Hz Aero L.txt') {
        return http.Response(_rewCurve(offset: 100), 200);
      }
      if (segment == '7Hz Aero R.txt') {
        return http.Response(_rewCurve(offset: 100.6, tilt: 0.2), 200);
      }
      if (segment == 'Mystery.txt') {
        return http.Response(_rewCurve(offset: 95), 200);
      }
      return http.Response('not found', 404);
    });

    final source = SquiglinkSource(
      client: client,
      cacheDirectory: temp,
      curatedUsernames: {'achoreviews'},
    );
    final results = await source.searchMeasurements('7Hz Aero');
    expect(results, hasLength(1));
    final measurement = results.single;
    expect(measurement.siteName, 'Acho Reviews');
    expect(measurement.displayName, '7Hz Aero');
    expect(measurement.databaseType, 'IEMs');

    final variantResults = await source.searchMeasurements('iSine LX');
    expect(variantResults, hasLength(1));
    expect(variantResults.single.displayName, contains('(Spinfit Tips)'));

    final data = await source.fetchMeasurement(measurement);
    expect(data.channelCount, 2);
    expect(data.sourceUrls, hasLength(2));
    expect(_meanInBand(data.curve, 500, 1000).abs(), lessThan(0.01));
    // L/R offsets should be averaged, not carried as absolute SPL.
    expect(data.curve.dbAt(1000).abs(), lessThan(1.0));

    // Single-channel fallback.
    final mystery = await source.searchMeasurements('Mystery');
    expect(mystery, hasLength(1));
    final single = await source.fetchMeasurement(mystery.single);
    expect(single.channelCount, 1);
    expect(single.sourceUrls.single, endsWith('Mystery.txt'));
    expect(_meanInBand(single.curve, 500, 1000).abs(), lessThan(0.01));

    // Fresh phone-book/site cache avoids repeat network requests.
    final offline = SquiglinkSource(
      client: MockClient((_) async => throw StateError('offline')),
      cacheDirectory: temp,
      curatedUsernames: {'achoreviews'},
    );
    final cached = await offline.searchMeasurements('7Hz Aero');
    expect(cached.map((m) => m.id), [measurement.id]);
  });
}
