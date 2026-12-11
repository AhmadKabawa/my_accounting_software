import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variant_draft.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';

AppKey variantSkuStatusLabel(VariantDraft row) {
  if (row.isPersisted) return ProductVariantsKeys.savedSku;
  if (row.isSkuManual) return ProductVariantsKeys.manualOverride;
  return ProductVariantsKeys.generatedSku;
}
