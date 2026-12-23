import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/create_product_draft_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/create_product_draft_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/create_product_draft_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/product_brand_slug_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/product_brand_slug_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/product_brand_slug_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/get_product_brand_slug_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_brand_slug_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_slug_generator.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/suggest_product_model_code_use_case.dart';
import '../data/product_quick_setup_remote.dart';
import '../domain/product_quick_setup.dart';

void registerWizardDi() {
  sl.registerLazySingleton<ProductQuickSetupRepository>(
    () => ProductQuickSetupRemote(sl<IApiClient>()),
  );
  sl.registerLazySingleton<CreateProductDraftRemoteDataSource>(
    () => CreateProductDraftRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<CreateProductDraftRepository>(
    () => CreateProductDraftRepositoryImpl(
      sl<CreateProductDraftRemoteDataSource>(),
    ),
  );
  sl.registerLazySingleton(
    () => CreateProductDraftUseCase(sl<CreateProductDraftRepository>()),
  );
  sl.registerLazySingleton<ProductBrandSlugRemoteDataSource>(
    () => ProductBrandSlugRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<ProductBrandSlugRepository>(
    () =>
        ProductBrandSlugRepositoryImpl(sl<ProductBrandSlugRemoteDataSource>()),
  );
  sl.registerLazySingleton(
    () => GetProductBrandSlugUseCase(sl<ProductBrandSlugRepository>()),
  );
  sl.registerLazySingleton(ProductSlugGenerator.new);
  sl.registerFactory(
    () => ProductWizardCubit(
      createDraft: sl<CreateProductDraftUseCase>(),
      getBrandSlug: sl<GetProductBrandSlugUseCase>(),
      slugGenerator: sl<ProductSlugGenerator>(),
      suggestModelCode: sl<SuggestProductModelCodeUseCase>(),
    ),
  );
}
