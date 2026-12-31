import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'package:flick/services/autoeq_format.dart';

/// Result of parsing an OPRA `database_v1.jsonl` snapshot. Rows are JSON maps
/// compatible with `AutoEqEntry.fromJson`, so this parser stays pure Dart and
/// can be shared with the offline catalog generator.
class OpraParsedCatalog {
  const OpraParsedCatalog(this.entries, {this.rejected = 0});

  final List<Map<String, dynamic>> entries;
  final int rejected;
}

OpraParsedCatalog parseOpraCatalogBytes(
  Uint8List bytes, {
  Set<String> authors = const {'oratory1990'},
}) {
  final vendors = <String, String>{};
  final products = <String, Map<String, dynamic>>{};
  final eqRows = <Map<String, dynamic>>[];

  final text = utf8.decode(bytes);
  for (final line in const LineSplitter().convert(text)) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) continue;
    final decoded = jsonDecode(trimmed);
    if (decoded is! Map) continue;
    final type = decoded['type'];
    final id = decoded['id'];
    final data = decoded['data'];
    if (type is! String || id is! String || data is! Map) continue;
    final rowData = data.cast<String, dynamic>();
    switch (type) {
      case 'vendor':
        final name = rowData['name'];
        if (name is String && name.trim().isNotEmpty) {
          vendors[id] = name.trim();
        }
      case 'product':
        products[id] = rowData;
      case 'eq':
        eqRows.add({...rowData, '_id': id});
    }
  }

  final entries = <Map<String, dynamic>>[];
  var rejected = 0;
  final seenIds = <String>{};

  for (final row in eqRows) {
    final author = (row['author'] as String?)?.trim() ?? '';
    if (!authors.contains(author)) continue;
    if ((row['type'] as String?) != 'parametric_eq') continue;

    final details = (row['details'] as String?)?.trim() ?? '';
    final detailsLower = details.toLowerCase();
    // oratory1990's OPRA feed includes graphic octave-band approximations
    // encoded as peaking filters. They are not the creator's PEQ tuning.
    if (detailsLower.contains('graphic eq') ||
        detailsLower.contains('octave band eq')) {
      rejected++;
      continue;
    }

    final productId = row['product_id'] as String?;
    final product = productId == null ? null : products[productId];
    if (product == null) {
      rejected++;
      continue;
    }
    final productName = (product['name'] as String?)?.trim() ?? '';
    if (productName.isEmpty) {
      rejected++;
      continue;
    }
    final vendorId = product['vendor_id'] as String?;
    final vendorName = (vendorId == null ? null : vendors[vendorId])?.trim();
    if (vendorName == null || vendorName.isEmpty) {
      rejected++;
      continue;
    }

    final parameters = row['parameters'];
    if (parameters is! Map) {
      rejected++;
      continue;
    }
    final paramMap = parameters.cast<String, dynamic>();
    final preampRaw = paramMap['gain_db'];
    final bandsRaw = paramMap['bands'];
    if (preampRaw is! num || bandsRaw is! List || bandsRaw.isEmpty) {
      rejected++;
      continue;
    }

    final filters = <List<dynamic>>[];
    var unsupported = false;
    for (final bandRaw in bandsRaw) {
      if (bandRaw is! Map) {
        unsupported = true;
        break;
      }
      final band = bandRaw.cast<String, dynamic>();
      final type = switch (band['type']) {
        'peak_dip' => 'PK',
        'low_shelf' => 'LS',
        'high_shelf' => 'HS',
        _ => null,
      };
      if (type == null) {
        unsupported = true;
        break;
      }
      final frequency = band['frequency'];
      final q = band['q'];
      final gain = band['gain_db'] ?? 0;
      if (frequency is! num || q is! num || gain is! num) {
        unsupported = true;
        break;
      }
      filters.add([frequency.toDouble(), gain.toDouble(), q.toDouble(), type]);
    }
    if (unsupported) {
      rejected++;
      continue;
    }

    final eqId = row['_id'] as String;
    final AutoEqProfile profile;
    try {
      profile = AutoEqProfile.fromJson({
        'pa': preampRaw.toDouble(),
        'g': filters,
      });
    } catch (_) {
      rejected++;
      continue;
    }

    final brand = vendorName;
    final model = productName.toLowerCase().startsWith(brand.toLowerCase())
        ? productName.substring(brand.length).trim()
        : productName;
    if (model.isEmpty) {
      rejected++;
      continue;
    }
    final displayName = '$brand $model';
    final subtype = (product['subtype'] as String?) ?? '';
    final headphoneType = switch (subtype) {
      'in_ear' => 'in-ear',
      'on_ear' => 'on-ear',
      'over_the_ear' => 'over-ear',
      'earbuds' => 'earbud',
      _ => 'over-ear',
    };
    final link = row['link'] is String && (row['link'] as String).isNotEmpty
        ? row['link'] as String
        : null;
    final hash = sha256.convert(
      utf8.encode('$eqId|$author|${details.isEmpty ? 'Default' : details}'),
    );
    final id = 'opra_$hash';
    if (!seenIds.add(id)) continue;

    entries.add({
      'id': id,
      'b': brand,
      'm': model,
      'n': displayName,
      't': headphoneType,
      's': author,
      'pa': profile.preampDb,
      'g': profile.filters.map((filter) => filter.toJson()).toList(),
      'pr': 'OPRA',
      'a': author,
      'l': 'CC BY-SA 4.0',
      'd': details.isEmpty ? 'Default target' : details,
      'tg': details.isEmpty ? null : details,
    });
    if (link != null) entries.last['u'] = link;
  }

  return OpraParsedCatalog(entries, rejected: rejected);
}
