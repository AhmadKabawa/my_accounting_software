import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit_provider.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_header.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';

/// Price-list view filter and alerts, shown beside the pricing block title.
class ProductPricingHeaderAction extends StatelessWidget {
  const ProductPricingHeaderAction({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) {
    if (scope.productId == null || !sl.isRegistered<ProductPricingCubit>()) {
      return const SizedBox.shrink();
    }
    final controller = scope.salesUnitsViewController;
    final cubit = ProductPricingCubitProvider.obtain(scope);
    return ListenableBuilder(
      listenable: Listenable.merge([controller]),
      builder: (context, _) =>
          BlocBuilder<ProductPricingCubit, ProductPricingState>(
            bloc: cubit,
            builder: (context, state) => ProductPricingHeader(
              state: state,
              selectedPriceListIds:
                  controller?.state.query.priceListIds ?? const <int>{},
              onPriceListIdsChanged: (ids) =>
                  controller?.setPriceListFilter(ids),
              onOpenAlerts: () =>
                  scope.salesUnitsAlertsOpeners[SalesUnitsTab.price]?.call(),
            ),
          ),
    );
  }
}
