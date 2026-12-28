import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/accounting/domain/ledger_models.dart';
import 'package:accounting_software/app/features/accounting/domain/ledger_query.dart';
import 'package:accounting_software/app/features/accounting/presentation/ledger/ledger_access.dart';
import 'package:accounting_software/app/features/accounting/presentation/ledger/ledger_detail_cubit.dart';
import 'package:accounting_software/app/features/accounting/presentation/ledger/ledger_list_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'ledger_domain_test.dart' show journal;
import 'ledger_test_support.dart';

void main() {
  test('reverse timeout causes readback and refuses duplicate submission', () async {
    final access = await ledgerAccess({LedgerAccess.post});
    addTearDown(access.close);
    final repo = FakeLedgerRepository()..reverseFailure = const NetworkFailure();
    final cubit = JournalDetailCubit(repo, access, 7);
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state, isA<LedgerReady<JournalDetail>>());
    expect((await cubit.reverse('test')).isLeft(), isTrue);
    expect(cubit.ambiguous, isTrue);
    expect((await cubit.reverse('test')).isLeft(), isTrue);
    expect(repo.reverseCalls, 1);
  });

  test('reverse checks permission and source on fresh record', () async {
    final access = await ledgerAccess({const Permission('accounting.view')});
    addTearDown(access.close);
    final repo = FakeLedgerRepository()..entry = journal(sourceId: 2, sourceType: 'SALE');
    final cubit = JournalDetailCubit(repo, access, 7);
    addTearDown(cubit.close);
    expect((await cubit.reverse('test')).isLeft(), isTrue);
    expect(repo.reverseCalls, 0);
  });

  test('source paths require destination permission and selected branch', () async {
    final access = await ledgerAccess({LedgerAccess.post, const Permission('sales.view')});
    addTearDown(access.close);
    expect(LedgerAccess.sourcePath(access, journal(sourceId: 9, sourceType: 'SALE', branch: 1)), '/sales/9');
    expect(LedgerAccess.sourcePath(access, journal(sourceId: 9, sourceType: 'SALES_RETURN', branch: 1)), '/sales/returns/9');
    expect(LedgerAccess.sourcePath(access, journal(sourceId: 9, sourceType: 'PURCHASE', branch: 1)), isNull);
    expect(LedgerAccess.sourcePath(access, journal(sourceId: 9, sourceType: 'SALE', branch: 2)), isNull);
    expect(LedgerAccess.sourcePath(access, journal(sourceId: 9, sourceType: 'TRANSFER_RECEIVE', branch: 1)), isNull);
  });

  test('dual permission and complete draft scope before closing; conflict reload', () async {
    final repo = FakeLedgerRepository();
    final access = await ledgerAccess({LedgerAccess.manage, LedgerAccess.post}, global: true);
    addTearDown(access.close);
    final cubit = PeriodDetailCubit(repo, access, 3);
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.canClose((cubit.state as LedgerReady<PeriodDetailData>).data), isTrue);
    repo.conflict = true;
    expect((await cubit.transition(repo.fiscal, PeriodStatus.closed)).isLeft(), isTrue);
    expect(cubit.state, isA<LedgerReady<PeriodDetailData>>());
    repo.conflict = false;
    expect((await cubit.transition(repo.fiscal, PeriodStatus.closed)).isRight(), isTrue);
    expect((await cubit.transition(repo.fiscal, PeriodStatus.locked)).isRight(), isTrue);
    expect((await cubit.transition(repo.fiscal, PeriodStatus.open)).isLeft(), isTrue);
    expect(repo.transitions, 3);
  });

  test('only manager generates a valid year and returns actual created count', () async {
    final access = await ledgerAccess({LedgerAccess.manage});
    addTearDown(access.close);
    final repo = FakeLedgerRepository();
    final cubit = PeriodListCubit(repo, access, LedgerAccess.periodRead, repo.periods, const LedgerQuery(), FlashMessages());
    addTearDown(cubit.close);
    expect((await cubit.generateYear(null)).isLeft(), isTrue);
    expect((await cubit.generateYear(2026)).getOrElse(() => -1), 12);
    expect(repo.lastYear, 2026);
    expect(repo.yearCalls, 1);
    expect(LedgerAccess.canChangePeriod(access), isFalse);
  });
}
