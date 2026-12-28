import 'package:flutter_test/flutter_test.dart';

import 'layer_boundary_scan.dart';

void main() {
  test('relative, package, export, conditional and part imports', () {
    const source = 'lib/app/features/finance/payroll/domain/report.dart';
    final found = layerViolations({
      source: '''
import '../data/repo.dart';
export 'package:accounting_software/app/core/access/presentation/view.dart';
import 'base.dart'
  if (dart.library.io) '../presentation/io.dart';
import 'package:flutter/widgets.dart';
import 'package:dio/dio.dart';
part '../data/report_part.dart';
// import '../presentation/ignored.dart';
''',
    });
    expect(found, {
      'domain-layer | $source | lib/app/features/finance/payroll/data/repo.dart': 1,
      'domain-layer | $source | lib/app/core/access/presentation/view.dart': 1,
      'domain-layer | $source | lib/app/features/finance/payroll/presentation/io.dart': 1,
      'domain-framework | $source | package:flutter/widgets.dart': 1,
      'domain-framework | $source | package:dio/dio.dart': 1,
      'domain-layer | $source | lib/app/features/finance/payroll/data/report_part.dart': 1,
    });
  });

  test('data cannot import presentation; UI cannot depend on concrete data', () {
    const data = 'lib/app/features/finance/expenses/data/remote.dart';
    const ui = 'lib/app/features/finance/expenses/presentation/editor.dart';
    final found = layerViolations({
      data: "import '../presentation/expense_keys.dart';",
      ui: '''
import '../data/remote.dart';
import '../domain/expense.dart';
void load(IApiClient client) {
  client.rpc('sample');
  client.post('/rest/v1/rpc/sample');
  // client.rpc('ignored');
  /* IApiClient ignored; */
}
''',
      'lib/app/features/finance/expenses/di/expense_di.dart':
          "import '../data/remote.dart';",
    });
    expect(found, {
      'data-layer | $data | lib/app/features/finance/expenses/presentation/expense_keys.dart': 1,
      'presentation-data | $ui | lib/app/features/finance/expenses/data/remote.dart': 1,
      'presentation-api-client | $ui | IApiClient': 1,
      'presentation-rpc-member | $ui | rpc': 1,
      "presentation-rpc-endpoint | $ui | '/rest/v1/rpc/sample'": 1,
    });
  });

  test('pure domain, UI domain contracts and DI composition stay allowed', () {
    expect(
      layerViolations({
        'lib/app/core/access/domain/rule.dart': '''
import 'dart:collection';
import 'package:equatable/equatable.dart';
import '../models/access_snapshot.dart';
''',
        'lib/app/features/finance/expenses/presentation/ui.dart': '''
import '../domain/expense.dart';
import 'package:flutter/material.dart';
const example = 'IApiClient';
''',
        'lib/app/features/finance/expenses/di/setup.dart':
            "import '../presentation/ui.dart';",
      }),
      isEmpty,
    );
  });

  test('existing debt can neither grow nor leave stale entries', () {
    expect(compareLayerBaseline({'a': 1}, {'a': 1}), isEmpty);
    expect(compareLayerBaseline({'a': 1}, {'a': 2, 'b': 1}), [
      'NEW (1 -> 2): a',
      'NEW (0 -> 1): b',
    ]);
    expect(compareLayerBaseline({'a': 2, 'b': 1}, {'a': 1}), [
      'RETIRE (2 -> 1): a',
      'RETIRE (1 -> 0): b',
    ]);
  });
}
