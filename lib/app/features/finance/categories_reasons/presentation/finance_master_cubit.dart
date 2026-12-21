import 'package:dartz/dartz.dart' hide State;
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_repository.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';

class FinanceMasterCubit extends PagedListCubit<
    FinanceMasterRow,
    FinanceMasterQuery,
    PagedMutationKind> {
  FinanceMasterCubit(
    this.repository,
    this.access,
    FlashMessages messages, {
    FinanceMasterKind initialKind = FinanceMasterKind.expenseCategory,
    String initialSearch = '',
  }) : super(
        initialQuery: FinanceMasterQuery(
          kind: initialKind,
          search: initialSearch,
        ),
        flashMessages: messages,
      );

  final FinanceMasterRepository repository;
  final AccessCubit access;

  bool get canManage =>
      access.state.isReady &&
      access.canAny([
        Permissions.finance.manage,
        Permissions.accounting.manage,
      ]);

  @override
  Future<Either<Failure, PaginatedResult<FinanceMasterRow>>> fetch(
    FinanceMasterQuery query,
  ) => repository.page(query);

  /// No server usage/canDelete contract exists, so deletion fails closed.
  bool canDelete(FinanceMasterRow row) => false;

  @override
  Future<Either<Failure, Unit>> deleteItem(FinanceMasterRow row) async =>
      const Left(ValidationFailure());

  @override
  AppKey get deletedMessageKey => CommonKeys.save;

  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;

  Future<void> setKind(FinanceMasterKind kind) {
    final current = state.query;
    return applyQueryAndLoad(
      FinanceMasterQuery(
        kind: kind,
        search: current.search,
        pageSize: current.pageSize,
      ),
    );
  }

  Future<void> setQuery(FinanceMasterQuery query) =>
      applyQueryAndLoad(query);

  Future<Either<Failure, FinanceMasterRow>> save(
    FinanceMasterDraft draft, {
    FinanceMasterRow? original,
  }) async {
    if (!canManage) return const Left(PermissionFailure());
    final result = await repository.save(draft, original: original);
    if (!isClosed && result.isRight()) {
      await reloadAfterMutation(
        original == null
            ? PagedMutationKind.created
            : PagedMutationKind.updated,
      );
    }
    return result;
  }

  Future<Either<Failure, Unit>> toggle(FinanceMasterRow row) => setActive(row, !row.active);

  Future<Either<Failure, Unit>> setActive(FinanceMasterRow row, bool active) async {
    if (!canManage) return const Left(PermissionFailure());
    return runMutation(
      () => repository
          .setActive(row, active)
          .then((result) => result.map((_) => unit)),
      kind: PagedMutationKind.statusChanged,
      successMessage: FinanceMasterKeys.changed,
      rowId: row.id,
    );
  }
}
