import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/screen_matrix.dart';
import 'package:dartz/dartz.dart' show Either, Right;
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/finance/opening_balances/domain/opening_models.dart';
import 'package:accounting_software/app/features/finance/opening_balances/domain/opening_repository.dart';
import 'package:accounting_software/app/features/finance/opening_balances/presentation/opening_access.dart';
import 'package:accounting_software/app/features/finance/opening_balances/presentation/opening_approval.dart';
import 'package:accounting_software/app/features/finance/opening_balances/presentation/opening_cubit.dart';
import './opening_balances/opening_fixture.dart';

const ready = OpeningReadiness(
  ready: true,
  snapshot: 'rev',
  requireCostOnSale: false,
  variantsTotal: 2,
  variantsWithoutCost: 0,
  variantsWithStockWithoutCost: 0,
  financialAccountsWithoutOpening: 0,
  openingStockMovements: 1,
);

class _Signoff extends OpeningFixture implements OpeningSignoff {
  int writes = 0;
  @override
  Future<Either<Failure, OpeningReadiness>> readiness(OpeningRead read) async {
    readinessReads++;
    return const Right(ready);
  }

  @override
  Future<void> approve(int? branch, String snapshot, String evidence) async {
    writes++;
    expect(snapshot, 'rev');
  }

  @override
  Future<void> policy(int? branch, bool enabled) async {
    throw OpeningNotReady();
  }
}

OpeningCubit flow(_Signoff repo, {bool authorized = true}) => OpeningCubit(
  repo,
  OpeningScope(
    user: 'u',
    branch: 1,
    settings: true,
    accounting: authorized,
    canOperate: true,
    steps: {OpeningStep.readiness},
    warehouses: {},
  ),
)..readiness = ready;
void main() {
  test(
    'manual review, permissions, one approval and refresh after stale policy',
    () async {
      final repo = _Signoff();
      Future<void> approve(OpeningCubit c) =>
          c.signoff(ready, checks: {0, 1, 2}, reference: 'ref');
      await approve(flow(repo, authorized: false));
      final c = flow(repo);
      await c.signoff(ready, checks: {0}, reference: 'ref');
      expect(repo.writes, 0);
      await Future.wait([approve(c), approve(c)]);
      expect(repo.writes, 1);
      await c.signoff(ready, policy: true);
      expect(c.signoffSuccess, isFalse);
      expect(repo.readinessReads, 2);
      await c.close();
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
            body: SingleChildScrollView(
              child: OpeningApproval(flow: flow(_Signoff()), data: ready),
            ),
          ),
        );
      });
    }
  }
}
