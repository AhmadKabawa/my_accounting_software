import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

/// Adapts the barcode owner's repository to the shared product-details contract.
final class ProductBarcodesPricingAdapter
    implements ProductDetailsBarcodeSource {
  const ProductBarcodesPricingAdapter(this._repository);

  final ProductBarcodesRepository _repository;

  @override
  Future<Either<Failure, List<ProductDetailsBarcode>>> loadActiveBarcodes(
    int productId,
  ) async {
    final result = await _repository.load(productId);
    return result.map(
      (data) => data.entries
          .map(
            (entry) => ProductDetailsBarcode(
              variantId: entry.variantId,
              barcode: entry.barcode,
              barcodeType: entry.barcodeType,
              isPrimary: entry.isPrimary,
              isActive: entry.isActive,
            ),
          )
          .toList(),
    );
  }
}
