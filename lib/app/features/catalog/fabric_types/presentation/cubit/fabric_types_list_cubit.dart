import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/foundation/types/bulk_result.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/domain/entity/fabric_type.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/domain/entity/fabric_type_list_query.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/domain/usecase/get_fabric_types_use_case.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/domain/usecase/set_fabric_type_active_use_case.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/domain/usecase/delete_fabric_type_use_case.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/presentation/localization/fabric_types_keys.dart';
import 'package:accounting_software/app/features/catalog/fabric_types/presentation/cubit/fabric_types_list_effect.dart';

class FabricTypesListCubit
    extends
        PagedListCubit<
          CatalogFabricType,
          FabricTypeListQuery,
          FabricTypesListEffect
        > {
  FabricTypesListCubit({
    required GetFabricTypesUseCase getItems,
    required SetFabricTypeActiveUseCase setActive,
    required DeleteFabricTypeUseCase deleteItem,
    required super.flashMessages,
  }) : _get = getItems,
       _set = setActive,
       _delete = deleteItem,
       super(
         initialQuery: const FabricTypeListQuery(
           page: AppConfig.defaultPage,
           pageSize: AppConfig.defaultPageSize,
         ),
       );
  final GetFabricTypesUseCase _get;
  final SetFabricTypeActiveUseCase _set;
  final DeleteFabricTypeUseCase _delete;
  @override
  Future<Either<Failure, PagedResult<CatalogFabricType>>> fetch(
    FabricTypeListQuery query,
  ) => _get(query);
  @override
  Future<Either<Failure, Unit>> deleteItem(CatalogFabricType item) =>
      _delete(DeleteFabricTypeParams(item.id));
  @override
  AppKey get deletedMessageKey => FabricTypesKeys.deleted;
  @override
  FabricTypesListEffect buildMutationEffect(PagedMutationKind kind) =>
      FabricTypesMutatedEffect(switch (kind) {
        PagedMutationKind.created => FabricTypesMutationKind.created,
        PagedMutationKind.updated => FabricTypesMutationKind.updated,
        PagedMutationKind.statusChanged =>
          FabricTypesMutationKind.statusChanged,
        PagedMutationKind.deleted => FabricTypesMutationKind.deleted,
      });
  Future<List<int?>> countByStatus(FabricTypeListQuery query) => Future.wait([
    for (final status in [
      FabricTypeStatusFilter.active,
      FabricTypeStatusFilter.inactive,
    ])
      fetch(query.copyWith(status: status, page: 1, pageSize: 1)).then(
        (result) => result.fold(
          (_) => null,
          (page) => page.totalIsExact ? page.totalCount : null,
        ),
      ),
  ]);

  Future<void> setStatus(FabricTypeStatusFilter value) =>
      applyQueryAndLoad(state.query.copyWith(status: value, page: 1));
  Future<void> setSort(FabricTypeSortField field, bool ascending) =>
      applyQueryAndLoad(state.query.withSort(field, ascending));
  Future<void> setSorts(List<FabricTypeSort> sorts) =>
      applyQueryAndLoad(state.query.withSorts(sorts));
  Future<void> setCategory(FabricCategory? value) => applyQueryAndLoad(
    state.query.copyWith(
      category: value,
      clearCategory: value == null,
      page: 1,
    ),
  );
  Future<Either<Failure, Unit>> activate(int id) => runMutation(
    () => _set(SetFabricTypeActiveParams(id: id, isActive: true)),
    kind: PagedMutationKind.statusChanged,
    successMessage: FabricTypesKeys.statusUpdated,
    flashFailure: true,
    rowId: id,
  );
  Future<Either<Failure, Unit>> deactivate(int id) => runMutation(
    () => _set(SetFabricTypeActiveParams(id: id, isActive: false)),
    kind: PagedMutationKind.statusChanged,
    successMessage: FabricTypesKeys.statusUpdated,
    flashFailure: true,
    rowId: id,
  );
  Future<BulkResult<CatalogFabricType>> bulkActivate(
    Iterable<CatalogFabricType> items,
  ) => runBulk(
    items: items,
    action: (item) =>
        _set(SetFabricTypeActiveParams(id: item.id, isActive: true)),
    kind: PagedMutationKind.statusChanged,
    successMessage: FabricTypesKeys.statusUpdated,
  );
  Future<BulkResult<CatalogFabricType>> bulkDeactivate(
    Iterable<CatalogFabricType> items,
  ) => runBulk(
    items: items,
    action: (item) =>
        _set(SetFabricTypeActiveParams(id: item.id, isActive: false)),
    kind: PagedMutationKind.statusChanged,
    successMessage: FabricTypesKeys.statusUpdated,
  );
  Future<BulkResult<CatalogFabricType>> bulkDelete(
    Iterable<CatalogFabricType> items,
  ) => runBulk(
    items: items,
    action: (item) => _delete(DeleteFabricTypeParams(item.id)),
    kind: PagedMutationKind.deleted,
    successMessage: FabricTypesKeys.deleted,
  );
  Future<void> onSaved({required bool isNew}) => reloadAfterMutation(
    isNew ? PagedMutationKind.created : PagedMutationKind.updated,
  );
}
