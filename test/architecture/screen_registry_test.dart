import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _registry = 'docs/ui/screen_registry.md';
const _exceptions = 'docs/ui/screen_exceptions.md';
const _supportedTypes = {
  'crud', 'read-only', 'hierarchy', 'document', 'detail',
  'settings', 'report', 'wizard', 'utility', 'embedded',
};

final _engine = RegExp(r'\bCrudListScreen\s*(?:<[^>]+>)?\s*\(');
final _direct = RegExp(r'\b(?:ListPageTemplate|AppDataView)\s*(?:<[^>]+>)?\s*\(');
final _dialog = RegExp(r'\bAppFormDialog\s*\(');
final _screenName = RegExp(r'_(?:screen|page)\.dart$');
final _spacing = RegExp(
  r'\b(spacing|runSpacing|rowSpacing|columnSpacing|gap)\s*:\s*(?!0\b)(\d+(?:\.\d+)?)',
);

Map<String, String> _featureSources() => {
  for (final file in Directory('lib/app/features')
      .listSync(recursive: true).whereType<File>())
    if (file.path.endsWith('.dart') &&
        !file.path.endsWith('.g.dart') &&
        !file.path.endsWith('.freezed.dart'))
      file.path.replaceAll('\\', '/'): file.readAsStringSync(),
};

List<List<String>> _rows(String path) => [
  for (final line in File(path).readAsLinesSync())
    if (line.startsWith('| lib/app/features/'))
      line.split('|').skip(1).takeWhile((part) => part.isNotEmpty)
          .map((part) => part.trim()).toList(),
];

bool _requiresRegistration(String path, String source) =>
    (path.contains('/presentation/') && _screenName.hasMatch(path)) ||
    _engine.hasMatch(source) || _direct.hasMatch(source);

bool _requiresEngine(String type) => type == 'crud' || type == 'read-only';

void main() {
  test('all screen and list roots have a valid registry classification', () {
    final sources = _featureSources();
    final records = _rows(_registry);
    final registry = <String, String>{
      for (final record in records) record[0]: record[1],
    };
    expect(registry.length, records.length, reason: 'Duplicate registry path');
    for (final record in records) {
      expect(record, hasLength(3));
      expect(_supportedTypes, contains(record[1]));
      expect(record[2], isNotEmpty);
      expect(sources, contains(record[0]));
    }
    final candidates = {
      for (final entry in sources.entries)
        if (_requiresRegistration(entry.key, entry.value)) entry.key,
    };
    expect(registry.keys.toSet(), candidates);
  });

  test('conventional lists use the engine; deviations are explicit and current', () {
    final sources = _featureSources();
    final registry = {for (final row in _rows(_registry)) row[0]: row[1]};
    final exceptions = <String, String>{};
    for (final row in _rows(_exceptions).where((r) => r.length == 4)) {
      expect(row[2], matches(r'^\d{4}-\d{2}-\d{2}$'));
      expect(row[3], isNotEmpty);
      expect(sources, contains(row[0]));
      if (row[1] == 'editor-debt') continue;
      expect(exceptions.containsKey(row[0]), isFalse);
      exceptions[row[0]] = row[1];
    }
    for (final entry in registry.entries) {
      final source = sources[entry.key]!;
      final exception = exceptions[entry.key];
      if (_requiresEngine(entry.value) && !_engine.hasMatch(source)) {
        expect(exception, 'list-debt', reason: entry.key);
      }
      if (_direct.hasMatch(source) && !_engine.hasMatch(source)) {
        expect(
          ['list-debt', 'embedded', 'hierarchy', 'document'],
          contains(exception),
          reason: entry.key,
        );
      }
      if (['hierarchy', 'document', 'embedded'].contains(entry.value)) {
        expect(exception, entry.value, reason: entry.key);
      }
      if (exception == 'list-debt') {
        expect(_requiresEngine(entry.value), isTrue);
        expect(_engine.hasMatch(source), isFalse, reason: 'Retire debt: ${entry.key}');
      }
    }
    expect(registry.keys.toSet(), containsAll(exceptions.keys));
  });

  test('direct dialog lifecycles are limited to documented existing debt', () {
    final sources = _featureSources();
    final debt = {
      for (final row in _rows(_exceptions))
        if (row.length == 4 && row[1] == 'editor-debt') row[0],
    };
    final actual = {
      for (final entry in sources.entries)
        if (_dialog.hasMatch(entry.value)) entry.key,
    };
    expect(actual, debt, reason: 'Use EntityEditor or CrudEditorDialog; retire migrated debt.');
  });

  test('registered screens cannot introduce numeric layout spacing', () {
    final sources = _featureSources();
    final existing = <String, int>{
      for (final row in _rows(_exceptions))
        if (row.length == 3) '${row[0]}:${row[1]}': int.parse(row[2]),
    };
    final actual = <String, int>{};
    for (final row in _rows(_registry)) {
      final path = row[0];
      final source = sources[path]!;
      for (final line in source.split('\n')) {
        if (line.trimLeft().startsWith('//')) continue;
        for (final match in _spacing.allMatches(line)) {
          final key = '$path:${match[1]}:${match[2]}';
          actual.update(key, (count) => count + 1, ifAbsent: () => 1);
        }
      }
    }
    expect(actual, existing, reason: 'Use AppSpacing tokens; remove retired baseline findings.');
  });

  test('registration and spacing guards catch standalone list and new literal', () {
    expect(
      _requiresRegistration('lib/app/features/demo/presentation/rows.dart',
          'return AppDataView<int>(rows: rows);'),
      isTrue,
    );
    expect(
      _requiresRegistration('lib/app/features/demo/presentation/demo_screen.dart',
          'return CustomList();'),
      isTrue,
    );
    expect(_spacing.hasMatch('Wrap(spacing: 12)'), isTrue);
    expect(_spacing.hasMatch('Wrap(spacing: context.ui.spacing.sm)'), isFalse);
    expect(_requiresEngine('read-only'), isTrue);
    expect(_requiresEngine('hierarchy'), isFalse);
  });
}
