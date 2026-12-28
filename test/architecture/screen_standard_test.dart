import 'dart:io';

// The SDK already resolves analyzer for the Dart build tooling.
// ignore: depend_on_referenced_packages
import 'package:analyzer/dart/analysis/utilities.dart';
// ignore: depend_on_referenced_packages
import 'package:analyzer/dart/ast/ast.dart';
// ignore: depend_on_referenced_packages
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:flutter_test/flutter_test.dart';

import 'crud_detection.dart';

const _exceptions = 'docs/ui/screen_exceptions.md';
const _audit = 'docs/audits/SCREEN_STANDARD_AUDIT.md';

void main() {
  test('screen standard detects actual configuration and presentation', () {
    final actual = _scan(
      'lib/app/features/example/presentation/example.dart',
      r'''
      final ignored = 'showSearch: false';
      final lists = [
        CrudListConfig(statsBuilder: (_) => cards),
        CrudListConfig(statsBuilder: (_) => cards, sort: CrudSortConfig(
          options: const [
            FilterBarSortOption(key: 'name', label: name),
            FilterBarSortOption(key: 'name', label: otherLabel),
          ],
          apply: (cubit, sorts) => cubit.setSort(sorts),
        )),
        CrudListConfig(capabilities: const CrudCapabilities(
          showStats: false, showSearch: false,
        ), sort: CrudSortConfig(apply: (_, _) {})),
      ];
      final row = DataTableColumn(cellBuilder: (_, row) => AppMoneyText(money: row.money));
      final bad = AppText.raw('${amount.toPlainString()}');
      final accepted = AppText.raw(amount.formatted);
      final submitted = amount.toPlainString();
    ''',
    );
    expect(actual, {
      'missing-summary': 1,
      'missing-sort': 1,
      'insufficient-sort-keys': 1,
      'summary-disabled': 1,
      'search-disabled': 1,
      'empty-sort': 1,
      'unbatched-list-money': 1,
      'plain-money-text': 1,
    });
  });

  test(
    'registered operational screen must construct an appropriate template',
    () {
      expect(
        _hasOperationalTemplate(
          'crud',
          'Widget build() => Column(children: []);',
        ),
        isFalse,
      );
      expect(
        _hasOperationalTemplate(
          'detail',
          'Widget build() => DetailPageTemplate(titleKey: title);',
        ),
        isTrue,
      );
      expect(
        _hasOperationalTemplate(
          'transaction',
          "final label = 'showTransactionDialog(...)';",
        ),
        isFalse,
      );
      expect(
        _hasOperationalTemplate(
          'transaction',
          'void open() => showTransactionDialog(context, (_) => EntityEditor(config: config));',
        ),
        isTrue,
      );
    },
  );

  test('C2 collection child uses shared transaction lifecycle', () {
    final source = File(
      'lib/app/features/pos/presentation/pos_collection_dialog.dart',
    ).readAsStringSync();
    expect(_hasOperationalTemplate('transaction', source), isTrue);
  });

  test('ACC-01 frame uses shared page body and header', () {
    final source = File(
      'lib/app/features/accounting/presentation/accounting_screen.dart',
    ).readAsStringSync();
    expect(_hasOperationalTemplate('document', source), isTrue);
  });

  test('ACC-02/03 use shared list, detail and transaction templates', () {
    const root = 'lib/app/features/accounting/presentation/ledger';
    expect(
      _hasOperationalTemplate(
        'crud',
        File('$root/ledger_list_page.dart').readAsStringSync(),
      ),
      isTrue,
    );
    expect(
      _hasOperationalTemplate(
        'detail',
        File('$root/journal_detail_page.dart').readAsStringSync(),
      ),
      isTrue,
    );
    expect(
      _hasOperationalTemplate(
        'transaction',
        File('$root/ledger_editors.dart').readAsStringSync(),
      ),
      isTrue,
    );
    expect(
      _hasOperationalTemplate(
        'transaction',
        File('$root/period_detail_dialog.dart').readAsStringSync(),
      ),
      isTrue,
    );
  });

  test('PUR-04 and INV-04 use shared document, detail and list frames', () {
    const root = 'lib/app/features';
    const screens = {
      '$root/purchasing/returns/presentation/pages/return_list_page.dart':
          'crud',
      '$root/purchasing/returns/presentation/pages/return_document_page.dart':
          'document',
      '$root/purchasing/returns/presentation/pages/return_detail_page.dart':
          'detail',
      '$root/inventory/damaged/presentation/damaged_page.dart': 'read-only',
    };
    for (final entry in screens.entries) {
      expect(
        _hasOperationalTemplate(
          entry.value,
          File(entry.key).readAsStringSync(),
        ),
        isTrue,
        reason: entry.key,
      );
    }
  });

  test('PosLayout is a composite-document template only', () {
    const cashier =
        'Widget build() => PosLayout(header: header, cart: cart, summary: summary);';
    expect(_hasOperationalTemplate('document', cashier), isTrue);
    for (final kind in ['crud', 'read-only', 'detail', 'transaction']) {
      expect(_hasOperationalTemplate(kind, cashier), isFalse, reason: kind);
    }
    expect(
      _hasOperationalTemplate('document', "final label = 'PosLayout(...)';"),
      isFalse,
    );
  });

  test('new screen standard deviations require a documented record', () {
    final sources = readFeatureSources();
    final actual = <String, int>{
      for (final entry in sources.entries.where(
        (entry) => isPresentation(entry.key),
      ))
        for (final finding in _scan(entry.key, entry.value).entries)
          '${entry.key}|${finding.key}': finding.value,
      for (final entry in _operationalScreens().entries)
        if (!_hasOperationalTemplate(entry.value, sources[entry.key] ?? ''))
          '${entry.key}|missing-operational-template': 1,
    };
    final debt = <String, int>{};
    final record = RegExp(
      r'^\| `(lib/app/features/[^`]+)` \| ([-a-z]+) \| (\d+) \| (.+) \|$',
    );
    for (final line in File(_exceptions).readAsLinesSync()) {
      final match = record.firstMatch(line);
      if (match == null) continue;
      final key = '${match[1]}|${match[2]}';
      expect(
        debt.containsKey(key),
        isFalse,
        reason: 'Duplicate exception: $key',
      );
      debt[key] = int.parse(match[3]!);
    }
    final mismatches = {
      for (final key in {...actual.keys, ...debt.keys})
        if (actual[key] != debt[key]) key,
    }.toList()..sort();
    expect(
      mismatches,
      isEmpty,
      reason: [
        'Review each new or stale finding against $_exceptions.',
        for (final key in mismatches)
          '${key.replaceFirst('|', ' | ')} | ${actual[key] ?? 0} (recorded ${debt[key] ?? 0})',
      ].join('\n'),
    );
  });

  test('the audit covers each registered screen exactly once', () {
    final path = RegExp(r'^\| `?(lib/app/features/[^ `|]+\.dart)`? \|');
    Iterable<String> paths(String file) => File(file)
        .readAsLinesSync()
        .map(path.firstMatch)
        .whereType<RegExpMatch>()
        .map((match) => match[1]!);
    final audited = paths(_audit).toList();
    expect(audited, unorderedEquals(paths('docs/ui/screen_registry.md')));
  });
}

Map<String, String> _operationalScreens() {
  final entry = RegExp(
    r'^\| (lib/app/features/[^ ]+\.dart) \| (crud|read-only|detail|document|transaction) \|',
  );
  return {
    for (final line in File('docs/ui/screen_registry.md').readAsLinesSync())
      if (entry.firstMatch(line) case final match?) match[1]!: match[2]!,
  };
}

bool _hasOperationalTemplate(String kind, String source) {
  final visitor = _StandardVisitor(false, const {});
  parseString(content: source, throwIfDiagnostics: false).unit.accept(visitor);
  final calls = visitor.calls;
  return switch (kind) {
    'crud' || 'read-only' => calls.contains('CrudListScreen'),
    'detail' => calls.any(
      const {
        'DetailPageTemplate',
        'AppDetailsPanel',
        'FormPageTemplate',
      }.contains,
    ),
    'document' =>
      calls.any(
            const {
              'DetailPageTemplate',
              'FormPageTemplate',
              'PosLayout',
            }.contains,
          ) ||
          calls.containsAll(const {'AppPageBody', 'AppPageHeader'}),
    'transaction' => calls.containsAll(const {
      'showTransactionDialog',
      'EntityEditor',
    }),
    _ => false,
  };
}

Map<String, int> _scan(String path, String source) {
  if (!RegExp(
    r'CrudListConfig|CrudSortConfig|CrudCapabilities|AppMoneyText|toPlainString',
  ).hasMatch(source)) {
    return const {};
  }
  final listSource =
      RegExp(
        r'CrudListConfig|CrudListScreen|CrudDataSection|DataTableColumn|AppDataView|ListPageTemplate',
      ).hasMatch(source) ||
      RegExp(
        r'_(?:list|card|tile|rows|cells|columns)(?:[_.]|$)',
      ).hasMatch(path);
  final unit = parseString(content: source, throwIfDiagnostics: false).unit;
  final literalOptions = {
    for (final declaration
        in unit.declarations.whereType<TopLevelVariableDeclaration>())
      for (final variable in declaration.variables.variables)
        if (variable.initializer case final ListLiteral options)
          variable.name.lexeme: options,
  };
  final visitor = _StandardVisitor(listSource, literalOptions);
  unit.accept(visitor);
  return visitor.findings;
}

class _StandardVisitor extends RecursiveAstVisitor<void> {
  _StandardVisitor(this.listSource, this.literalOptions);

  final bool listSource;
  final Map<String, ListLiteral> literalOptions;
  final findings = <String, int>{};
  final calls = <String>{};

  void _found(String code) =>
      findings.update(code, (n) => n + 1, ifAbsent: () => 1);

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    _check(name, node.argumentList);
    if (name == 'toPlainString' && _insideText(node))
      _found('plain-money-text');
    super.visitMethodInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _check(node.constructorName.type.name2.lexeme, node.argumentList);
    super.visitInstanceCreationExpression(node);
  }

  void _check(String name, ArgumentList arguments) {
    calls.add(name);
    final named = {
      for (final argument in arguments.arguments.whereType<NamedExpression>())
        argument.name.label.name: argument.expression,
    };
    switch (name) {
      case 'CrudListConfig':
        if (named['statsBuilder'] == null ||
            named['statsBuilder'] is NullLiteral) {
          _found('missing-summary');
        }
        if (named['sort'] == null || named['sort'] is NullLiteral) {
          _found('missing-sort');
        }
      case 'CrudCapabilities':
        if (named['showSearch'] case BooleanLiteral(value: false))
          _found('search-disabled');
        if (named['showStats'] case BooleanLiteral(value: false))
          _found('summary-disabled');
      case 'CrudSortConfig':
        final apply = named['apply'];
        final options = switch (named['options']) {
          final ListLiteral literal => literal,
          SimpleIdentifier(:final name) => literalOptions[name],
          _ => null,
        };
        if ((apply is FunctionExpression &&
                apply.body is BlockFunctionBody &&
                (apply.body as BlockFunctionBody).block.statements.isEmpty) ||
            options?.elements.isEmpty == true) {
          _found('empty-sort');
        } else if (options != null && _usesFewerThanTwoKeys(options)) {
          _found('insufficient-sort-keys');
        }
      case 'AppMoneyText':
        if (listSource) _found('unbatched-list-money');
    }
  }

  bool _usesFewerThanTwoKeys(ListLiteral options) {
    final keys = <String>{};
    for (final element in options.elements) {
      final arguments = switch (element) {
        InstanceCreationExpression(:final argumentList) => argumentList,
        MethodInvocation(:final argumentList) => argumentList,
        _ => null,
      };
      if (arguments == null) return false;
      final key = arguments.arguments
          .whereType<NamedExpression>()
          .where((arg) => arg.name.label.name == 'key')
          .firstOrNull
          ?.expression;
      if (key == null) return false;
      keys.add(key.toSource());
    }
    return keys.length < 2;
  }

  bool _insideText(AstNode node) {
    for (
      AstNode? parent = node.parent;
      parent != null;
      parent = parent.parent
    ) {
      if (parent is MethodInvocation &&
          (parent.methodName.name == 'Text' ||
              parent.methodName.name == 'AppText' ||
              parent.realTarget?.toSource() == 'AppText')) {
        return true;
      }
      if (parent is InstanceCreationExpression &&
          const {
            'Text',
            'AppText',
            'TextSpan',
          }.contains(parent.constructorName.type.name2.lexeme)) {
        return true;
      }
    }
    return false;
  }
}
