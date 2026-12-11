import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variant_draft.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/sections/variant_sku_status_label.dart';

void main() {
  test('saved SKU label takes precedence over the legacy manual flag', () {
    final saved = VariantDraft(
      id: 17,
      sku: 'MODEL-RED-S',
      isSkuManual: true,
      isProtected: true,
    );
    expect(variantSkuStatusLabel(saved), ProductVariantsKeys.savedSku);
  });

  test('new manually overridden SKU has a manual label', () {
    final manual = VariantDraft(
      tempId: 'draft-1',
      sku: 'CUSTOM-SKU',
      isSkuManual: true,
    );
    expect(variantSkuStatusLabel(manual), ProductVariantsKeys.manualOverride);
  });

  test('new generated SKU has a generated label', () {
    final generated = VariantDraft(
      tempId: 'draft-2',
      sku: 'MODEL-RED-S',
    );
    expect(variantSkuStatusLabel(generated), ProductVariantsKeys.generatedSku);
  });
}
