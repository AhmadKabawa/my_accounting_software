import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_account_models.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_accounts_repository.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_access.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_keys.dart';

class FinancialAccountRow extends Equatable {
  const FinancialAccountRow(this.account, this.balance, this.balanceFailure);
  final FinancialAccount account;
  final FinancialAccountBalance? balance;
  final Failure? balanceFailure;
  @override
  List<Object?> get props => [account, balance, balanceFailure];
}

class FinancialAccountsCubit extends PagedListCubit<
  FinancialAccountRow, FinancialAccountQuery, PagedMutationKind
> {
  FinancialAccountsCubit(
    this.repository, this.access, FlashMessages messages,
  ) : super(initialQuery: const FinancialAccountQuery(), flashMessages: messages);
  final FinancialAccountsRepository repository;
  final FinancialAccountAccess access;

  @override
  Future<Either<Failure, PaginatedResult<FinancialAccountRow>>> fetch(
    FinancialAccountQuery query,
  ) async {
    if (!access.read) return const Left(PermissionFailure());
    final result = await repository.accounts(query);
    return result.fold<
        Future<Either<Failure, PaginatedResult<FinancialAccountRow>>>>(
      (failure) async => Left(failure),
      (rows) async {
        if (!access.read || isClosed) return const Left(PermissionFailure());
        final response = access.seeBalances
            ? await repository.balances(
                rows.items.map((row) => row.id).toList(),
              )
            : const Right<Failure, List<FinancialAccountBalance>>([]);
        if (!access.read || isClosed) return const Left(PermissionFailure());
        final balances = <int, FinancialAccountBalance>{};
        Failure? error;
        if (access.seeBalances) {
          response.fold(
            (failure) => error = failure,
            (values) => balances.addEntries(
              values.map((row) => MapEntry(row.accountId, row)),
            ),
          );
        }
        return Right(PaginatedResult(
          items: [
            for (final row in rows.items)
              FinancialAccountRow(row, balances[row.id], error),
          ],
          totalCount: rows.totalCount,
          currentPage: rows.currentPage,
          totalPages: rows.totalPages,
        ));
      },
    );
  }

  Future<void> setQuery(FinancialAccountQuery query) => applyQueryAndLoad(query);

  Future<Either<Failure, FinancialAccount>> save(
    FinancialAccountDraft draft, {
    FinancialAccount? original,
  }) async {
    if (!access.canWrite(draft.source.branchId) ||
        original != null && !access.canWrite(original.draft.source.branchId)) {
      return const Left(PermissionFailure());
    }
    final result = await repository.save(draft, original: original);
    if (!isClosed && result.isRight()) {
      await reloadAfterMutation(
        original == null ? PagedMutationKind.created : PagedMutationKind.updated,
      );
    }
    return result;
  }

  Future<Either<Failure, Unit>> toggle(FinancialAccount row) async {
    if (!access.canWrite(row.draft.source.branchId)) {
      return const Left(PermissionFailure());
    }
    return runMutation(
      () async => (await repository.setActive(row, !row.active)).map((_) => unit),
      kind: PagedMutationKind.statusChanged,
      successMessage: FinancialAccountKeys.changed,
      rowId: row.id,
    );
  }

  @override
  AppKey get deletedMessageKey => CommonKeys.unknownError;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
  @override
  Future<Either<Failure, Unit>> deleteItem(FinancialAccountRow item) async =>
      const Left(PermissionFailure());
}

