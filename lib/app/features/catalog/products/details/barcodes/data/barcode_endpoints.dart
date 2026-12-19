import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class ProductBarcodeEndpoints {
  static const variants = AppEndpoint('/rest/v1/v_variant_attributes');
  static const barcodes = AppEndpoint('/rest/v1/barcodes');
  static const productVariants = AppEndpoint('/rest/v1/product_variants');
  static const ownerPreflight = AppEndpoint('/rest/v1/rpc/find_barcode_owners');
}
