import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_repository.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/data/repositories/product_review_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/repositories/product_review_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/services/review_evaluator.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/use_cases/change_product_status_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/domain/use_cases/get_product_review_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/presentation/cubit/product_review_cubit.dart';

/// Registers the product review and lifecycle dependencies.
void registerPublishDi() {
  sl.registerLazySingleton<ReviewEvaluator>(() => const ReviewEvaluator());
  sl.registerLazySingleton<ProductReviewRepository>(
    () => ProductReviewRepositoryImpl(sl<IApiClient>(), sl<ReviewEvaluator>()),
  );
  sl.registerLazySingleton(
    () => GetProductReviewUseCase(sl<ProductReviewRepository>()),
  );
  sl.registerLazySingleton(
    () => ChangeProductStatusUseCase(sl<ProductReviewRepository>()),
  );
  sl.registerFactoryParam<ProductReviewCubit, int, void>(
    (productId, _) => ProductReviewCubit(
      productId: productId,
      getReview: sl<GetProductReviewUseCase>(),
      changeStatus: sl<ChangeProductStatusUseCase>(),
      productPricing: sl<ProductPricingRepository>(),
      accessCubit: sl<AccessCubit>(),
    ),
  );
}
