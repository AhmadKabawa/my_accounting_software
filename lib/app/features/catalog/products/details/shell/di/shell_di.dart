import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/data/datasources/product_header_summary_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/data/datasources/product_header_summary_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/data/repositories/product_header_summary_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/repositories/product_header_summary_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/domain/use_cases/get_product_header_summary_use_case.dart';

/// Registers only read-only dependencies owned by the details shell.
void registerShellDi() {
  sl.registerLazySingleton<ProductHeaderSummaryRemoteDataSource>(
    () => ProductHeaderSummaryRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<ProductHeaderSummaryRepository>(
    () => ProductHeaderSummaryRepositoryImpl(
      sl<ProductHeaderSummaryRemoteDataSource>(),
    ),
  );
  sl.registerLazySingleton(
    () => GetProductHeaderSummaryUseCase(sl<ProductHeaderSummaryRepository>()),
  );
}
