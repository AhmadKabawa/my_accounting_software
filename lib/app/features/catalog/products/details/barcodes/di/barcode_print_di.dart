import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/use_cases/print_barcode_labels.dart';

void registerBarcodePrintDi() {
  if (!sl.isRegistered<PrintBarcodeLabels>()) {
    sl.registerLazySingleton<PrintBarcodeLabels>(
      () => PrintBarcodeLabels(
        sl<PrintLabelsUseCase>(),
        sl<PrinterProfileResolver>(),
      ),
    );
  }
}
