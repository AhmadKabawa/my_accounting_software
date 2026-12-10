import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/presentation/cubit/product_preview_cubit.dart';

/// Registers the page-scoped preview binder.
void registerPreviewDi() {
  sl.registerFactoryParam<ProductPreviewCubit, ProductPreviewCubitParams, void>(
    (params, _) => ProductPreviewCubit(
      params: params,
      accessCubit: sl<AccessCubit>(),
    ),
  );
}
