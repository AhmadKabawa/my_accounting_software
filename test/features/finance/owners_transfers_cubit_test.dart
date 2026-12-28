import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_editor_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_payment.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_movement.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_payment_cubit.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_list_cubit.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_editor_cubit.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_list_cubit.dart';
import 'owners_transfers_fixtures.dart';

void main() {
  test('owner editor prevents duplicate update and keeps equivalent permissions', () async {
    final auth = FixtureAccess();
    final access = await fixtureAccess(auth);
    final repo = FixtureOwners()..pending = Completer<Either<Failure, Owner>>();
    final editor = OwnerEditorCubit(repo, access, fixtureOwner);
    expect(editor.allowed, isTrue);
    final first = editor.save(fixtureOwner.draft);
    expect(editor.state.busy, isTrue);
    expect((await editor.save(fixtureOwner.draft)).isLeft(), isTrue);
    await access.retry();
    expect(editor.allowed, isTrue);
    repo.pending!.complete(Right(fixtureOwner));
    expect((await first).isRight(), isTrue);
    expect(repo.writes, 1);
    expect(editor.allowed, isFalse);
    await editor.close();
    await access.close();
  });
  test('owner permissions are separate from finance and read-only never mutates', () async {
    final auth = FixtureAccess(grants: {Permissions.accounting.view});
    final access = await fixtureAccess(auth);
    final repo = FixtureOwners();
    final list = OwnerListCubit(repo, access, FlashMessages());
    await list.load();
    expect(repo.reads, 1);
    expect((await list.setActive(fixtureOwner, false)).isLeft(), isTrue);
    expect(repo.writes, 0);
    expect(OwnerPaymentCubit.canStart(access, fixtureOwner), isFalse);
    await list.close();
    await access.close();
  });
  test('owner payment blocks duplicate and lost branch scope', () async {
    final access = await fixtureAccess();
    final repo = FixtureOwnerPayments()..pending = Completer<Either<Failure, int>>();
    final cubit = OwnerPaymentCubit(repo, access, fixtureOwner);
    final draft = OwnerPaymentDraft(ownerId: 7, partyId: 9, branchId: 1, kind: OwnerMovementKind.withdrawal,
      date: DateTime.utc(2026), reason: const OwnerPaymentReason(3, 'Capital', OwnerMovementKind.withdrawal, 6),
      account: const OwnerBankAccount(1, 'Bank USD', 1, 'USD', 2, 1, 5),
      amount: Money.parse('2', 1), method: OwnerPaymentMethod.bankTransfer);
    final first = cubit.submit(draft);
    expect((await cubit.submit(draft)).isLeft(), isTrue);
    await access.selectBranch(2);
    repo.pending!.complete(const Right(8));
    expect((await first).isLeft(), isTrue);
    expect(repo.writes, 1);
    expect(cubit.canSubmit(1), isFalse);
    await cubit.close();
    await access.close();
  });
  test('transfer does not post after branch scope changes during save', () async {
    final access = await fixtureAccess();
    final repo = FixtureTransfers()..pending = Completer<Either<Failure, MoneyTransfer>>();
    final cubit = TransferEditorCubit(repo, access, null);
    final first = cubit.post(fixtureTransferDraft);
    expect((await cubit.post(fixtureTransferDraft)).isLeft(), isTrue);
    await access.selectBranch(2);
    repo.pending!.complete(Right(fixtureTransfer));
    expect((await first).isLeft(), isTrue);
    expect(repo.writes, 1);
    expect(repo.posts, 0);
    await cubit.close();
    await access.close();
  });
  test('transfer finance.view is read-only and unprivileged user cannot fetch', () async {
    final auth = FixtureAccess(grants: {Permissions.finance.view});
    final access = await fixtureAccess(auth);
    final repo = FixtureTransfers();
    final list = TransferListCubit(repo, access, FlashMessages());
    await list.load();
    final editor = TransferEditorCubit(repo, access, null);
    expect((await editor.save(fixtureTransferDraft)).isLeft(), isTrue);
    expect(repo.writes, 0);
    auth.grants = {};
    await access.retry();
    expect((await list.fetch(const TransferQuery())).isLeft(), isTrue);
    await editor.close();
    await list.close();
    await access.close();
  });
}
