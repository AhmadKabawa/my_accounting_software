import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_params.dart';

/// Registers the factory for a picker-local state owner.
void registerPickersDi() {
  sl.registerFactoryParam<LookupPickerCubit, CatalogLookupPickerParams, void>(
    (params, _) => LookupPickerCubit(
      searchLookup: sl<SearchCatalogLookupUseCase>(),
      getLookup: sl.isRegistered<GetCatalogLookupUseCase>()
          ? sl<GetCatalogLookupUseCase>()
          : null,
      kind: params.kind,
      selectedIds: params.selectedIds,
      parentId: params.parentId,
      activeOnly: params.activeOnly,

    ),
  );
}

