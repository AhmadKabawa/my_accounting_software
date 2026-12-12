import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/navigation/product_price_rule_editor.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_dialogs.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_cost_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class ProductPricingContent extends StatelessWidget {
  static const int suggestedRulePriority = -2147483648;

  const ProductPricingContent({super.key, required this.scope});
  final ProductDetailsScope scope;

  @override
  Widget build(BuildContext context) {
    final access = sl<AccessCubit>();
    final canManage = access.can(const Permission('pricing.manage'));
    final canViewCosts = access.can(const Permission('costs.view')) || access.can(const Permission('costs.manage'));
    final canManageCosts = access.can(const Permission('costs.manage'));
    return BlocBuilder<ProductPricingCubit, ProductPricingState>(
      builder: (context, state) {
        final cubit = context.read<ProductPricingCubit>();
        if (state.loading && state.priceLists.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.failure != null && state.priceLists.isEmpty) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AppText(state.failure!.messageKey),
            AppButton(ProductPricingKeys.retry, onPressed: cubit.load, variant: AppButtonVariant.secondary),
          ]);
        }
        if (state.priceLists.isEmpty) {
          return const InlineBanner(messageKey: ProductPricingKeys.noLists, variant: InlineBannerVariant.warning);
        }
        final variants = state.variants;
        final modelPrice = ProductPricingFormatters.inferModelPrice(variants);
        final missingPrice = variants.where((item) => item.effectivePrice == null || item.priceSource.toUpperCase() == 'NONE').length;
        final missingCost = variants.where((item) => item.averageCost == null && item.lastPurchaseCost == null).length;
        final belowCost = variants.where((item) => item.profitMargin != null && ProductPricingFormatters.isNegative(item.profitMargin!)).length;
        final winningRules = variants.map((item) => item.winningRuleName).whereType<String>().toSet().toList()..sort();
        final noRate = state.exchangeRate == null || variants.any((item) => item.priceSource.toUpperCase() == 'NO_RATE');
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (!canManage) const InlineBanner(messageKey: ProductPricingKeys.noPermission, variant: InlineBannerVariant.info),
          SearchableDropdown<ProductPricingPriceList>(
            options: state.priceLists,
            labelKey: ProductPricingKeys.priceList,
            value: state.selectedPriceList,
            optionLabel: (item) => ProductPricingKeys.priceListOption.tr(context: context, namedArgs: {'name': item.name, 'currency': item.currencyCode}),
            optionSubtitle: (item) => item.isDefault ? ProductPricingKeys.defaultList.tr(context: context) : item.priceType,
            onChanged: (item) { if (item != null) cubit.selectPriceList(item); },
            clearable: false,
            showAllOption: false,
            mode: SearchableDropdownMode.panel,
          ),
          if (state.selectedPriceList != null && state.baseCurrency != null &&
              state.selectedPriceList!.currencyId != state.baseCurrency!.id)
            AppText.raw(
              ProductPricingKeys.exchangeRate.tr(
                context: context,
                namedArgs: {
                  'from': state.exchangeRateIsPriceToBase ? state.selectedPriceList!.currencyCode : state.baseCurrency!.code,
                  'rate': state.exchangeRate ?? ProductPricingKeys.missingRate.tr(context: context),
                  'to': state.exchangeRateIsPriceToBase ? state.baseCurrency!.code : state.selectedPriceList!.currencyCode,
                },
              ),
              type: AppTextType.bodySmall,
            ),
          if (state.selectedPriceList != null)
            Wrap(spacing: context.ui.spacing.sm, runSpacing: context.ui.spacing.xs, children: [
              AppBadge(label: ProductPricingKeys.currency, tone: AppBadgeTone.neutral),
              AppText.raw(state.selectedPriceList!.currencyCode),
              if (state.selectedPriceList!.isDefault) const AppBadge(label: ProductPricingKeys.defaultList, tone: AppBadgeTone.success),
            ]),
          context.ui.spacing.gap(AppSpacing.sm),
          Wrap(spacing: context.ui.spacing.sm, runSpacing: context.ui.spacing.sm, children: [
            _summary(ProductPricingKeys.summaryMissingPrice, missingPrice),
            if (canViewCosts) _summary(ProductPricingKeys.summaryMissingCost, missingCost),
            if (canViewCosts) _summary(ProductPricingKeys.summaryBelowCost, belowCost),
          ]),
          if (noRate) const InlineBanner(messageKey: ProductPricingKeys.missingRateWarning, variant: InlineBannerVariant.warning),
          if (state.failure != null) InlineBanner(messageKey: state.failure!.messageKey, variant: InlineBannerVariant.error),
          if (state.successMessage == 'saved') const InlineBanner(messageKey: ProductPricingKeys.saveSuccess, variant: InlineBannerVariant.success),
          if (state.successMessage == 'cleared') const InlineBanner(messageKey: ProductPricingKeys.clearSuccess, variant: InlineBannerVariant.success),
          if (state.successMessage == 'cost') const InlineBanner(messageKey: ProductPricingKeys.costSaved, variant: InlineBannerVariant.success),
          if (canManageCosts && canViewCosts && state.baseCurrency == null)
            const InlineBanner(messageKey: ProductPricingKeys.noBaseCurrency, variant: InlineBannerVariant.warning),
          if (state.ruleOutcome == 'winner') const InlineBanner(messageKey: ProductPricingKeys.ruleIsWinner, variant: InlineBannerVariant.success),
          if (state.ruleOutcome != null && state.ruleOutcome!.startsWith('overridden:'))
            AppText.raw(ProductPricingKeys.ruleWasOverridden.tr(
              context: context,
              namedArgs: {'rule': state.ruleOutcome!.substring('overridden:'.length)},
            )),
          const AppText(ProductPricingKeys.rules, type: AppTextType.titleMedium),
          if (winningRules.isEmpty)
            const AppText(ProductPricingKeys.emptyRules, type: AppTextType.bodySmall)
          else
            Wrap(
              spacing: context.ui.spacing.sm,
              runSpacing: context.ui.spacing.xs,
              children: [
                for (final rule in winningRules)
                  AppBadge(
                    label: ProductPricingKeys.ruleName,
                    labelArgs: {'name': rule},
                    tone: AppBadgeTone.info,
                  ),
              ],
            ),
          if (canManage)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                ProductPricingKeys.newProductRule,
                onPressed: state.saving ? null : () async {
                  final saved = await sl<ProductPriceRuleEditor>().show(
                    context: context,
                    productId: scope.productId!,
                    priceListId: state.selectedPriceList!.id,
                    suggestedPriority: suggestedRulePriority,
                  );
                  if (saved != null && context.mounted) await cubit.reloadAndCheckRule(saved);
                },
                variant: AppButtonVariant.secondary,
              ),
            ),
          context.ui.spacing.gap(AppSpacing.sm),
          const AppText(ProductPricingKeys.variants, type: AppTextType.titleMedium),
          if (variants.isEmpty && !state.loading)
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const AppText(ProductPricingKeys.noVariants),
              AppButton(ProductPricingKeys.goVariants, onPressed: () => scope.navigateTo(const ProductDetailsLocation(tab: ProductDetailsTab.variants)), variant: AppButtonVariant.secondary),
            ])
          else ...[
            if (canManageCosts && canViewCosts && state.baseCurrency != null)
              AppButton(ProductPricingKeys.editCost, onPressed: state.saving ? null : () => ProductPricingCostDialog.edit(context, variants.map((e) => e.variantId).toList(), null, state.baseCurrency!), variant: AppButtonVariant.secondary),
            if (canManage)
              Wrap(spacing: context.ui.spacing.sm, runSpacing: context.ui.spacing.sm, children: [
                AppButton(ProductPricingKeys.setModelPrice, onPressed: state.saving ? null : () => ProductPricingDialogs.editPrice(context, variants.map((e) => e.variantId).toList(), variants, state.selectedPriceList!, state.currencyDecimalPlaces, state.currencyRoundingMethod, state.currencyRoundingIncrement, state.exchangeRate, state.exchangeRateIsPriceToBase), isLoading: state.saving),
                AppButton(ProductPricingKeys.setSelectedPrice, onPressed: state.saving || state.selectedVariantIds.isEmpty ? null : () => ProductPricingDialogs.editPrice(context, state.selectedVariantIds.toList(), variants, state.selectedPriceList!, state.currencyDecimalPlaces, state.currencyRoundingMethod, state.currencyRoundingIncrement, state.exchangeRate, state.exchangeRateIsPriceToBase), variant: AppButtonVariant.secondary),
                AppButton(ProductPricingKeys.clearAutomatic, onPressed: state.saving || state.selectedVariantIds.isEmpty ? null : () => ProductPricingDialogs.clearAutomatic(context, state.selectedVariantIds.toList(), variants), variant: AppButtonVariant.outlined),
                AppButton(ProductPricingKeys.select, onPressed: cubit.selectAll, variant: AppButtonVariant.text),
              ]),
            if (state.loading) const LinearProgressIndicator(),
            for (final item in variants)
              Padding(
                padding: EdgeInsets.only(top: context.ui.spacing.sm),
                child: AppCard(
                  selected: state.selectedVariantIds.contains(item.variantId),
                  onTap: canManage ? () => cubit.toggleVariant(item.variantId) : null,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: AppText.raw(ProductPricingKeys.variantIdentity.tr(context: context, namedArgs: {'color': item.colorName ?? ProductPricingKeys.notAvailable.tr(context: context), 'size': item.sizeName ?? ProductPricingKeys.notAvailable.tr(context: context), 'sku': item.sku}), type: AppTextType.titleSmall)),
                      if (item.hasFuturePrice) const AppBadge(label: ProductPricingKeys.scheduled, tone: AppBadgeTone.warning, size: AppBadgeSize.small),
                    ]),
                    AppText.raw(ProductPricingKeys.priceValue.tr(context: context, namedArgs: {'amount': ProductPricingFormatters.formatPrice(context, item.effectivePrice, state.selectedPriceList!, state.currencyDecimalPlaces, state.currencyRoundingMethod, state.currencyRoundingIncrement)})),
                    AppText.raw(ProductPricingKeys.sourceValue.tr(context: context, namedArgs: {'source': ProductPricingFormatters.source(context, item.priceSource)}), type: AppTextType.bodySmall),
                    if (item.winningRuleName != null)
                      AppText.raw(ProductPricingKeys.ruleWinnerValue.tr(context: context, namedArgs: {'rule': item.winningRuleName ?? ProductPricingKeys.notAvailable.tr(context: context)}), type: AppTextType.bodySmall),
                    if (canManage && modelPrice != null &&
                        (item.effectivePrice == null || item.priceSource.toUpperCase() == 'NONE'))
                      AppButton(
                        ProductPricingKeys.copyModelPrice,
                        onPressed: state.saving ? null : () => ProductPricingDialogs.copyModelPrice(context, item, modelPrice, state.exchangeRate, state.exchangeRateIsPriceToBase),
                        size: AppButtonSize.small,
                        variant: AppButtonVariant.secondary,
                      ),
                    if (canViewCosts) ...[
                      AppText.raw(ProductPricingKeys.averageCostValue.tr(context: context, namedArgs: {'amount': ProductPricingFormatters.formatLookupMoney(context, item.averageCost, state.baseCurrency)}), type: AppTextType.bodySmall),
                      AppText.raw(ProductPricingKeys.lastPurchaseCostValue.tr(context: context, namedArgs: {'amount': ProductPricingFormatters.formatLookupMoney(context, item.lastPurchaseCost, state.baseCurrency)}), type: AppTextType.bodySmall),
                      AppText.raw(ProductPricingKeys.marginValue.tr(context: context, namedArgs: {'margin': item.profitMargin ?? ProductPricingKeys.notAvailable.tr(context: context)}), type: AppTextType.bodySmall),
                      if (canManageCosts && state.baseCurrency != null)
                        AppButton(ProductPricingKeys.editCost, onPressed: state.saving ? null : () => ProductPricingCostDialog.edit(context, [item.variantId], item.variantId, state.baseCurrency!), size: AppButtonSize.small, variant: AppButtonVariant.secondary),
                    ],
                  ]),
                ),
              ),
          ],
        ]);
      },
    );
  }

  Widget _summary(AppKey key, int count) =>
      AppBadge(label: key, labelArgs: {'count': '$count'}, tone: count > 0 ? AppBadgeTone.warning : AppBadgeTone.success);
}
