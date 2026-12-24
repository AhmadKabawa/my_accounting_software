import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/entities/product_color.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/repositories/product_color_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/domain/entities/product_image_entry.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/domain/repositories/product_images_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/domain/entities/product_preview_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/mapper/product_preview_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_module.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_preview_module.dart';

void registerProductPreviewModuleDI(ProductModuleRegistry registry) {
  registerProductPreviewModule(
    registry,
    loadPreview: (productId) => loadQuickProductPreview(
      productId,
      context: sl<ProductContextRepository>(),
      colors: sl<ProductColorRepository>(),
      images: sl<ProductImagesRepository>(),
    ),
  );
}

/// Compose existing detail preview snapshots from persisted metadata.
/// The context request is shared/cached by the work panel. No B-78, editor
/// preloading, price reads or image uploads take place here.
Future<Either<Failure, ProductPreviewData>> loadQuickProductPreview(
  int productId, {
  required ProductContextRepository context,
  required ProductColorRepository colors,
  required ProductImagesRepository images,
}) async {
  final result = await context.get(productId);
  return result.fold<Future<Either<Failure, ProductPreviewData>>>(
    (failure) async => Left(failure),
    (product) async {
      final productRequest = images.loadProductImages(productId);
      final colorsRequest = colors.getProductColors(productId);
      final productImages = await productRequest;
      final productColors = await colorsRequest;
      return productImages.fold<Future<Either<Failure, ProductPreviewData>>>(
        (failure) async => Left(failure),
        (gallery) => productColors.fold<Future<Either<Failure, ProductPreviewData>>>(
          (failure) async => Left(failure),
          (colorRows) async {
            final ids = colorRows.map((color) => color.id).whereType<int>().toList();
            final colorImages = ids.isEmpty
                ? const Right<Failure, List<ProductImageEntry>>([])
                : await images.loadColorImages(ids);
            return colorImages.map(
              (colorGallery) => ProductPreviewMapper.map(
                identity: IdentityPreviewSlice({
                  'name': product.name,
                  'model_code': product.modelCode,
                }),
                status: ProductPreviewMapper.parseStatus(product.status),
                colors: ColorsPreviewSlice(colorRows.map(_colorSlice).toList()),
                sizes: SizesPreviewSlice([
                  for (final entry in product.sizes.asMap().entries)
                    {'name': entry.value.name, 'sort_order': entry.key},
                ]),
                images: ImagesPreviewSlice([
                  for (final image in [...gallery, ...colorGallery])
                    _imageSlice(image),
                ]),
                variants: null,
                barcodes: null,
                stepStatuses: const [],
                priceAccess: ProductPreviewPriceAccess.restricted,
                primaryImagePath: product.primaryImage,
                primaryImageIsPrimary: product.primaryImage != null,
                fallbackVariantCount: product.activeCount,
              ),
            );
          },
        ),
      );
    },
  );
}

Map<String, Object?> _colorSlice(ProductColor color) => {
  'id': color.id,
  'name': color.name,
  'parts': [
    for (final part in color.parts)
      {
        'part_name': part.partName,
        'components': [
          for (final component in part.components)
            {
              'hex': component.hex,
              'color_name': component.colorName,
              'percentage': component.percentage,
            },
        ],
      },
  ],
};

Map<String, Object?> _imageSlice(ProductImageEntry image) => {
  'id': image.id,
  'product_color_id': image.productColorId,
  'image_url': image.storagePath,
  'image_type': image.imageType,
  'alt_text': image.altText,
  'is_primary': image.isPrimary,
  'sort_order': image.sortOrder,
};
