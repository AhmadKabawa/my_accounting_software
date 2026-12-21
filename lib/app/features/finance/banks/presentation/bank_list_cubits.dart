import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/domain/banks_repository.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_access.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';

abstract class BankPagedCubit<T>
    extends PagedListCubit<T, BankQuery, PagedMutationKind> {
  BankPagedCubit(this.repository, this.access, FlashMessages messages)
    : super(initialQuery: const BankQuery(), flashMessages: messages);

  final BanksRepository repository;
  final BankAccess access;

  Future<void> setQuery(BankQuery query) => applyQueryAndLoad(query);

  @override
  AppKey get deletedMessageKey => CommonKeys.unknownError;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
  @override
  Future<Either<Failure, Unit>> deleteItem(T item) async =>
      const Left(PermissionFailure());
}

class BanksListCubit extends BankPagedCubit<Bank> {
  BanksListCubit(super.repository, super.access, super.messages);

  @override
  Future<Either<Failure, PaginatedResult<Bank>>> fetch(BankQuery query) async {
    if (!access.ready) return const Left(PermissionFailure());
    return repository.banks(query);
  }

  /// No server usage/canDelete contract exists, so deletion fails closed.
  bool canDelete(Bank bank) => false;

  Future<Either<Failure, Bank>> save(BankDraft draft, {int? id}) async {
    if (!access.manageBanks) return const Left(PermissionFailure());
    final response = await repository.saveBank(draft, id: id);
    if (response.isRight() && !isClosed) {
      await reloadAfterMutation(
        id == null ? PagedMutationKind.created : PagedMutationKind.updated,
      );
    }
    return response;
  }

  Future<Either<Failure, Unit>> toggle(Bank bank) => setActive(bank, !bank.active);

  Future<Either<Failure, Unit>> setActive(Bank bank, bool active) async {
    if (!access.manageBanks) return const Left(PermissionFailure());
    return runMutation(
      () async => (await repository.setBankActive(bank, active))
          .map((_) => unit),
      kind: PagedMutationKind.statusChanged,
      successMessage: BankKeys.statusSaved,
      rowId: bank.id,
    );
  }
}

class BankAccountsCubit extends BankPagedCubit<BankAccount> {
  BankAccountsCubit(
    super.repository, super.access, super.messages, this.bank,
  );

  final Bank bank;
  @override
  Future<Either<Failure, PaginatedResult<BankAccount>>> fetch(
    BankQuery query,
  ) async {
    if (!access.readAccounts) return const Left(PermissionFailure());
    return repository.accounts(bank.id, query);
  }

  Future<Either<Failure, BankAccount>> save(
    BankAccountDraft draft, {
    BankAccount? original,
  }) async {
    if (!access.canWriteAccount(draft.branchId) ||
        draft.bankId != bank.id ||
        original != null && original.draft.bankId != bank.id ||
        original == null && !bank.active) {
      return const Left(PermissionFailure());
    }
    final response = await repository.saveAccount(draft, original: original);
    if (response.isRight() && !isClosed) {
      await reloadAfterMutation(
        original == null
            ? PagedMutationKind.created
            : PagedMutationKind.updated,
      );
    }
    return response;
  }

  Future<Either<Failure, Unit>> toggle(BankAccount row) => setActive(row, !row.active);

  Future<Either<Failure, Unit>> setActive(BankAccount row, bool active) async {
    if (!access.canWriteAccount(row.draft.branchId) ||
        row.draft.bankId != bank.id) {
      return const Left(PermissionFailure());
    }
    return runMutation(
      () async => (await repository.setAccountActive(row, active))
          .map((_) => unit),
      kind: PagedMutationKind.statusChanged,
      successMessage: BankKeys.statusSaved,
      rowId: row.id,
    );
  }
}

