import 'dart:async';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_common.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_settings_models.dart';
import 'package:accounting_software/app/features/sales_portal/domain/portal_settings_repository.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/cubit/portal_settings_cubit.dart';
import 'package:accounting_software/app/features/sales_portal/presentation/localization/portal_keys.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

PortalSettings policy(int branch, {int hours = 12, bool editable = true}) =>
    PortalSettings(
      branchId: branch,
      canEdit: editable,
      updatedAt: '2026-12-30T00:00:00.123400+00:00',
      values: PortalSettingsValues(
        stockDisplay: PortalStockDisplay.exact,
        lowStockThreshold: 3,
        otherBranches: true,
        showUnavailable: false,
        customerModePrice: false,
        customerModeStock: PortalStockDisplay.hidden,
        orderExpiryHours: hours,
      ),
    );

class Fixture implements PortalSettingsRepository {
  PortalSettings current = policy(7);
  final reply = Completer<Either<Failure, PortalSettings>>();
  int writes = 0;
  int reads = 0;

  @override
  Future<Either<Failure, PortalSettings>> settings(int branchId) async {
    reads++;
    return Right(current);
  }

  @override
  Future<Either<Failure, PortalSettings>> save(
    int branchId,
    PortalSettingsValues values, {
    String? expectedUpdatedAt,
    PortalSettingsValues? original,
  }) {
    writes++;
    expect(branchId, current.branchId);
    expect(expectedUpdatedAt, current.updatedAt);
    expect(values.changesFrom(original), {'order_expiry_hours': 24});
    return reply.future;
  }
}

void main() {
  test('read-only and wrong-branch replies cannot save', () async {
    final repo = Fixture()..current = policy(8, editable: false);
    final c = PortalSettingsCubit(repo, 8);
    addTearDown(c.close);
    await c.read();
    c.edit('order_expiry_hours', '24');
    expect(c.state.edits, isEmpty);
    repo.current = policy(7);
    await c.read();
    expect(c.state.stale, isTrue);
    await c.save();
    expect(repo.writes, 0);
  });

  for (final committed in [false, true]) {
    test('reconcile without resubmitting, committed=$committed', () async {
      final repo = Fixture();
      final c = PortalSettingsCubit(repo, 7);
      addTearDown(c.close);
      await c.read();
      c.edit('order_expiry_hours', '169');
      await c.save();
      expect(repo.writes, 0);
      c.edit('order_expiry_hours', '24');
      final pending = c.save();
      await c.save();
      repo.current = policy(7, hours: committed ? 24 : 36);
      repo.reply.complete(
        committed
            ? const Left(NetworkFailure())
            : const Left(PortalRuleFailure(PortalReason.settingsChanged)),
      );
      await pending;
      expect(repo.writes, 1);
      expect(repo.reads, 2);
      expect(c.draft.orderExpiryHours, 24);
      expect(c.state.edits.isEmpty, committed);
      expect(
        c.state.notice,
        committed ? PortalKeys.savedPolicy : PortalKeys.reviewPolicy,
      );
    });
  }
}
