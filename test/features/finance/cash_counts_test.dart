import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/screen_matrix.dart';
import '../../core/network/api_client_test.dart' show clientFor;
import 'package:accounting_software/app/features/finance/cash_counts/data/cash_remote.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/features/finance/cash_counts/domain/cash.dart';
import 'package:accounting_software/app/features/finance/cash_counts/presentation/cash_detail.dart';

final account = CashAccount(
  1,
  'Till',
  2,
  'USD',
  MoneyRounding(decimalPlaces: 2),
);
CashCountRecord draft([String reason = 'short']) => CashCountRecord(
  0,
  account,
  DateTime.utc(2026),
  'DRAFT',
  Money.parse('100', 2),
  account.parse('99.004')!,
  reason,
  false,
);

class _Repo implements CashCountRepository {
  int writes = 0;
  bool changed = false;
  CashCountRecord? saved;
  @override
  Future<Money> balance(int branch, CashAccount a) async =>
      Money.parse(changed ? '101' : '100', 2);
  @override
  Future<void> create(CashCountRecord row, String user) async {
    writes++;
    saved = row;
    throw const NetworkFailure();
  }

  @override
  Future<CashCountRecord?> find(int branch, CashCountRecord row) async => saved;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('cash draft insert accepts an empty REST response', () async {
    final repository = CashRemote(clientFor('', status: 201));
    await repository.create(draft(), 'user-id');
  });

  test(
    'rejects missing access, missing reason and balance drift, recovers one write',
    () async {
      final repo = _Repo();
      bool allowed = false;
      final change = SubmitCount(repo, 1, 'u', () => allowed);
      await expectLater(change(draft()), throwsA(isA<PermissionFailure>()));
      allowed = true;
      await expectLater(change(draft('')), throwsA(isA<ValidationFailure>()));
      repo.changed = true;
      await expectLater(change(draft()), throwsA(isA<RecountRequired>()));
      repo.changed = false;
      final row = draft();
      expect(await Future.wait([change(row), change(row)]), [row, null]);
      expect(repo.writes, 1);
      expect(row.counted, Money.parse('99', 2));
    },
  );
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final rtl in [true, false]) {
      testWidgets('layout $width rtl=$rtl', (tester) async {
        await pumpScreenMatrix(
          tester,
          width: width,
          direction: rtl ? TextDirection.rtl : TextDirection.ltr,
          dark: rtl,
          home: Scaffold(
            body: SingleChildScrollView(child: CashSummary(draft())),
          ),
        );
      });
    }
  }
}
