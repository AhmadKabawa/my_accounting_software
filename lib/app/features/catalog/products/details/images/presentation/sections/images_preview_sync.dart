import 'package:accounting_software/app/features/catalog/products/details/images/presentation/cubit/product_images_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

/// Converts persisted color preview rows to the IDs accepted by color_images.
/// Temporary colors are deliberately excluded until B-57 assigns real IDs.
List<int> productColorIdsFromPreview(ColorsPreviewSlice slice) {
  final ids = <int>{};
  for (final color in slice.values) {
    final key = color['key'];
    final id = color['id'];
    if (key is String && key.startsWith('id:') && id is int && id > 0) {
      ids.add(id);
    }
  }
  return ids.toList()..sort();
}

/// Publishes image preview and step-7 status from the same section snapshots
/// regardless of whether the images block has been opened.
void publishProductImagesPreview(
  ProductDetailsScope scope,
  ProductImagesSection productImages,
  ProductColorImagesSection colorImages,
) {
  if (scope.isDisposed) return;
  final values = <Map<String, Object?>>[
    for (final image in productImages.visibleImages)
      {
        'kind': 'product',
        'id': image.id,
        'temp_id': image.tempId,
        'product_color_id': null,
        'image_url': image.storagePath,
        'image_type': image.imageType,
        'alt_text': image.altText,
        'is_primary': image.isPrimary,
        'sort_order': image.sortOrder,
      },
    for (final image in colorImages.visibleImages)
      {
        'kind': 'color',
        'id': image.id,
        'temp_id': image.tempId,
        'product_color_id': image.productColorId,
        'image_url': image.storagePath,
        'image_type': image.imageType,
        'alt_text': image.altText,
        'is_primary': image.isPrimary,
        'sort_order': image.sortOrder,
      },
  ];
  scope.previewHub?.publish(ImagesPreviewSlice(values));

  final issues = productImages.validate();
  final complete =
      !productImages.loading && !productImages.failed && issues.isEmpty;
  scope.previewHub?.publish(
    StepStatusSlice(
      7,
      complete,
      complete
          ? 0
          : issues.isEmpty
          ? 1
          : issues.length,
      source: 'p9',
    ),
  );
}
