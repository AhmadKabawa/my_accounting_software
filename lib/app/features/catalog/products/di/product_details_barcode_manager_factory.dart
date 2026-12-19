import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

ProductDetailsBarcodeManager? createProductDetailsBarcodeManager({
  required int productId,
  required ProductPreviewHub previewHub,
}) {
  if (!sl.isRegistered<ProductBarcodesRepository>()) return null;
  return ProductBarcodesSection(
    productId: productId,
    repository: sl<ProductBarcodesRepository>(),
    previewHub: previewHub,
  );
}
