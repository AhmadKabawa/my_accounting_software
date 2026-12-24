import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import '../../domain/variant_inheritance_copy.dart';

class VariantDraft extends Equatable {
  const VariantDraft({
    this.id,
    this.tempId,
    this.productColorId,
    this.productColorTempId,
    this.sizeId,
    this.unitId,
    this.variantName = '',
    this.isVariantNameManual = false,
    required this.sku,
    this.isSkuManual = false,
    this.isActive = true,
    this.isDefault = false,
    this.isProtected = false,
    this.inheritance,
  });
  final int? id;
  final String? tempId;
  final int? productColorId;
  final String? productColorTempId;
  final int? sizeId;
  final int? unitId;
  final String variantName;
  final bool isVariantNameManual;
  final String sku;
  final bool isSkuManual;
  final bool isActive;
  final bool isDefault;
  final bool isProtected;
  final VariantInheritanceCopy? inheritance;
  String get key =>
      SalesUnitsRowKey.fromIdentity(id: id, draftId: tempId).value;
  bool get isPersisted => id != null;

  VariantDraft copyWith({
    int? id,
    bool clearId = false,
    String? tempId,
    bool clearTempId = false,
    int? productColorId,
    bool clearProductColorId = false,
    String? productColorTempId,
    bool clearProductColorTempId = false,
    int? sizeId,
    bool clearSizeId = false,
    int? unitId,
    bool clearUnitId = false,
    String? variantName,
    String? sku,
    bool? isVariantNameManual,
    bool? isSkuManual,
    bool? isActive,
    bool? isDefault,
    bool? isProtected,
    VariantInheritanceCopy? inheritance,
    bool clearInheritance = false,
  }) => VariantDraft(
    id: clearId ? null : id ?? this.id,
    tempId: clearTempId ? null : tempId ?? this.tempId,
    productColorId: clearProductColorId
        ? null
        : productColorId ?? this.productColorId,
    productColorTempId: clearProductColorTempId
        ? null
        : productColorTempId ?? this.productColorTempId,
    sizeId: clearSizeId ? null : sizeId ?? this.sizeId,
    unitId: clearUnitId ? null : unitId ?? this.unitId,
    variantName: variantName ?? this.variantName,
    isVariantNameManual: isVariantNameManual ?? this.isVariantNameManual,
    sku: sku ?? this.sku,
    isSkuManual: isSkuManual ?? this.isSkuManual,
    isActive: isActive ?? this.isActive,
    isDefault: isDefault ?? this.isDefault,
    isProtected: isProtected ?? this.isProtected,
    inheritance: clearInheritance ? null : inheritance ?? this.inheritance,
  );

  @override
  List<Object?> get props => [
    id,
    tempId,
    productColorId,
    productColorTempId,
    sizeId,
    unitId,
    variantName,
    isVariantNameManual,
    sku,
    isSkuManual,
    isActive,
    isDefault,
    isProtected,
    inheritance,
  ];
}

class VariantColorOption extends Equatable {
  const VariantColorOption({
    required this.key,
    required this.name,
    this.id,
    this.tempId,
    this.skuCode,
  });
  final String key;
  final String name;
  final int? id;
  final String? tempId;

  /// Canonical SKU token: a simple code or up to three ordered component codes.
  final String? skuCode;
  @override
  List<Object?> get props => [key, name, id, tempId, skuCode];
}

class VariantSizeOption extends Equatable {
  const VariantSizeOption({
    required this.id,
    required this.name,
    this.code,
    this.sortOrder = 0,
  });
  final int id;
  final String name;
  final String? code;
  final int sortOrder;
  @override
  List<Object?> get props => [id, name, code, sortOrder];
}
