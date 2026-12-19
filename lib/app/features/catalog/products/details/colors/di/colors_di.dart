import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import '../data/datasources/product_color_remote_data_source.dart';
import '../data/repositories/product_color_repository_impl.dart';
import '../domain/repositories/product_color_repository.dart';
import '../domain/use_cases/product_color_use_cases.dart';
import '../presentation/cubit/product_colors_cubit.dart';

void registerColorsDi() {
  sl.registerLazySingleton<ProductColorRemoteDataSource>(
    () => ProductColorRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<ProductColorRepository>(
    () => ProductColorRepositoryImpl(sl<ProductColorRemoteDataSource>()),
  );
  sl.registerLazySingleton(
    () => GetProductColorsUseCase(sl<ProductColorRepository>()),
  );
  sl.registerLazySingleton(
    () => GetActiveReferenceColorsUseCase(sl<ProductColorRepository>()),
  );
  sl.registerLazySingleton(
    () => GetColorIdsUsedByVariantsUseCase(sl<ProductColorRepository>()),
  );
  sl.registerFactoryParam<ProductColorsCubit, int, ProductPreviewHub>(
    (productId, previewHub) => ProductColorsCubit(
      productId: productId,
      getProductColors: sl<GetProductColorsUseCase>(),
      getReferences: sl<GetActiveReferenceColorsUseCase>(),
      getUsedColors: sl<GetColorIdsUsedByVariantsUseCase>(),
      previewHub: previewHub,
    ),
  );
}
