import 'package:flutter/material.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/product_details_quick_add.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/localization/wizard_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class ProductWizardQuickAdd {
  static WidgetBuilder? action({
    required bool canManage,
    required bool isBusy,
    required CatalogLookupKind kind,
    required LookupPickerCubit cubit,
    required ValueChanged<CatalogLookup?> onSelected,
  }) {
    return ProductDetailsQuickAdd.action(
      labelKey: ProductWizardKeys.addNew,
      canManage: canManage,
      isBusy: isBusy,
      kind: kind,
      cubit: cubit,
      onSelected: onSelected,
    );
  }
}
