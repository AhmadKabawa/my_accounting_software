import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'crud_detection.dart';
import 'crud_exceptions.dart';

const _registry = 'docs/ui/screen_registry.md';
const _supportedTypes = {
  'crud',
  'read-only',
  'hierarchy',
  'document',
  'transaction',
  'detail',
  'settings',
  'report',
  'wizard',
  'utility',
  'embedded',
  'module-overview',
};

final _spacing = RegExp(
  r'\b(spacing|runSpacing|rowSpacing|columnSpacing|gap)\s*:\s*(?!0\b)(\d+(?:\.\d+)?)',
);

List<List<String>> _rows(String path) => [
  for (final line in File(path).readAsLinesSync())
    if (line.startsWith('| lib/app/features/'))
      line
          .split('|')
          .skip(1)
          .takeWhile((part) => part.isNotEmpty)
          .map((part) => part.trim())
          .toList(),
];

bool _requiresRegistration(String path, String source) =>
    (path.contains('/presentation/') && screenName.hasMatch(path)) ||
    engineConstruction.hasMatch(source) ||
    directListConstruction.hasMatch(source);

bool _requiresEngine(String type) => type == 'crud' || type == 'read-only';

void main() {
  test('B feature list and detail roots have the required classifications', () {
    final registry = {for (final row in _rows(_registry)) row[0]: row[1]};
    expect(
      registry['lib/app/features/accounting/presentation/accounting_screen.dart'],
      'hierarchy',
    );
    expect(
      registry['lib/app/features/accounting/presentation/ledger/ledger_list_page.dart'],
      'crud',
    );
    expect(
      registry['lib/app/features/accounting/presentation/ledger/journal_detail_page.dart'],
      'detail',
    );
    expect(
      registry['lib/app/features/finance/expenses/presentation/expenses_page.dart'],
      'crud',
    );
    expect(
      registry['lib/app/features/finance/expenses/presentation/expense_review_page.dart'],
      'read-only',
    );
    expect(
      registry['lib/app/features/finance/expenses/presentation/expense_detail_page.dart'],
      'detail',
    );
    expect(
      registry['lib/app/features/org/employees/presentation/employees_page.dart'],
      'crud',
    );
    expect(
      registry['lib/app/features/inventory/damaged/presentation/damaged_page.dart'],
      'read-only',
    );
    expect(
      registry['lib/app/features/purchasing/returns/presentation/pages/return_list_page.dart'],
      'crud',
    );
    expect(
      registry['lib/app/features/purchasing/returns/presentation/pages/return_document_page.dart'],
      'document',
    );
    expect(
      registry['lib/app/features/purchasing/returns/presentation/pages/return_detail_page.dart'],
      'detail',
    );
    expect(
      registry['lib/app/features/inventory/transfers/presentation/transfer_list_page.dart'],
      'crud',
    );
    expect(
      registry['lib/app/features/inventory/presentation/inventory_page.dart'],
      'read-only',
    );
  });
  test('all screen and list roots have a valid registry classification', () {
    final sources = readFeatureSources();
    final records = _rows(_registry);
    final registry = <String, String>{
      for (final record in records) record[0]: record[1],
    };
    expect(
      registry['lib/app/features/finance/payments/presentation/pages/payment_editor_screen.dart'],
      'document',
    );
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
    final registered = registry.keys.toSet();
    expect(
      registered.difference(candidates),
      isEmpty,
      reason: 'Remove stale registry paths.',
    );
    expect(
      candidates.difference(registered),
      isEmpty,
      reason: 'Register all detected screen and shared list roots.',
    );
  });

  test('registry classifications agree with the typed exceptions', () {
    final sources = readFeatureSources();
    final registry = {for (final row in _rows(_registry)) row[0]: row[1]};
    final exceptions = {
      for (final entry in listExceptions) entry.path: entry.type,
    };
    for (final entry in registry.entries) {
      final source = sources[entry.key]!;
      final exception = exceptions[entry.key];
      if (_requiresEngine(entry.value) &&
          !engineConstruction.hasMatch(source)) {
        expect(exception, CrudExceptionType.temporaryDebt, reason: entry.key);
      }
      if (entry.value == 'hierarchy') {
        expect(exception, CrudExceptionType.hierarchy, reason: entry.key);
      }
      if (entry.value == 'document') {
        final usesPageFrame =
            source.contains('AppPageBody(') &&
            source.contains('AppPageHeader(');
        final needsException =
            isStandaloneList(entry.key, source) || !usesPageFrame;
        if (needsException || exception != null) {
          expect(
            exception,
            CrudExceptionType.compositeDocument,
            reason: entry.key,
          );
        }
      }
      if (directListConstruction.hasMatch(source) &&
          !engineConstruction.hasMatch(source)) {
        expect(
          exception != null || embeddedListContexts.containsKey(entry.key),
          isTrue,
          reason: 'Review direct list root: ${entry.key}',
        );
      }
      if (entry.value == 'embedded') {
        expect(embeddedListContexts, contains(entry.key), reason: entry.key);
      }
      if (exception == CrudExceptionType.temporaryDebt) {
        expect(_requiresEngine(entry.value), isTrue, reason: entry.key);
      }
    }
    expect(registry.keys.toSet(), containsAll(exceptions.keys));
    expect(registry.keys.toSet(), containsAll(embeddedListContexts.keys));
  });

  test('registered screens cannot introduce numeric layout spacing', () {
    final sources = readFeatureSources();
    const existing = spacingExceptions;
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
    expect(
      actual,
      existing,
      reason: 'Use AppSpacing tokens; remove retired baseline findings.',
    );
  });

  test(
    'registration and spacing guards catch standalone list and new literal',
    () {
      expect(
        _requiresRegistration(
          'lib/app/features/demo/presentation/rows.dart',
          'return AppDataView<int>(rows: rows);',
        ),
        isTrue,
      );
      expect(
        _requiresRegistration(
          'lib/app/features/demo/presentation/demo_screen.dart',
          'return CustomList();',
        ),
        isTrue,
      );
      expect(_spacing.hasMatch('Wrap(spacing: 12)'), isTrue);
      expect(
        _spacing.hasMatch('Wrap(spacing: context.ui.spacing.sm)'),
        isFalse,
      );
      expect(_requiresEngine('read-only'), isTrue);
      expect(_requiresEngine('hierarchy'), isFalse);
    },
  );
}
