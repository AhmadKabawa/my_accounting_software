import 'dart:async';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_params.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';

abstract final class PricingRuleTargetPickerFactory {
  static void sync(
    List<String> targetTypes,
    Map<String, LookupPickerCubit> pickers,
  ) {
    for (final type in pickers.keys.toList()) {
      if (!targetTypes.contains(type)) {
        unawaited(pickers.remove(type)!.close());
      }
    }
    for (final type in targetTypes) {
      if (pickers.containsKey(type)) continue;
      final picker = create(type);
      if (picker == null) continue;
      pickers[type] = picker;
      unawaited(picker.load());
    }
  }

  static LookupPickerCubit? create(String targetType) {
    final spec = lookupSpec(targetType);
    if (spec == null) return null;
    return sl<LookupPickerCubit>(param1: CatalogLookupPickerParams(spec.kind));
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
