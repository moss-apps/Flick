// Dev-only OPRA offline catalog generator. See docs/AUTOEQ_ONLINE_SOURCES.md.
// Accepts a local database_v1.jsonl snapshot and writes a reviewed staging
// output; it deliberately refuses to write directly into assets/autoeq/.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flick/services/autoeq/opra_parser.dart';

Future<void> main(List<String> args) async {
  if (args.contains('--help') || args.isEmpty) {
    stdout.writeln(
      'dart run tool/gen_opra_catalog.dart --input=<database_v1.jsonl> '
      '--output=<staging-dir> [--authors=oratory1990] [--lock=<file>] [--check]',
    );
    return;
  }
  try {
    _run(args);
  } catch (error) {
    stderr.writeln('OPRA generation failed: $error');
    exitCode = 1;
  }
}

void _run(List<String> args) {
  String? input;
  String? output;
  String? lock;
  var authors = 'oratory1990';
  var check = false;
  for (final arg in args) {
    if (arg == '--check') {
      check = true;
      continue;
    }
    final split = arg.indexOf('=');
    if (split < 0) throw ArgumentError('Expected --option=value: $arg');
    final key = arg.substring(0, split);
    final value = arg.substring(split + 1);
    switch (key) {
      case '--input':
        input = value;
      case '--output':
        output = value;
      case '--authors':
        authors = value;
      case '--lock':
        lock = value;
      default:
        throw ArgumentError('Unknown option: $key');
    }
  }
  if (input == null || output == null) {
    throw ArgumentError('--input and --output are required');
  }

  final outputDir = Directory(output).absolute;
  final normalized = outputDir.path.replaceAll('\\', '/');
  if (normalized.endsWith('/assets/autoeq') ||
      normalized.endsWith('/assets/autoeq/')) {
    throw ArgumentError('Refusing to write directly into assets/autoeq/');
  }
  final inputFile = File(input);
  if (!inputFile.existsSync()) {
    throw ArgumentError('Input snapshot not found: $input');
  }
  final bytes = inputFile.readAsBytesSync();
  final inputSha = sha256.convert(bytes).toString();
  final authorSet = authors
      .split(',')
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toSet();
  if (authorSet.isEmpty) throw ArgumentError('No authors selected');
  final parsed = parseOpraCatalogBytes(bytes, authors: authorSet);
  final entries = [...parsed.entries]
    ..sort((a, b) => (a['id'] as String).compareTo(b['id'] as String));
  final encoded = const JsonEncoder.withIndent(
    '  ',
  ).convert([for (final entry in entries) entry]);
  final catalogFile = File('${outputDir.path}/opra_catalog.json');
  final lockData = {
    'source': 'OPRA database_v1.jsonl',
    'sourceSha256': inputSha,
    'authors': authorSet.toList()..sort(),
    'entryCount': entries.length,
    'rejectedCount': parsed.rejected,
    'catalogSha256': sha256.convert(utf8.encode(encoded)).toString(),
    'filterPolicy':
        'strict AutoEqProfile validation; exclude graphic/octave-band details; '
        'PK/LS/HS only',
  };
  final lockEncoded = const JsonEncoder.withIndent('  ').convert(lockData);

  if (check) {
    final current = catalogFile.existsSync()
        ? catalogFile.readAsStringSync()
        : null;
    if (current != encoded) {
      throw StateError('Staging catalog is out of date: $catalogFile');
    }
    stdout.writeln('OK: ${entries.length} OPRA entries match staged output');
    return;
  }

  outputDir.createSync(recursive: true);
  catalogFile.writeAsStringSync(encoded, flush: true);
  final reportFile = File('${outputDir.path}/opra_report.json');
  reportFile.writeAsStringSync(lockEncoded, flush: true);
  if (lock != null) {
    final lockFile = File(lock);
    lockFile.parent.createSync(recursive: true);
    lockFile.writeAsStringSync('$lockEncoded\n', flush: true);
  }
  stdout.writeln(
    'Wrote ${entries.length} OPRA entries '
    '(${parsed.rejected} rejected, input sha256 $inputSha) to ${catalogFile.path}',
  );
}
