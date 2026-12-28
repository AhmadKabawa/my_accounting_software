import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/inventory/data/inventory_repository.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_models.dart';

class InventoryCubit
    extends PagedListCubit<StockRow, InventoryQuery, PagedMutationKind> {
  InventoryCubit(
    this.repository,
    this.access,
    this.options,
    FlashMessages messages, {
    int? variant,
  }) : super(
         initialQuery: InventoryQuery(
           history: variant != null,
           variant: variant,
         ),
         flashMessages: messages,
       );
  final InventoryRepository repository;
  final AccessCubit access;
  final StockLookups options;
  InventoryScope get scope =>
      InventoryScope(access.state.isReady ? access.state.snapshot : null);
  int? lowCount;
  String? summary;
  @override
  Future<Either<Failure, PaginatedResult<StockRow>>> fetch(
    InventoryQuery query,
  ) async {
    final current = scope;
    final selectedBranch = access.state.selectedBranchId;
    bool allowed() =>
        !isClosed &&
        access.state.isReady &&
        access.state.selectedBranchId == selectedBranch &&
        scope == current;
    final result = await repository.read(query, current, options);
    if (!allowed()) return const Left(PermissionFailure());
    if (result.isLeft()) return result;
    if (query.history) {
      final record = await repository.summary(query.variant!, current);
      if (!allowed()) return const Left(PermissionFailure());
      if (record.isLeft())
        return record.map((_) => throw StateError('unreachable'));
      summary = record.getOrElse(() => '');
      if (current.canSeeCosts) {
        final costs = await repository.costs(
          current,
          result.getOrElse(() => throw StateError('unreachable')).items,
          allowed,
        );
        if (!allowed()) return const Left(PermissionFailure());
        if (costs.isLeft())
          return costs.map((_) => throw StateError('unreachable'));
        final values = costs.getOrElse(() => {});
        return result.map(
          (p) => p.copyWith(
            items: [
              for (final row in p.items)
                {...row, 'display_cost': values[row['id']]},
            ],
          ),
        );
      }
    } else {
      final low = query.tab == StockTab.low
          ? result
          : await repository.read(
              query.change(tab: StockTab.low, pageSize: 1),
              current,
              options,
            );
      if (!allowed()) return const Left(PermissionFailure());
      lowCount = low.fold(
        (_) => null,
        (p) => p.totalIsExact ? p.totalCount : null,
      );
    }
    return result;
  }

  @override
  void applyQuery(InventoryQuery query) {
    if (query.withPage(1) != state.query.withPage(1)) {
      lowCount = null;
      emit(state.copyWith(query: query, clearResult: true, clearFailure: true));
    } else {
      super.applyQuery(query);
    }
  }

  Future<void> setQuery(InventoryQuery query) => applyQueryAndLoad(query);

  Future<void> setSort(String? key, bool ascending) => setQuery(
    state.query.change(
      sort: StockSort.values.where((value) => value.name == key).firstOrNull,
      clearSort: key == null,
      ascending: ascending,
    ),
  );

  Future<List<int?>> counts(InventoryQuery query) async {
    final current = scope;
    final selectedBranch = access.state.selectedBranchId;
    final seed = query.change(pageSize: 1, clearSort: true);
    final totals = await Future.wait([
      for (final filter
          in query.history
              ? StockDirection.values
              : [StockTab.low, StockTab.transit])
        repository
            .read(
              switch (filter) {
                final StockDirection direction => seed.change(
                  direction: direction,
                ),
                final StockTab tab => seed.change(tab: tab),
                _ => seed,
              },
              current,
              options,
            )
            .then(
              (result) => result.fold(
                (_) => null,
                (page) => page.totalIsExact ? page.totalCount : null,
              ),
            ),
    ]);
    return !isClosed &&
            access.state.isReady &&
            access.state.selectedBranchId == selectedBranch &&
            scope == current
        ? totals
        : List<int?>.filled(2, null);
  }

  @override
  Future<Either<Failure, Unit>> deleteItem(StockRow item) async =>
      const Left(PermissionFailure());
  @override
  AppKey get deletedMessageKey => CommonKeys.unknownError;
  @override
  PagedMutationKind buildMutationEffect(PagedMutationKind kind) => kind;
}
