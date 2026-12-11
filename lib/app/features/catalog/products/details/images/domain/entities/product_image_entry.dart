import 'package:accounting_software/app/features/catalog/products/domain/services/product_image_url_resolver.dart';

class ProductImageEntry {
  const ProductImageEntry({
    this.id,
    this.tempId,
    this.productColorId,
    required this.storagePath,
    this.imageType = 'other',
    this.altText,
    this.isPrimary = false,
    this.sortOrder = 0,
    this.deleted = false,
  });

  final int? id;
  final String? tempId;
  final int? productColorId;
  final String storagePath;
  final String imageType;
  final String? altText;
  final bool isPrimary;
  final int sortOrder;
  final bool deleted;

  String get key => id == null ? 'temp:$tempId' : 'id:$id';
  String get publicUrl => ProductImageUrlResolver.resolve(storagePath) ?? '';

  ProductImageEntry copyWith({
    int? id,
    String? tempId,
    String? imageType,
    String? altText,
    bool clearAltText = false,
    bool? isPrimary,
    int? sortOrder,
    bool? deleted,
  }) => ProductImageEntry(
    id: id ?? this.id,
    tempId: tempId ?? this.tempId,
    productColorId: productColorId,
    storagePath: storagePath,
    imageType: imageType ?? this.imageType,
    altText: clearAltText ? null : altText ?? this.altText,
    isPrimary: isPrimary ?? this.isPrimary,
    sortOrder: sortOrder ?? this.sortOrder,
    deleted: deleted ?? this.deleted,
  );
}
