import 'package:decimal/decimal.dart';

import 'reorder_level.dart';

typedef PolicyWarehouse = ({
  int id,
  String name,
  String type,
  bool canWrite,
  int revision,
});

extension PolicyWarehouseAccess on PolicyWarehouse {
  bool get isWritable => canWrite && type != 'DAMAGED';
}

typedef PolicyLevels = ({Decimal minimum, Decimal? reorder});

enum PolicySource { none, productDefault, override, unitMismatch, unknown }

typedef PolicyVariant = ({
  int id,
  String label,
  String? unit,
  PolicyLevels? levels,
  PolicySource source,
});

class ProductReorderPolicy {
  const ProductReorderPolicy({
    required this.productId,
    required this.unitId,
    required this.mixedUnits,
    required this.warehouses,
    this.warehouseId,
    this.revision,
    this.defaultLevels,
    this.defaultUnitId,
    this.variants = const [],
  });

  final int productId;
  final int? unitId;
  final bool mixedUnits;
  final List<PolicyWarehouse> warehouses;
  final int? warehouseId;
  final int? revision;
  final PolicyLevels? defaultLevels;
  final int? defaultUnitId;
  final List<PolicyVariant> variants;

  PolicyWarehouse? get warehouse =>
      warehouses.where((row) => row.id == warehouseId).firstOrNull;

  List<PolicyWarehouse> get allTargets => [
    for (final row in warehouses)
      if (row.isWritable) row,
  ];

  factory ProductReorderPolicy.fromJson(Map<String, dynamic> json) {
    final policy = json['policy'] as Map<String, dynamic>?;
    final defaults = policy?['default'] as Map<String, dynamic>?;
    return ProductReorderPolicy(
      productId: json['product_id'] as int,
      unitId: json['unit_id'] as int?,
      mixedUnits: json['mixed_units'] as bool,
      warehouses: [
        for (final row
            in (json['warehouses'] as List).cast<Map<String, dynamic>>())
          (
            id: row['id'] as int,
            name: row['name'] as String,
            type: row['warehouse_type'] as String,
            canWrite: row['can_write'] as bool,
            revision: row['revision'] as int,
          ),
      ],
      warehouseId: policy?['warehouse_id'] as int?,
      revision: policy?['revision'] as int?,
      defaultLevels: _levels(defaults),
      defaultUnitId: defaults?['unit_id'] as int?,
      variants: [
        for (final row
            in (policy?['variants'] as List? ?? const [])
                .cast<Map<String, dynamic>>())
          (
            id: row['variant_id'] as int,
            label:
                [
                      row['variant_name'],
                      row['color_name'],
                      row['size_name'],
                      row['sku'],
                    ]
                    .whereType<String>()
                    .where((text) => text.isNotEmpty)
                    .toSet()
                    .join(' · '),
            unit: row['unit_name'] as String?,
            levels: _levels(row),
            source: switch (row['source']) {
              'override' => PolicySource.override,
              'default' => PolicySource.productDefault,
              'none' => PolicySource.none,
              'unit_mismatch' => PolicySource.unitMismatch,
              _ => PolicySource.unknown,
            },
          ),
      ],
    );
  }
}

PolicyLevels? _levels(Map<String, dynamic>? row) {
  final minimum = ReorderLevel.quantity(row?['min_quantity']);
  return minimum == null
      ? null
      : (
          minimum: minimum,
          reorder: ReorderLevel.quantity(row?['reorder_quantity']),
        );
}

class ProductReorderUpdate {
  ProductReorderUpdate({
    required this.requestId,
    required this.productId,
    required Iterable<PolicyWarehouse> warehouses,
    required this.applyToAll,
    required this.unitId,
    this.variantId,
    this.levels,
  }) : warehouses = List.unmodifiable(warehouses);

  final String requestId;
  final int productId;
  final List<PolicyWarehouse> warehouses;
  final bool applyToAll;
  final int? unitId;
  final int? variantId;
  final PolicyLevels? levels;

  Map<String, Object?> _values(PolicyLevels levels) => {
    'min_quantity': levels.minimum.toString(),
    'reorder_quantity': levels.reorder?.toString(),
  };

  Map<String, Object?> get payload => {
    'request_id': requestId,
    'product_id': productId,
    'apply_to_all': applyToAll,
    'warehouses': [
      for (final target in warehouses)
        {'warehouse_id': target.id, 'expected_revision': target.revision},
    ],
    if (variantId == null)
      'default': switch (levels) {
        final values? => {..._values(values), 'unit_id': unitId},
        null => null,
      }
    else
      'overrides': [
        {
          'variant_id': variantId,
          if (levels case final values?) ..._values(values) else 'remove': true,
        },
      ],
  };
}

typedef ProductReorderReceipt = ({
  int affectedWarehouses,
  int affectedVariants,
  int preservedOverrides,
  int skippedWarehouses,
});
