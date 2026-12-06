import 'package:accounting_software/app/core/contracts/quick_create/quick_create_keys.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_specs.dart';
import 'package:accounting_software/app/core/localization/keys/quick_create_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';

abstract final class ProductQuickCreateKeyResolver {
  static AppKey title(QuickCreateSpec spec) => switch (spec.key) {
    QuickCreateKeys.brand => QuickCreateDialogKeys.brandTitle,
    QuickCreateKeys.productType => QuickCreateDialogKeys.productTypeTitle,
    _ => QuickCreateDialogKeys.title,
  };

  static AppKey nameLabel(QuickCreateSpec spec) => switch (spec.key) {
    QuickCreateKeys.brand => QuickCreateDialogKeys.brandName,
    QuickCreateKeys.productType => ProductTypesKeys.nameLabel,
    _ => QuickCreateDialogKeys.name,
  };

  static AppKey codeLabel(QuickCreateSpec spec) => switch (spec.key) {
    QuickCreateKeys.brand => QuickCreateDialogKeys.codeOptional,
    QuickCreateKeys.productType => ProductTypesKeys.codeLabel,
    _ => QuickCreateDialogKeys.code,
  };
}
