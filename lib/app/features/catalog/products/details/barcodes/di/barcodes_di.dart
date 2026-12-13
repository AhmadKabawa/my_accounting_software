import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/datasources/product_barcodes_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/datasources/product_barcodes_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/repositories/product_barcodes_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/data/repositories/product_barcodes_pricing_adapter.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/di/barcode_scan_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/di/barcode_print_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

void registerBarcodesDi() {
  registerBarcodeScanDi();
  registerBarcodePrintDi();
  if (!sl.isRegistered<ProductBarcodesRemoteDataSource>()) {
    sl.registerLazySingleton<ProductBarcodesRemoteDataSource>(
      () => ProductBarcodesRemoteDataSourceImpl(sl<IApiClient>()),
    );
  }
  if (!sl.isRegistered<ProductBarcodesRepository>()) {
    sl.registerLazySingleton<ProductBarcodesRepository>(
      () => ProductBarcodesRepositoryImpl(
        sl<ProductBarcodesRemoteDataSource>(),
      ),
    );
  }
  if (!sl.isRegistered<ProductDetailsBarcodeSource>()) {
    sl.registerLazySingleton<ProductDetailsBarcodeSource>(
      () => ProductBarcodesPricingAdapter(sl<ProductBarcodesRepository>()),
    );
  }
}
