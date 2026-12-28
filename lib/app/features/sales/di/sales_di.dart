import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/features/sales/data/sales_repository_impl.dart';
import 'package:accounting_software/app/features/sales/data/sales_invoice_lookup_impl.dart';
import 'package:accounting_software/app/features/sales/domain/sales_invoice_lookup.dart';
import 'package:accounting_software/app/features/sales/domain/sales_repository.dart';
import 'package:accounting_software/app/features/sales/presentation/sales_receipt.dart';

void initSalesDI() {
  sl.registerLazySingleton<SalesRepository>(
    () => SalesRepositoryImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<SalesInvoiceLookup>(
    () => SalesInvoiceLookupImpl(sl<IApiClient>(), sl<SalesRepository>()),
  );
  sl.registerLazySingleton<SalesReceipt>(
    () => SalesReceipt(sl<PrintDocumentService>()),
  );
}
