import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart'
    show ProductStatus;

/// Backend image types (`product_images.image_type` / `color_images.image_type`).
enum ProductPreviewImageType {
  front,
  back,
  detail,
  fabric,
  other;

  static ProductPreviewImageType parse(String? raw) => values.firstWhere(
    (value) => value.name == raw,
    orElse: () => ProductPreviewImageType.other,
  );
}

/// Whether the viewer may see prices. Decided by the binding layer from
/// `pricing.view`; the preview only renders the outcome.
enum ProductPreviewPriceAccess { visible, restricted }

class ProductPreviewImage extends Equatable {
  const ProductPreviewImage({
    required this.url,
    this.altText,
    this.type = ProductPreviewImageType.other,
    this.isPrimary = false,
  });

  /// A displayable http(s) URL. Null or invalid shows the fallback.
  final String? url;
  final String? altText;
  final ProductPreviewImageType type;
  final bool isPrimary;

  @override
  List<Object?> get props => [url, altText, type, isPrimary];
}

class ProductPreviewColor extends Equatable {
  const ProductPreviewColor({
    required this.key,
    required this.name,
    this.swatchHexes = const [],
    this.images = const [],
    this.partsSummary,
  });

  /// Stable identity (`id:<n>` or `temp:<id>`), as published by the colors block.
  final String key;
  final String name;

  /// One entry for a plain color, one per part for a composite color.
  final List<String?> swatchHexes;

  /// Images of this color, in display order (primary first).
  final List<ProductPreviewImage> images;

  /// Optional, already formatted text describing the parts of a composite color.
  final String? partsSummary;

  bool get isComposite => swatchHexes.length > 1;

  @override
  List<Object?> get props => [key, name, swatchHexes, images, partsSummary];
}

/// Price already formatted by the binding layer (Money + AmountFormatter).
/// The preview never formats or computes money.
class ProductPreviewPrice extends Equatable {
  const ProductPreviewPrice({required this.from, this.to});

  final String from;

  /// Set only when variants have different prices.
  final String? to;

  @override
  List<Object?> get props => [from, to];
}

class ProductPreviewCompleteness extends Equatable {
  const ProductPreviewCompleteness({
    required this.completedSteps,
    required this.totalSteps,
    required this.missingCount,
  });

  final int completedSteps;
  final int totalSteps;
  final int missingCount;

  bool get isComplete => totalSteps > 0 && missingCount == 0 && completedSteps >= totalSteps;

  /// 0..1, safe for a zero total.
  double get ratio =>
      totalSteps <= 0 ? 0 : (completedSteps / totalSteps).clamp(0.0, 1.0);

  @override
  List<Object?> get props => [completedSteps, totalSteps, missingCount];
}

/// Everything the preview card renders. Pure data: no permissions, no I/O.
class ProductPreviewData extends Equatable {
  const ProductPreviewData({
    required this.name,
    required this.status,
    this.modelCode,
    this.brandName,
    this.categoryName,
    this.productTypeName,
    this.productImages = const [],
    this.colors = const [],
    this.sizeLabels = const [],
    this.variantCount,
    this.barcodeCount,
    this.price,
    this.priceAccess = ProductPreviewPriceAccess.restricted,
    this.completeness,
  });

  final String name;
  final ProductStatus status;
  final String? modelCode;
  final String? brandName;
  final String? categoryName;
  final String? productTypeName;
  final List<ProductPreviewImage> productImages;
  final List<ProductPreviewColor> colors;
  final List<String> sizeLabels;
  final int? variantCount;
  final int? barcodeCount;
  final ProductPreviewPrice? price;

  /// Defaults to restricted so a forgotten argument can never leak a price.
  final ProductPreviewPriceAccess priceAccess;
  final ProductPreviewCompleteness? completeness;

  @override
  List<Object?> get props => [
    name,
    status,
    modelCode,
    brandName,
    categoryName,
    productTypeName,
    productImages,
    colors,
    sizeLabels,
    variantCount,
    barcodeCount,
    price,
    priceAccess,
    completeness,
  ];
}
