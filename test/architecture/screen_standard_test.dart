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
      'summary-disabled': 1,
      'search-disabled': 1,
      'empty-sort': 1,
      'unbatched-list-money': 1,
      'plain-money-text': 1,
    });
  });

  test('new screen standard deviations require a documented record', () {
    final actual = <String, int>{
      for (final entry in readFeatureSources().entries.where(
        (entry) => isPresentation(entry.key),
      ))
        for (final finding in _scan(entry.key, entry.value).entries)
          '${entry.key}|${finding.key}': finding.value,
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
  final visitor = _StandardVisitor(listSource);
  parseString(content: source, throwIfDiagnostics: false).unit.accept(visitor);
  return visitor.findings;
}

class _StandardVisitor extends RecursiveAstVisitor<void> {
  _StandardVisitor(this.listSource);

  final bool listSource;
  final findings = <String, int>{};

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
      case 'CrudCapabilities':
        if (named['showSearch'] case BooleanLiteral(value: false))
          _found('search-disabled');
        if (named['showStats'] case BooleanLiteral(value: false))
          _found('summary-disabled');
      case 'CrudSortConfig':
        final apply = named['apply'];
        final options = named['options'];
        if ((apply is FunctionExpression &&
                apply.body is BlockFunctionBody &&
                (apply.body as BlockFunctionBody).block.statements.isEmpty) ||
            (options is ListLiteral && options.elements.isEmpty)) {
          _found('empty-sort');
        }
      case 'AppMoneyText':
        if (listSource) _found('unbatched-list-money');
    }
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
