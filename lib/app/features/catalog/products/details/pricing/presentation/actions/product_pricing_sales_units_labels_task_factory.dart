import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/actions/pricing_price_cards_print_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit_provider.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_shell_keys.dart';

class ProductPricingSalesUnitsLabelsTaskFactory
    implements ProductDetailsSalesUnitsLabelsTaskFactory {
  const ProductPricingSalesUnitsLabelsTaskFactory();

  @override
  SalesUnitsPanelTask build(ProductDetailsScope scope) {
    final pricingCubit = sl.isRegistered<ProductPricingCubit>()
        ? ProductPricingCubitProvider.obtain(scope)
        : null;
    return SalesUnitsPanelTask(
      action: SalesUnitsAction.labels,
      labelKey: SalesUnitsShellKeys.primaryLabels,
      body: (plan) => _LabelsTaskBody(
        scope: scope,
        pricingCubit: pricingCubit,
        plan: plan,
      ),
    );
  }
}

class _LabelsTaskBody extends StatelessWidget {
  const _LabelsTaskBody({
    required this.scope,
    required this.pricingCubit,
    required this.plan,
  });

  final ProductDetailsScope scope;
  final ProductPricingCubit? pricingCubit;
  final SalesUnitsActionPlan plan;

  @override
  Widget build(BuildContext context) {
    final available = pricingCubit != null &&
        PricingPriceCardsPrintAction.isSupported;
    return Tooltip(
      message: available
          ? ProductPricingKeys.priceCards.tr(context: context)
          : ProductPricingKeys.priceCardsUnsupported.tr(context: context),
      child: pricingCubit == null
          ? AppButton(ProductPricingKeys.priceCards, onPressed: null)
          : BlocProvider.value(
              value: pricingCubit!,
              child: Builder(
                builder: (buttonContext) => AppButton(
                  ProductPricingKeys.priceCards,
                  onPressed: !available || !plan.canRun
                      ? null
                      : () => PricingPriceCardsPrintAction.show(
                          buttonContext,
                          scope: scope,
                          state: pricingCubit!.state,
                        ),
                ),
              ),
            ),
    );
  }
}
