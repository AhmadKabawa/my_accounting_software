import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'product_variant_record.dart';
import 'variant_unit_record.dart';

enum ProductVariantBatchKind { barcode, unit, status }

class ProductVariantBatch {
  const ProductVariantBatch({
    required this.kind,
    required this.updatedAt,
    required this.variants,
    this.barcodes = const [],
    this.units = const [],
  });

  final ProductVariantBatchKind kind;
  final DateTime updatedAt;
  final List<ProductVariantRecord> variants;
  final List<ProductBarcodeEntry> barcodes;
  final List<VariantUnitRecord> units;

  List<ProductVariantRecord> targets(
    Set<int> ids, {
    required int? unitId,
    required bool? active,
  }) => [
    for (final row in variants)
      if (ids.contains(row.id) &&
          switch (kind) {
            ProductVariantBatchKind.barcode =>
              row.isActive &&
                  !barcodes.any(
                    (entry) =>
                        entry.variantId == row.id &&
                        entry.isActive &&
                        entry.source == 'internal',
                  ),
            ProductVariantBatchKind.unit =>
              unitId != null &&
                  row.unitId != unitId &&
                  (!row.isProtected || row.unitId == null) &&
                  units.any((unit) => unit.id == unitId),
            ProductVariantBatchKind.status =>
              active != null &&
                  row.isActive != active &&
                  (active || !row.isProtected),
          })
        row,
  ];

  Map<String, Object?> payload(
    List<ProductVariantRecord> targets, {
    required int? unitId,
    required bool? active,
  }) => switch (kind) {
    ProductVariantBatchKind.barcode => {
      'barcodes': [
        for (final row in targets)
          ProductBarcodeEntry.internalGeneration(
            tempId: 'internal-${row.id}',
            variantId: row.id,
            isPrimary: !barcodes.any(
              (entry) =>
                  entry.variantId == row.id &&
                  entry.isPrimary &&
                  entry.isActive,
            ),
          ).toPayload(),
      ],
    },
    _ => {
      'variants': [
        for (final row in targets)
          {
            'id': row.id,
            'product_color_id': row.productColorId,
            'size_id': row.sizeId,
            'unit_id': ?(unitId ?? row.unitId),
            'sku': row.sku,
            'variant_name': row.variantName,
            'is_active': active ?? row.isActive,
            'is_default': active != false && row.isDefault,
          },
      ],
    },
  };
}
