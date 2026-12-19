import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/barcode_owner.dart';

abstract interface class ProductBarcodesRemoteDataSource {
  Future<ApiResult<ProductBarcodesData>> load(int productId);

  Future<ApiResult<BarcodeOwner?>> findOwner(String barcode);

  Future<ApiResult<Map<String, BarcodeOwner>>> findOwners(
    List<String> barcodes,
  );
}
