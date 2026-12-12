import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/barcode_scan_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';

void registerBarcodeScanDi() {
  if (!sl.isRegistered<BarcodeScanCubit>()) {
    sl.registerFactoryParam<BarcodeScanCubit, ProductBarcodesSection, bool>(
      (section, canManage) => BarcodeScanCubit(
        section: section,
        repository: sl(),
        canManage: canManage,
      ),
    );
  }
}
