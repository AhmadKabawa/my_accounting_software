import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import '../cubit/product_pricing_cubit.dart';
import '../localization/product_pricing_keys.dart';
import '../../../shared/product_details_contracts.dart';

abstract final class PricingPriceCardsPrintAction {
  static bool get isSupported => sl.isRegistered<PrintDocumentService>();
  static Widget inline(
    BuildContext context, {
    required ProductDetailsScope scope,
    required ProductPricingState state,
    required ProductPricingCubit cubit,
    bool priceCards = true,
  }) => AppButton(
    ProductPricingKeys.priceCards,
    onPressed: state.variants.isEmpty
        ? null
        : () => scope.openPrint(
            state.variants.map((row) => row.variantId),
            priceCards: priceCards,
            priceListId: state.selectedPriceList?.id,
          ),
  );
}
