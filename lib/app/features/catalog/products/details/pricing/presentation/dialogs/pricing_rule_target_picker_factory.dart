import 'dart:async';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_params.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';

abstract final class PricingRuleTargetPickerFactory {
  static void sync(
    List<String> targetTypes,
    Map<String, LookupPickerCubit> pickers, {
    Map<String, Set<int>> selectedIdsByType = const {},
  }) {
    for (final type in pickers.keys.toList()) {
      if (!targetTypes.contains(type)) {
        unawaited(pickers.remove(type)!.close());
      }
    }
    for (final type in targetTypes) {
      if (pickers.containsKey(type)) continue;
      final selectedIds = selectedIdsByType[type] ?? const <int>{};
      final picker = create(type, selectedIds: selectedIds);
      if (picker == null) continue;
      pickers[type] = picker;
      unawaited(picker.load());
      for (final id in selectedIds) {
        unawaited(_loadSelectedId(picker, id));
      }
    }
  }

  static LookupPickerCubit? create(
    String targetType, {
    Set<int> selectedIds = const {},
  }) {
    final spec = lookupSpec(targetType);
    if (spec == null) return null;
    return sl<LookupPickerCubit>(
      param1: CatalogLookupPickerParams(spec.kind, selectedIds: selectedIds),
    );
  }

  static Future<void> _loadSelectedId(LookupPickerCubit picker, int id) async {
    await picker.loadById(id);
  }

  static LookupFieldSpec? lookupSpec(String targetType) => switch (targetType) {
    'product' => LookupFieldSpecs.product,
    'product_type' => LookupFieldSpecs.productType,
    'category' => LookupFieldSpecs.category,
    'brand' => LookupFieldSpecs.brand,
    'tag' => LookupFieldSpecs.tags,
    _ => null,
  };
}
