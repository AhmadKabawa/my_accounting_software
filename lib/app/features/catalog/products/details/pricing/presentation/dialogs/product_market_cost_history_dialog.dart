import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

abstract final class ProductMarketCostHistoryDialog {
  static Future<void> show(BuildContext context, int variantId) async {
    final cubit = context.read<ProductPricingCubit>();
    await cubit.loadVariantMarketCostHistory(variantId);
    if (!context.mounted) return;

    await showAppFormDialog<void>(
      context,
      (dialogContext) => BlocBuilder<ProductPricingCubit, ProductPricingState>(
        bloc: cubit,
        builder: (context, state) {
          final variant = state.variants
              .where((row) => row.variantId == variantId)
              .firstOrNull;
          final gap = SizedBox(height: context.ui.spacing.sm);
          return AppFormDialog(
            titleKey: ProductPricingKeys.marketCostHistory,
            saveLabelKey: ProductPricingKeys.closeHistory,
            cancelLabelKey: CommonKeys.cancel,
            onSave: () async => Navigator.of(dialogContext).pop(),
            saveEnabled: true,
            dirty: false,
            errorKey: state.failure?.messageKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (variant != null) AppText.raw(variant.sku),
                if (state.marketCostHistory.isEmpty)
                  const AppText(ProductPricingKeys.marketCostNoHistory)
                else
                  for (final item in state.marketCostHistory) ...[
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppDateText(
                            value: DateTime.tryParse(item.createdAt ?? ''),
                          ),
                          gap,
                          Row(
                            children: [
                              Expanded(
                                child: AppText(
                                  ProductPricingKeys.marketCostAmount,
                                ),
                              ),
                              AppText.raw(
                                ProductPricingFormatters.formatLookupMoney(
                                  context,
                                  item.inputAmount,
                                  state.currenciesById[item.inputCurrencyId],
                                ),
                              ),
                            ],
                          ),
                          gap,
                          Row(
                            children: [
                              Expanded(
                                child: AppText(
                                  ProductPricingKeys.marketCostBase,
                                ),
                              ),
                              AppText.raw(
                                ProductPricingFormatters.formatLookupMoney(
                                  context,
                                  item.baseCost,
                                  state.baseCurrency,
                                ),
                              ),
                            ],
                          ),
                          gap,
                          Row(
                            children: [
                              Expanded(
                                child: AppText(ProductPricingKeys.marketCostFx),
                              ),
                              AppText.raw(
                                item.exchangeRate ??
                                    ProductPricingKeys.notAvailable.tr(
                                      context: context,
                                    ),
                              ),
                            ],
                          ),
                          if (item.reason?.trim().isNotEmpty == true) ...[
                            gap,
                            AppText.raw(item.reason!),
                          ],
                        ],
                      ),
                    ),
                    gap,
                  ],
              ],
            ),
          );
        },
      ),
    );
    cubit.clearMarketCostHistory();
  }
}
