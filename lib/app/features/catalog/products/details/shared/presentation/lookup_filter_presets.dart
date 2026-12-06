import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';

abstract final class LookupFilterPresets {
  static AppEntityFilter<int>? code({required BuildContext context}) =>
      AppEntityFilter<int>(
        id: 'with_code',
        label: ProductBasicKeys.lookupCodeFilter.tr(context: context),
        values: [
          AppEntityFilterValue<int>(
            id: 'with_code',
            label: ProductBasicKeys.lookupHasCode.tr(context: context),
            matches: (option) => option.code?.trim().isNotEmpty ?? false,
          ),
          AppEntityFilterValue<int>(
            id: 'without_code',
            label: ProductBasicKeys.lookupWithoutCode.tr(context: context),
            matches: (option) => option.code?.trim().isNotEmpty != true,
          ),
        ],
      );

  static AppEntityFilter<int> level({required BuildContext context}) =>
      AppEntityFilter<int>(
        id: 'category_level',
        label: ProductBasicKeys.categoryHierarchyFilter.tr(context: context),
        values: [
          AppEntityFilterValue<int>(
            id: 'top_level',
            label: ProductBasicKeys.categoryTopLevel.tr(context: context),
            matches: (option) => option.data is Map
                ? (option.data as Map)['parentId'] == null
                : false,
          ),
          AppEntityFilterValue<int>(
            id: 'subcategory',
            label: ProductBasicKeys.categorySubcategory.tr(context: context),
            matches: (option) => option.data is Map
                ? (option.data as Map)['parentId'] != null
                : false,
          ),
        ],
      );
}
