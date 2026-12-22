import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit_provider.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/widgets/product_quantity_sales_units_tab.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_variant_labels.dart';

/// Read-only quantity tab, wired to the existing pricing read model.
class ProductQuantitySalesUnitsBlock extends StatelessWidget {
  const ProductQuantitySalesUnitsBlock({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) {
    final productId = scope.productId;
    if (productId == null) {
      return const InlineBanner(
        messageKey: SalesUnitsKeys.viewStateUnavailable,
        variant: InlineBannerVariant.info,
      );
    }
    final controller = scope.salesUnitsViewController;
    if (controller == null) {
      return const InlineBanner(
        messageKey: SalesUnitsKeys.viewStateUnavailable,
        variant: InlineBannerVariant.error,
      );
    }
    final canViewInventory = sl<AccessCubit>().can(
      const Permission('inventory.view'),
    );
    if (!canViewInventory) {
      return const InlineBanner(
        messageKey: SalesUnitsKeys.quantityPermissionDenied,
        variant: InlineBannerVariant.warning,
      );
    }
    final access = sl<AccessCubit>();
    if (!access.can(const Permission('pricing.manage')) &&
        !access.can(const Permission('catalog.manage')) &&
        !access.can(const Permission('costs.view'))) {
      return const InlineBanner(
        messageKey: SalesUnitsKeys.viewStateUnavailable,
        variant: InlineBannerVariant.info,
      );
    }
    return BlocProvider.value(
      value: ProductPricingCubitProvider.obtain(scope),
      child: AnimatedBuilder(
        animation: scope.previewRevision,
        builder: (context, _) =>
            BlocBuilder<ProductPricingCubit, ProductPricingState>(
              buildWhen: (previous, current) =>
                  previous.variants != current.variants ||
                  previous.loading != current.loading ||
                  previous.failure != current.failure,
              builder: (context, state) => ProductQuantitySalesUnitsTab(
                controller: controller,
                tableController: scope.salesUnitsTableController,
                pendingDraftRows:
                    scope.latestPreviewSlice<VariantsPreviewSlice>()?.values ??
                    const [],
                state: state,
                canViewInventory: true,
                colorNamesByKey: SalesUnitsVariantLabels.colors(scope),
                sizeNamesById: SalesUnitsVariantLabels.sizes(scope),
                pendingNewVariantCount:
                    scope
                        .latestPreviewSlice<VariantsPreviewSlice>()
                        ?.values
                        .where((row) => row['id'] == null)
                        .length ??
                    0,
                onRetry: () => context.read<ProductPricingCubit>().load(),
              ),
            ),
      ),
    );
  }
}
