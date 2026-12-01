import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/catalog_lookup_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/product_definition_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/product_definition_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/products_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/products_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/data/repositories/catalog_lookup_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/data/repositories/product_definition_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/data/repositories/products_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/catalog_lookup_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/product_definition_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/products_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_products_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/save_product_definition_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/products_list_cubit.dart';

void initProductsDI() {
  sl.registerLazySingleton<CatalogLookupRemoteDataSource>(
    () => CatalogLookupRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<CatalogLookupRepository>(
    () => CatalogLookupRepositoryImpl(sl<CatalogLookupRemoteDataSource>()),
  );
  sl.registerLazySingleton(
    () => GetCatalogLookupUseCase(sl<CatalogLookupRepository>()),
  );
  sl.registerLazySingleton<ProductsRemoteDataSource>(
    () => ProductsRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<ProductsRepository>(
    () => ProductsRepositoryImpl(sl<ProductsRemoteDataSource>()),
  );
  sl.registerLazySingleton(() => GetProductsUseCase(sl<ProductsRepository>()));
  sl.registerLazySingleton<ProductDefinitionRemoteDataSource>(
    () => ProductDefinitionRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<ProductDefinitionRepository>(
    () => ProductDefinitionRepositoryImpl(
      sl<ProductDefinitionRemoteDataSource>(),
    ),
  );
  sl.registerLazySingleton(
    () => SaveProductDefinitionUseCase(sl<ProductDefinitionRepository>()),
  );
  sl.registerFactoryParam<ProductsListCubit, ProductListQuery, void>(
    (query, _) => ProductsListCubit(
      getProducts: sl<GetProductsUseCase>(),
      flashMessages: sl(),
      initialQuery: query,
    ),
  );
}
