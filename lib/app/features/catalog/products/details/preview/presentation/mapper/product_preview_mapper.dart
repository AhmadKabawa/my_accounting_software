import 'package:accounting_software/app/features/catalog/products/domain/services/product_image_url_resolver.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/domain/entities/product_preview_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';

/// Converts the immutable CAT-02 preview slices into display-only data.
abstract final class ProductPreviewMapper {
  static const int totalProductSteps = 8;

  static ProductStatus parseStatus(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    return ProductStatus.values.firstWhere(
      (status) => status.name == normalized,
      orElse: () => ProductStatus.draft,
    );
  }

  static ProductPreviewData map({
    required IdentityPreviewSlice? identity,
    PlacementPreviewSlice? placement,
    required ColorsPreviewSlice? colors,
    required SizesPreviewSlice? sizes,
    required VariantsPreviewSlice? variants,
    required ImagesPreviewSlice? images,
    required BarcodesPreviewSlice? barcodes,
    required List<StepStatusSlice> stepStatuses,
    required ProductStatus status,
    required ProductPreviewPriceAccess priceAccess,
    String? primaryImagePath,
    bool primaryImageIsPrimary = false,
    int? fallbackVariantCount,
  }) {
    final identityValues = identity?.values ?? const <String, Object?>{};
    final imageRows = images?.values ?? const <Map<String, Object?>>[];
    final productImageRows = imageRows
        .where(
          (row) => row['kind'] != 'color' && row['product_color_id'] == null,
        )
        .toList(growable: false);
    final colorImageRows = <int, List<Map<String, Object?>>>{};
    for (final row in imageRows) {
      if (row['kind'] != 'color' && row['product_color_id'] == null) continue;
      final colorId = _asInt(row['product_color_id']);
      if (colorId == null) continue;
      colorImageRows.putIfAbsent(colorId, () => []).add(row);
    }

    final colorPreviews = <ProductPreviewColor>[];
    for (final row in colors?.values ?? const <Map<String, Object?>>[]) {
      final key = _colorKey(row);
      final name = _asString(row['name']);
      if (key == null || name == null || name.trim().isEmpty) continue;
      final id = _asInt(row['id']);
      final parts = _asMaps(row['parts']);
      final hexes = <String?>[];
      final summaries = <String>[];
      for (final part in parts) {
        final partName = _asString(part['part_name']);
        final componentLabels = <String>[];
        for (final component in _asMaps(part['components'])) {
          final hex = _asString(component['hex']);
          hexes.add(hex == null || hex.isEmpty ? null : hex);
          final componentName = _asString(component['color_name']);
          final percentage =
              _asString(component['percentage']) ??
              _asInt(component['percentage'])?.toString();
          if (componentName != null && componentName.isNotEmpty) {
            componentLabels.add(
              percentage == null || percentage.isEmpty
                  ? componentName
                  : '$componentName ($percentage%)',
            );
          }
        }
        if (componentLabels.isNotEmpty) {
          summaries.add(
            partName == null || partName.isEmpty
                ? componentLabels.join(', ')
                : "$partName: ${componentLabels.join(', ')}",
          );
        }
      }
      final isComposite =
          parts.length > 1 ||
          parts.any((part) => _asMaps(part['components']).length > 1);
      colorPreviews.add(
        ProductPreviewColor(
          key: key,
          name: name,
          swatchHexes: List.unmodifiable(hexes),
          images: id == null
              ? const []
              : _mapImages(colorImageRows[id] ?? const []),
          partsSummary: isComposite && summaries.isNotEmpty
              ? summaries.join(' • ')
              : null,
        ),
      );
    }

    final mappedProductImages = _mapImages(productImageRows);
    final productImages = mappedProductImages.isNotEmpty
        ? mappedProductImages
        : _mapImages([
            if (primaryImagePath != null && primaryImagePath.trim().isNotEmpty)
              {
                'image_url': primaryImagePath,
                'image_type': 'front',
                'is_primary': primaryImageIsPrimary,
                'sort_order': 0,
              },
          ]);

    final activeVariants = variants?.values
        .where((row) => row['is_active'] != false)
        .length;

    return ProductPreviewData(
      name: _asString(identityValues['name']) ?? '',
      status: status,
      modelCode: _asString(identityValues['model_code']),
      brandName: _asString(identityValues['brand_name']),
      categoryName:
          placement?.categoryName ??
          _asString(identityValues['primary_category_name']) ??
          _asString(identityValues['category_name']),
      productTypeName: _asString(identityValues['product_type_name']),
      productImages: productImages,
      colors: List.unmodifiable(colorPreviews),
      sizeLabels: _mapSizes(sizes),
      hasColorsSnapshot: colors != null,
      hasSizesSnapshot: sizes != null,
      variantCount: activeVariants ?? fallbackVariantCount,
      barcodeCount: barcodes?.values
          .where((row) => row['is_active'] != false)
          .length,
      price: null,
      priceAccess: priceAccess,
      completeness: _mapCompleteness(stepStatuses),
    );
  }

  static ProductPreviewCompleteness? _mapCompleteness(
    List<StepStatusSlice> statuses,
  ) {
    if (statuses.isEmpty) return null;
    final byStep = <int, List<StepStatusSlice>>{};
    for (final status in statuses) {
      if (status.step < 1 || status.step > totalProductSteps) continue;
      byStep.putIfAbsent(status.step, () => []).add(status);
    }
    var completed = 0;
    var missing = 0;
    for (var step = 1; step <= totalProductSteps; step++) {
      final entries = byStep[step];
      if (entries == null || entries.isEmpty) {
        missing++;
        continue;
      }
      final stepMissing = entries.fold<int>(
        0,
        (total, entry) =>
            total +
            (entry.isComplete
                ? 0
                : entry.missingCount > 0
                ? entry.missingCount
                : 1),
      );
      if (stepMissing == 0) {
        completed++;
      } else {
        missing += stepMissing;
      }
    }
    return ProductPreviewCompleteness(
      completedSteps: completed,
      totalSteps: totalProductSteps,
      missingCount: missing,
    );
  }

  static List<String> _mapSizes(SizesPreviewSlice? slice) {
    if (slice == null) return const [];
    final rows = [...slice.values]
      ..sort(
        (left, right) => (_asInt(left['sort_order']) ?? 0).compareTo(
          _asInt(right['sort_order']) ?? 0,
        ),
      );
    return List.unmodifiable([
      for (final row in rows)
        if (_asString(row['name']) case final name?)
          _sizeLabel(name, _asString(row['group_name'])),
    ]);
  }

  static String _sizeLabel(String name, String? groupName) =>
      groupName == null || groupName.isEmpty ? name : '$groupName · $name';

  static List<ProductPreviewImage> _mapImages(List<Map<String, Object?>> rows) {
    final sorted = [...rows]
      ..sort((left, right) {
        final leftHasUrl =
            ProductImageUrlResolver.resolve(left['image_url']) != null;
        final rightHasUrl =
            ProductImageUrlResolver.resolve(right['image_url']) != null;
        if (leftHasUrl != rightHasUrl) return leftHasUrl ? -1 : 1;
        final leftPrimary = left['is_primary'] == true;
        final rightPrimary = right['is_primary'] == true;
        if (leftPrimary != rightPrimary) return leftPrimary ? -1 : 1;
        final order = (_asInt(left['sort_order']) ?? 0).compareTo(
          _asInt(right['sort_order']) ?? 0,
        );
        return order != 0
            ? order
            : (_asInt(left['id']) ?? 0).compareTo(_asInt(right['id']) ?? 0);
      });
    return List.unmodifiable([
      for (final row in sorted)
        ProductPreviewImage(
          url: ProductImageUrlResolver.resolve(row['image_url']),
          altText: _asString(row['alt_text']),
          type: ProductPreviewImageType.parse(_asString(row['image_type'])),
          isPrimary: row['is_primary'] == true,
        ),
    ]);
  }

  static String? _colorKey(Map<String, Object?> row) {
    final key = _asString(row['key']);
    if (key != null && key.isNotEmpty) return key;
    final id = _asInt(row['id']);
    if (id != null) return 'id:$id';
    final tempId = _asString(row['temp_id']);
    return tempId == null ? null : 'temp:$tempId';
  }

  static List<Map<String, Object?>> _asMaps(Object? value) {
    if (value is! Iterable<Object?>) return const [];
    return [
      for (final item in value)
        if (item is Map<String, Object?>) Map<String, Object?>.from(item),
    ];
  }

  static String? _asString(Object? value) => value?.toString();

  static int? _asInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');
}
