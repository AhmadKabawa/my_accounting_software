import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/domain/product_sku_generator.dart';
import '../cubit/variant_draft.dart';
import '../localization/variants_keys.dart';

class VariantMatrixSuggestion {
  const VariantMatrixSuggestion({
    required this.color,
    required this.size,
    required this.sku,
    required this.status,
    this.existing,
  });

  final VariantColorOption? color;
  final VariantSizeOption? size;
  final String sku;
  final VariantDraft? existing;
  final AppKey status;
}

abstract final class VariantMatrixSuggestions {
  static List<VariantMatrixSuggestion> build({
    required int productId,
    required String modelCode,
    required List<VariantColorOption> colorOptions,
    required List<VariantSizeOption> sizes,
    required List<VariantDraft> rows,
    required Set<String> selectedColorKeys,
    required Set<int> selectedSizes,
  }) {
    if (colorOptions.isNotEmpty && selectedColorKeys.isEmpty) return const [];
    if (sizes.isNotEmpty && selectedSizes.isEmpty) return const [];

    final selectedColorOptions = colorOptions.isEmpty
        ? <VariantColorOption?>[null]
        : colorOptions
              .where((color) => selectedColorKeys.contains(color.key))
              .map<VariantColorOption?>((color) => color)
              .toList();
    final selectedSizeOptions = sizes.isEmpty
        ? <VariantSizeOption?>[null]
        : sizes
              .where((size) => selectedSizes.contains(size.id))
              .map<VariantSizeOption?>((size) => size)
              .toList();

    final usedSkus = rows.map((row) => row.sku).toList();
    final suggestions = <VariantMatrixSuggestion>[];
    for (final color in selectedColorOptions) {
      for (final size in selectedSizeOptions) {
        VariantDraft? existing;
        for (final row in rows) {
          final sameColor = color == null
              ? row.productColorId == null && row.productColorTempId == null
              : (color.id != null && row.productColorId == color.id) ||
                    (color.tempId != null &&
                        row.productColorTempId == color.tempId);
          if (sameColor && row.sizeId == size?.id) {
            existing = row;
            break;
          }
        }
        if (existing != null) {
          suggestions.add(
            VariantMatrixSuggestion(
              color: color,
              size: size,
              sku: existing.sku,
              existing: existing,
              status: existing.isActive
                  ? ProductVariantsKeys.alreadyExists
                  : ProductVariantsKeys.reactivateExisting,
            ),
          );
          continue;
        }
        final generated = ProductSkuGenerator.generateVariant(
          productId: productId,
          modelCode: modelCode,
          colorCode: color?.skuCode,
          colorIdentity: color?.id?.toString(),
          colorOrdinal: color == null ? null : colorOptions.indexOf(color) + 1,
          sizeCode: size?.code,
          sizeId: size?.id,
        );
        final unique = ProductSkuGenerator.unique(generated, usedSkus);
        usedSkus.add(unique);
        suggestions.add(
          VariantMatrixSuggestion(
            color: color,
            size: size,
            sku: unique,
            status: ProductVariantsKeys.newVariant,
          ),
        );
      }
    }
    return suggestions;
  }
}
