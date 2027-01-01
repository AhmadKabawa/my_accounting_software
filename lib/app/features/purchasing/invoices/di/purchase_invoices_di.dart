import 'package:accounting_software/app/core/storage/pending_write.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import '../data/repositories/purchase_invoice_print_remote.dart';
import '../domain/purchase_invoice_print_repository.dart';
import '../presentation/cubit/purchase_invoice_print_cubit.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_access.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/datasources/purchase_invoice_reference_remote_data_source.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/datasources/purchase_invoices_remote_data_source.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/datasources/purchase_invoices_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/repositories/purchase_invoice_reference_repository_impl.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/repositories/purchase_invoices_repository_impl.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoices_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoices_list_cubit.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_supplier_lookup_cubit.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_editor_cubit.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_form_cubit.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_form_stash.dart';

void initPurchaseInvoicesDI() {
  sl.registerLazySingleton<PurchaseInvoicePrintRepository>(
    () => PurchaseInvoicePrintRemote(sl<IApiClient>()),
  );
  sl.registerFactory(() => PurchaseInvoicePrintCubit(
    sl<PurchaseInvoicePrintRepository>(), sl<PrintDocumentService>()));

  sl.registerLazySingleton<PurchaseInvoicesRemoteDataSource>(
    () => PurchaseInvoicesRemoteDataSourceImpl(
      sl<IApiClient>(),
      writes: sl<PendingWrites>(),
      canReadCosts: () =>
          sl<AccessCubit>().can(PurchaseInvoiceAccess.costsPermission),
    ),
  );
  sl.registerLazySingleton<PurchaseInvoicesRepository>(
    () =>
        PurchaseInvoicesRepositoryImpl(sl<PurchaseInvoicesRemoteDataSource>()),
  );
  sl.registerLazySingleton<PurchaseInvoiceReferenceRemoteDataSource>(
    () => PurchaseInvoiceReferenceRemoteDataSource(sl<IApiClient>()),
  );
  sl.registerLazySingleton<PurchaseInvoiceReferenceRepository>(
    () => PurchaseInvoiceReferenceRepositoryImpl(
      sl<PurchaseInvoiceReferenceRemoteDataSource>(),
    ),
  );
  sl.registerFactory(
    () => PurchaseSupplierLookupCubit(
      repository: sl<PurchaseInvoiceReferenceRepository>(),
      canRead: () {
        final state = sl<AccessCubit>().state;
        final access = state.isReady ? state.snapshot : null;
        return access != null &&
            access.viewableBranches.isNotEmpty &&
            PurchaseInvoiceAccess.can(
              access,
              PurchaseInvoiceAccess.viewPermission,
            );
      },
    ),
  );
  sl.registerFactory(
    () => PurchaseInvoiceEditorCubit(
      repository: sl<PurchaseInvoicesRepository>(),
      readAccess: () {
        final state = sl<AccessCubit>().state;
        return state.isReady ? state.snapshot : null;
      },
    ),
  );
  sl.registerLazySingleton(PurchaseInvoiceFormStash.new);
  sl.registerFactory(
    () => PurchaseInvoiceFormCubit(
      invoices: sl<PurchaseInvoicesRepository>(),
      references: sl<PurchaseInvoiceReferenceRepository>(),
      stash: sl<PurchaseInvoiceFormStash>(),
      readAccess: () {
        final state = sl<AccessCubit>().state;
        return state.isReady ? state.snapshot : null;
      },
    ),
  );
  sl.registerFactory(
    () => PurchaseInvoicesListCubit(
      repository: sl<PurchaseInvoicesRepository>(),
      flashMessages: sl(),
      readAccess: () {
        final state = sl<AccessCubit>().state;
        return state.isReady ? state.snapshot : null;
      },
    ),
  );
}
