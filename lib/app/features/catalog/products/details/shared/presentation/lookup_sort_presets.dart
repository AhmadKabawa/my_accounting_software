import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_basic_keys.dart';

abstract final class LookupSortPresets {
  static AppEntitySort<int> name({required BuildContext context}) =>
      AppEntitySort<int>(
        id: 'name',
        label: ProductBasicKeys.lookupSortName.tr(context: context),
        compare: (a, b) =>
            a.label.toLowerCase().compareTo(b.label.toLowerCase()),
      );

  static AppEntitySort<int> code({required BuildContext context}) =>
      AppEntitySort<int>(
        id: 'code',
        label: ProductBasicKeys.lookupSortCode.tr(context: context),
        compare: (a, b) {
          final byCode = (a.code ?? '').toLowerCase().compareTo(
            (b.code ?? '').toLowerCase(),
          );
          return byCode != 0
              ? byCode
              : a.label.toLowerCase().compareTo(b.label.toLowerCase());
        },
      );
}
