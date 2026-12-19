import 'package:equatable/equatable.dart';

class ProductVariantRecord extends Equatable {
  const ProductVariantRecord({
    required this.id,
    required this.sku,
    this.productColorId,
    this.sizeId,
    this.variantName,
    this.variantNameSource = 'legacy',
    this.unitId,
    this.isActive = true,
    this.isDefault = false,
    this.isProtected = true,
  });
  final int id;
  final int? productColorId;
  final int? sizeId;
  final int? unitId;
  final String? variantName;
  final String variantNameSource;
  final String sku;
  final bool isActive;
  final bool isDefault;
  final bool isProtected;
  @override
  List<Object?> get props => [
    id,
    productColorId,
    sizeId,
    unitId,
    variantName,
    variantNameSource,
    sku,
    isActive,
    isDefault,
    isProtected,
  ];
}
