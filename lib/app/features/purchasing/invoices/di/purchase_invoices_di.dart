import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/datasources/purchase_invoices_remote_data_source.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/datasources/purchase_invoices_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/repositories/purchase_invoices_repository_impl.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoices_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoices_list_cubit.dart';
void initPurchaseInvoicesDI(){sl.registerLazySingleton<PurchaseInvoicesRemoteDataSource>(()=>PurchaseInvoicesRemoteDataSourceImpl(sl<IApiClient>()));sl.registerLazySingleton<PurchaseInvoicesRepository>(()=>PurchaseInvoicesRepositoryImpl(sl<PurchaseInvoicesRemoteDataSource>()));sl.registerFactory(()=>PurchaseInvoicesListCubit(repository:sl<PurchaseInvoicesRepository>(),flashMessages:sl()));}
