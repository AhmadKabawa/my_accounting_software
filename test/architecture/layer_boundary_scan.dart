import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';

const _package = 'package:accounting_software/';
const _layers = {'domain', 'data', 'presentation', 'di'};

String? _layer(String path) {
  final segments = path.split('/');
  if (segments.length < 5 ||
      segments[0] != 'lib' ||
      segments[1] != 'app' ||
      !{'features', 'core'}.contains(segments[2])) {
    return null;
  }
  for (final segment in segments.skip(3).take(segments.length - 4)) {
    if (_layers.contains(segment)) return segment;
  }
  return null;
}

String _resolve(String importer, String uri) {
  if (uri.startsWith(_package)) {
    return 'lib/' + uri.substring(_package.length);
  }
  if (Uri.parse(uri).hasScheme) return uri;
  return Uri.parse(importer).resolve(uri).path;
}

Iterable<String> _directiveUris(CompilationUnit unit) sync* {
  for (final directive in unit.directives) {
    if (directive is UriBasedDirective) {
      final uri = directive.uri.stringValue;
      if (uri != null) yield uri;
      if (directive is NamespaceDirective) {
        for (final configuration in directive.configurations) {
          final uri = configuration.uri.stringValue;
          if (uri != null) yield uri;
        }
      }
    } else if (directive is PartOfDirective) {
      final uri = directive.uri?.stringValue;
      if (uri != null) yield uri;
    }
  }
}

bool _isFramework(String uri) =>
    uri == 'dart:ui' ||
    uri.startsWith('package:flutter/') ||
    uri.startsWith('package:flutter_test/') ||
    uri.startsWith('package:dio/');

/// Direct layer dependencies only: no inferred type graph or call semantics.
/// Keys omit line numbers so formatting cannot create or retire debt.
/// Values count occurrences; duplicate violations cannot hide behind a set.
Map<String, int> layerViolations(Map<String, String> sources) {
  final found = <String, int>{};
  for (final MapEntry(key: path, value: content) in sources.entries) {
    final from = _layer(path);
    if (from == null || from == 'di') continue;

    void add(String rule, String target) {
      final key = '$rule | $path | $target';
      found.update(key, (count) => count + 1, ifAbsent: () => 1);
    }

    // The pinned analyzer parses directive syntax even in the presence of
    // unfamiliar body syntax. The application compiler separately checks
    // full Dart syntax in the regular CI suite.
    final unit = parseString(
      content: content,
      path: path,
      throwIfDiagnostics: false,
    ).unit;
    for (final uri in _directiveUris(unit)) {
      final target = _resolve(path, uri);
      final to = _layer(target);
      if (from == 'domain') {
        if (to == 'data' || to == 'presentation' || to == 'di') {
          add('domain-layer', target);
        }
        if (_isFramework(uri)) add('domain-framework', uri);
      } else if (from == 'data') {
        if (to == 'presentation' || to == 'di') {
          add('data-layer', target);
        }
      } else if (from == 'presentation' && to == 'data') {
        add('presentation-data', target);
      }
    }
    if (from != 'presentation') continue;
    // Lexical checks are intentionally limited to explicit raw-API markers.
    // The Dart scanner excludes comments and recognizes string tokens.
    var previous = '';
    for (
      Token? token = unit.beginToken;
      token != null && token.type != TokenType.EOF;
      token = token.next
    ) {
      final value = token.lexeme;
      if (value == 'IApiClient') add('presentation-api-client', value);
      if (value == 'rpc' &&
          {'.', '?.', '..', '?..'}.contains(previous)) {
        add('presentation-rpc-member', value);
      }
      if (value.contains('/rest/v1/rpc/')) {
        add('presentation-rpc-endpoint', value);
      }
      previous = value;
    }
  }
  return Map.fromEntries(
    found.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
  );
}

/// Scan all nested feature and Core layers, including generated/part files.
Map<String, String> readLayerSources() => {
  for (final root in ['lib/app/features', 'lib/app/core'])
    for (final file in Directory(root).listSync(recursive: true).whereType<File>())
      if (file.path.endsWith('.dart'))
        file.path.replaceAll(r'\', '/'): file.readAsStringSync(),
};

/// Both new debt and retired entries fail. Retire a key or reduce its
/// occurrence count in the same commit as the corresponding real repair.
List<String> compareLayerBaseline(
  Map<String, int> known,
  Map<String, int> found,
) {
  final changes = <String>[];
  final keys = {...known.keys, ...found.keys}.toList()..sort();
  for (final key in keys) {
    final before = known[key] ?? 0;
    final after = found[key] ?? 0;
    if (after > before) {
      changes.add('NEW ($before -> $after): $key');
    } else if (after < before) {
      changes.add('RETIRE ($before -> $after): $key');
    }
  }
  return changes;
}
