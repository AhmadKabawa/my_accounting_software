import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashboxes_repository.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_access.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';

abstract class CashboxPagedCubit<T>
    extends PagedListCubit<T, CashboxQuery, PagedMutationKind> {
  CashboxPagedCubit(this.repository, this.access, FlashMessages messages)
    : super(initialQuery: const CashboxQuery(), flashMessages: messages);
  final CashboxesRepository repository;
  final CashboxAccess access;

  Future<void> setQuery(CashboxQuery query) => applyQueryAndLoad(query);

  @override
  AppKey get deletedMessageKey => CommonKeys.unknownError;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
  @override
  Future<Either<Failure, Unit>> deleteItem(T item) async =>
      const Left(PermissionFailure());
}

class CashboxesListCubit extends CashboxPagedCubit<Cashbox> {
  CashboxesListCubit(super.repository, super.access, super.messages);

  @override
  Future<Either<Failure, PaginatedResult<Cashbox>>> fetch(
    CashboxQuery query,
  ) async {
    if (!access.canRead) return const Left(PermissionFailure());
    return repository.cashboxes(query);
  }

  Future<Either<Failure, Cashbox>> save(
    CashboxDraft draft, {
    Cashbox? original,
  }) async {
    if (!access.canWriteBranch(draft.branchId) ||
        original != null && !access.canWriteBranch(original.draft.branchId)) {
      return const Left(PermissionFailure());
    }
    final result = await repository.save(draft, original: original);
    if (result.isRight() && !isClosed) {
      await reloadAfterMutation(
        original == null
            ? PagedMutationKind.created
            : PagedMutationKind.updated,
      );
    }
    return result;
  }

  Future<Either<Failure, Unit>> toggle(Cashbox row) async {
    if (!access.canWriteBranch(row.draft.branchId)) {
      return const Left(PermissionFailure());
    }
    return runMutation(
      () async =>
          (await repository.setActive(row, !row.active)).map((_) => unit),
      kind: PagedMutationKind.statusChanged,
      successMessage: CashboxKeys.statusSaved,
      rowId: row.id,
    );
  }
}

class CashboxCurrenciesCubit extends CashboxPagedCubit<CashboxCurrency> {
  CashboxCurrenciesCubit(
    super.repository,
    super.access,
    super.messages,
    this.cashbox,
  );
  final Cashbox cashbox;

  @override
  Future<Either<Failure, PaginatedResult<CashboxCurrency>>> fetch(
    CashboxQuery query,
  ) async {
    if (!access.canReadBranch(cashbox.draft.branchId)) {
      return const Left(PermissionFailure());
    }
    return repository.currencies(cashbox.id, query);
  }

  Future<void> setCurrencySort(String? key, bool ascending) => setQuery(
    state.query.copyWith(
      page: 1,
      sort: SortCriteria.single(
        key == 'currencyCode' ? CashboxSort.currencyCode : CashboxSort.name,
        direction: ascending
            ? SortDirection.ascending
            : SortDirection.descending,
      ),
    ),
  );

  Future<List<int?>> currencyCounts(CashboxQuery query) => Future.wait([
    for (final active in [true, false])
      fetch(query.copyWith(active: active, page: 1, pageSize: 1)).then(
        (result) => result.fold(
          (_) => null,
          (page) => page.totalIsExact ? page.totalCount : null,
        ),
      ),
  ]);

  Future<Either<Failure, CashboxCurrency>> add(int currencyId) async {
    if (!access.canWriteBranch(cashbox.draft.branchId) || !cashbox.active) {
      return const Left(PermissionFailure());
    }
    final result = await repository.addCurrency(cashbox.id, currencyId);
    if (result.isRight() && !isClosed) {
      await reloadAfterMutation(PagedMutationKind.created);
    }
    return result;
  }

  Future<Either<Failure, Unit>> toggle(CashboxCurrency row) async {
    if (!access.canWriteBranch(cashbox.draft.branchId) ||
        row.cashboxId != cashbox.id)
      return const Left(PermissionFailure());
    return runMutation(
      () async => (await repository.setCurrencyActive(
        row,
        !row.active,
      )).map((_) => unit),
      kind: PagedMutationKind.statusChanged,
      successMessage: CashboxKeys.statusSaved,
      rowId: row.id,
    );
  }
}
