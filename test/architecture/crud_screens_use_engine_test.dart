import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'architecture_limits.dart';
import 'crud_detection.dart';
import 'crud_exceptions.dart';

Set<String> listConfigSizeViolations(
  Map<String, String> sources, {
  int max = maxListConfigLines,
}) => {
  for (final entry in sources.entries)
    if (const LineSplitter().convert(entry.value).length > max) entry.key,
};

void _validateRecords(List<CrudException> records) {
  final paths = <String>{};
  for (final record in records) {
    final key = '${record.path}:${record.detector ?? ''}';
    expect(paths.add(key), isTrue, reason: 'Duplicate exception: $key');
    expect(record.reason.trim(), isNotEmpty, reason: key);
    expect(record.addedOn, matches(r'^\d{4}-\d{2}-\d{2}$'), reason: key);
    expect(DateTime.tryParse(record.addedOn), isNotNull, reason: key);
    if (record.type == CrudExceptionType.temporaryDebt) {
      expect(record.plannedFix?.trim(), isNotEmpty, reason: key);
    }
  }
}

void main() {
  late Map<String, String> sources;
  setUpAll(() => sources = readFeatureSources());
  test('voucher list stays on CrudListScreen', () {
    expect(
      sources['lib/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart'],
      contains('CrudListScreen('),
    );
  });

  test('B feature lists use CrudListScreen', () {
    for (final path in [
      'lib/app/features/accounting/presentation/ledger/ledger_list_page.dart',
      'lib/app/features/finance/expenses/presentation/expenses_page.dart',
      'lib/app/features/finance/expenses/presentation/expense_review_page.dart',
      'lib/app/features/org/employees/presentation/employees_page.dart',
      'lib/app/features/inventory/presentation/inventory_page.dart',
      'lib/app/features/inventory/damaged/presentation/damaged_page.dart',
      'lib/app/features/purchasing/returns/presentation/pages/return_list_page.dart',
      'lib/app/features/inventory/transfers/presentation/transfer_list_page.dart',
    ]) {
      expect(
        engineConstruction.hasMatch(sources[path] ?? ''),
        isTrue,
        reason: path,
      );
    }
  });

  test('CRUD screens use the engine or a reviewed exact-file exception', () {
    expect(sources, isNotEmpty, reason: 'No feature sources found.');
    _validateRecords(listExceptions);
    final violations = crudScreenEngineViolations(sources);
    expect(
      violations,
      isEmpty,
      reason:
          'Use CrudListScreen or register a reviewed exception with a '
          'reason in test/architecture/crud_exceptions.dart.\n'
          '${violations.join('\n')}',
    );
    for (final exception in listExceptions) {
      final source = sources[exception.path];
      expect(source, isNotNull, reason: 'Remove missing: ${exception.path}');
      final current = source ?? '';
      final matches =
          isStandaloneList(exception.path, current) ||
          (exception.type == CrudExceptionType.hierarchy &&
              screenName.hasMatch(exception.path) &&
              current.contains('AppPageBody(') &&
              current.contains('AppPageHeader(') &&
              current.contains('ChartSection(')) ||
          (exception.type == CrudExceptionType.compositeDocument &&
              isCompositeDocument(exception.path, current));
      expect(
        matches,
        isTrue,
        reason: 'Remove stale exception: ${exception.path}',
      );
    }
    for (final entry in embeddedListContexts.entries) {
      final source = sources[entry.key];
      expect(entry.value.trim(), isNotEmpty, reason: entry.key);
      expect(source, isNotNull, reason: 'Remove missing: ${entry.key}');
      expect(
        directListConstruction.hasMatch(source ?? '') &&
            !engineConstruction.hasMatch(source ?? ''),
        isTrue,
        reason: 'Remove stale embedded context: ${entry.key}',
      );
      expect(screenName.hasMatch(entry.key), isFalse, reason: entry.key);
    }
  });

  test('direct independent editors have current, typed exceptions', () {
    _validateRecords(editorExceptions);
    final actual = {
      for (final entry in sources.entries)
        if (hasDirectEditor(entry.value)) entry.key,
    };
    final expected = {for (final entry in editorExceptions) entry.path};
    expect(
      actual,
      expected,
      reason:
          'Use EntityEditor or CrudEditorDialog; review direct '
          'AppFormDialog and remove migrated/deleted exceptions.',
    );
  });

  test('deprecated imports and uses cannot expand silently', () {
    _validateRecords(deprecatedExceptions);
    final actual = {
      for (final entry in sources.entries)
        if (isPresentation(entry.key))
          for (final detector in deprecatedUses(entry.key, entry.value))
            '${entry.key}:$detector',
    };
    final expected = {
      for (final entry in deprecatedExceptions)
        '${entry.path}:${entry.detector}',
    };
    expect(
      actual,
      expected,
      reason:
          'Use the replacements in AGENTS.md; remove stale debt. '
          'Do not add new deprecated component uses.',
    );
  });

  test('list configs stay within $maxListConfigLines lines', () {
    final configs = Map.fromEntries(
      sources.entries.where((entry) => entry.key.endsWith('_list_config.dart')),
    );
    expect(configs, isNotEmpty);
    final violations = listConfigSizeViolations(configs);
    expect(
      violations,
      isEmpty,
      reason:
          'Split widgets and shared behavior; see AGENTS.md.\n'
          '${violations.join('\n')}',
    );
  });

  test('size gate flags an oversized config (self-check)', () {
    final oversized = List.filled(maxListConfigLines + 1, 'x').join('\n');
    expect(
      listConfigSizeViolations({
        'lib/app/features/demo/presentation/demo_list_config.dart': oversized,
        'lib/app/features/demo/presentation/small_list_config.dart': 'x',
      }),
      {'lib/app/features/demo/presentation/demo_list_config.dart'},
    );
  });

  test('direct standalone lists and manual paging fail; engine passes', () {
    const path = 'lib/app/features/demo/presentation/demo_screen.dart';
    for (final source in [
      'return ListPageTemplate(titleKey: DemoKeys.title);',
      'return AppDataView<int>(rows: rows);',
      'return DataTable(columns: columns, rows: rows);',
      'return AppDataTable<int>(rows: rows);',
      'return Results(onSearch: search, onQuery: load);',
      'return Results(onLoadMore: loadMore);',
      'return Results(pageSize: 10, onPageChanged: setPage);',
    ]) {
      expect(crudScreenEngineViolations({path: source}), {path});
    }
    expect(
      crudScreenEngineViolations({
        path: 'return CrudListScreen(config: demo);',
      }),
      isEmpty,
    );
    expect(
      crudScreenEngineViolations({
        path: 'return PageView(onPageChanged: next);',
      }),
      isEmpty,
    );
    const sharedRoot = 'lib/app/features/demo/shared/shared_table.dart';
    expect(
      crudScreenEngineViolations({
        sharedRoot: 'return AppDataTable<int>(rows: rows);',
      }),
      {sharedRoot},
    );
    expect(hasDirectEditor('return AppFormDialog(onSave: save);'), isTrue);
    expect(
      hasDirectEditor('return CrudEditorDialog(config: config);'),
      isFalse,
    );
    expect(
      deprecatedUses(path, 'CrudFlowsConfig(hideDeleteWhenCannotDelete: true)'),
      contains('hide_delete'),
    );
  });
}

