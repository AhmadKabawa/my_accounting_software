import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_movement.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_payment.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_payment_repository.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_repository.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_draft.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_repository.dart';

class FixtureAccess implements AccessRepository {
  FixtureAccess({Set<Permission>? grants}) : grants = grants ?? {
    Permissions.owner.transactions, Permissions.finance.manage,
    Permissions.finance.payments, Permissions.payment.cancel,
  };
  Set<Permission> grants;
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(AccessSnapshot(
    userId: 'owner-test', username: 'test', email: null, isSuperAdmin: false,
    roles: [], permissions: grants,
    branches: const [
      AccessBranch(id: 1, code: 'A', name: 'Branch A', canView: true, canOperate: true),
      AccessBranch(id: 2, code: 'B', name: 'Branch B', canView: true, canOperate: false),
    ], warehouses: [], posTerminals: [],
  ));
}

Future<AccessCubit> fixtureAccess([FixtureAccess? source]) async {
  final access = AccessCubit(getMyAccess: GetMyAccessUseCase(source ?? FixtureAccess()));
  await access.load(preferredBranchId: 1);
  return access;
}

PaginatedResult<T> fixturePage<T>(List<T> rows) =>
    PaginatedResult(items: rows, totalCount: rows.length, currentPage: 1, totalPages: 1);

final fixtureOwner = Owner(id: 7, draft: OwnerDraft(partyId: 9, percentage: Decimal.parse('25')),
  updatedAt: '2026-12-28T00:00:00Z', party: const PartyIdentity(id: 9, active: true,
    draft: PartyDraft(type: PartyType.person, name: 'Owner Sample', phone: '123', email: 'owner@example.test')));

class FixtureOwners implements OwnerRepository {
  int reads = 0, writes = 0;
  bool empty = false, error = false;
  Completer<Either<Failure, Owner>>? pending, pendingDetail;
  Completer<Either<Failure, PaginatedResult<Owner>>>? pendingList;
  @override
  Future<Either<Failure, PaginatedResult<Owner>>> list(OwnerQuery query) async {
    reads++;
    if (pendingList != null) return await pendingList!.future;
    if (error) return const Left(UnexpectedFailure());
    return Right(fixturePage(empty || query.search.isNotEmpty ? <Owner>[] : [fixtureOwner]));
  }
  @override
  Future<Either<Failure, Owner>> detail(int id) async => pendingDetail != null
    ? await pendingDetail!.future : error ? const Left(UnexpectedFailure()) : Right(fixtureOwner);
  @override
  Future<Either<Failure, Decimal?>> activeShare() async => Right(Decimal.parse('25'));
  @override
  Future<Either<Failure, PaginatedResult<OwnerMovement>>> movements(int partyId, int page, int pageSize) async => Right(fixturePage([
    OwnerMovement(id: 1, branchId: 1, date: DateTime.utc(2026, 12, 28), kind: OwnerMovementKind.contribution,
      status: 'POSTED', reason: 'Capital', lines: [OwnerMovementLine(Money.parse('2', 1), 'Bank', 'USD', 2)]),
  ]));
  @override
  Future<Either<Failure, Owner>> update(Owner original, OwnerDraft draft, {required bool Function() canContinue}) async {
    if (!canContinue()) return const Left(PermissionFailure());
    writes++;
    return pending == null ? Right(fixtureOwner) : await pending!.future;
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const sourceAccount = TransferAccount(id: 1, name: 'Bank USD', currencyId: 1, currencyCode: 'USD',
    decimalPlaces: 2, active: true, branchId: 1, glAccountId: 5);
const destinationAccount = TransferAccount(id: 2, name: 'Bank EUR', currencyId: 2, currencyCode: 'EUR',
    decimalPlaces: 2, active: true, branchId: 1, glAccountId: 6);
final fixtureTransfer = MoneyTransfer(id: 15, from: TransferLeg(1, Decimal.parse('10'), sourceAccount),
  to: TransferLeg(2, Decimal.parse('9'), destinationAccount), date: DateTime.utc(2026, 12, 28),
  status: TransferStatus.draft, updatedAt: '2026-12-28T00:00:00Z');
final fixtureTransferDraft = TransferDraft(fromAccount: sourceAccount, toAccount: destinationAccount,
  sent: Money.parse('10', 1), received: Money.parse('9', 2), date: fixtureTransfer.date);

class FixtureTransfers implements TransferRepository {
  int writes = 0, posts = 0, reads = 0;
  MoneyTransfer record = fixtureTransfer;
  MoneyTransfer? opposite;
  int reversals = 0;
  String? reason;
  Completer<Either<Failure, int>>? reversing;

  @override
  Future<Either<Failure, int>> reverse(
    int id,
    String reason, {
    required bool Function() canContinue,
  }) async {
    if (!canContinue()) return const Left(PermissionFailure());
    reversals++;
    this.reason = reason;
    return reversing == null ? const Right(16) : await reversing!.future;
  }

  bool empty = false, error = false;
  Completer<Either<Failure, MoneyTransfer>>? pending, pendingDetail;
  Completer<Either<Failure, PaginatedResult<MoneyTransfer>>>? pendingList;
  @override
  Future<Either<Failure, PaginatedResult<MoneyTransfer>>> list(TransferQuery query) async {
    reads++;
    if (pendingList != null) return await pendingList!.future;
    if (error) return const Left(UnexpectedFailure());
    return Right(fixturePage(empty || query.search.isNotEmpty ? <MoneyTransfer>[] : [fixtureTransfer]));
  }
  @override
  Future<Either<Failure, MoneyTransfer>> detail(int id) async => pendingDetail != null
      ? await pendingDetail!.future : error ? const Left(UnexpectedFailure()) : Right(record);
  @override
  Future<Either<Failure, MoneyTransfer?>> reversal(int originalId) async =>
      Right(opposite);
  @override
  Future<Either<Failure, PaginatedResult<TransferAccount>>> accounts(String search, int page,
    {bool activeOnly = true, bool readBalances = false}) async =>
      Right(fixturePage([sourceAccount, destinationAccount]));
  @override
  Future<Either<Failure, MoneyTransfer>> saveDraft(TransferDraft draft, {MoneyTransfer? original}) async {
    writes++;
    return pending == null ? Right(fixtureTransfer) : await pending!.future;
  }
  @override
  Future<Either<Failure, TransferPostReceipt>> post(int id, {required bool Function() canContinue}) async {
    if (!canContinue()) return const Left(PermissionFailure());
    posts++;
    return Right(TransferPostReceipt(id: id));
  }
}

class FixtureOwnerPayments implements OwnerPaymentRepository {
  int writes = 0;
  Completer<Either<Failure, int>>? pending;
  @override
  Future<Either<Failure, PaginatedResult<OwnerPaymentReason>>> reasons(OwnerMovementKind kind, String search, int page) async =>
    Right(fixturePage([OwnerPaymentReason(3, 'Capital', kind, 6)]));
  @override
  Future<Either<Failure, PaginatedResult<OwnerBankAccount>>> accounts(int branchId, String search, int page) async =>
    Right(fixturePage([const OwnerBankAccount(1, 'Bank USD', 1, 'USD', 2, 1, 5)]));
  @override
  Future<Either<Failure, int>> createAndPost(OwnerPaymentDraft draft, {required bool Function() canContinue}) async {
    if (!canContinue()) return const Left(PermissionFailure());
    writes++;
    final result = pending == null ? const Right<Failure, int>(8) : await pending!.future;
    return canContinue() ? result : const Left(PermissionFailure());
  }
  @override
  Future<Either<Failure, Unit>> reverse(int paymentId, String reason, {required bool Function() canContinue}) async =>
    canContinue() ? const Right(unit) : const Left(PermissionFailure());
}
