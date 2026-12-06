import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_keys.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_resolver.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_contract.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/cubit/lookup_picker_cubit.dart';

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
      quickCreateContract: switch (params.kind) {
        CatalogLookupKind.brands => _resolveQuickCreate(QuickCreateKeys.brand),
        CatalogLookupKind.productTypes => _resolveQuickCreate(
          QuickCreateKeys.productType,
        ),
        _ => null,
      },
    ),
  );
}

class CatalogLookupPickerParams {
  const CatalogLookupPickerParams(
    this.kind, {
    this.selectedIds = const {},
    this.parentId,
    this.activeOnly = true,
  });
  final CatalogLookupKind kind;
  final Set<int> selectedIds;
  final int? parentId;
  final bool activeOnly;
}

QuickCreateContract? _resolveQuickCreate(String key) {
  if (!sl.isRegistered<QuickCreateResolver>()) return null;
  return sl<QuickCreateResolver>()
      .resolve(key)
      .fold((_) => null, (contract) => contract);
}
