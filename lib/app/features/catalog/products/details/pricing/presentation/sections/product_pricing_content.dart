import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_price_cards_document.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/pricing_price_cards_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_header.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_rules_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_summary.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_variants_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_all_lists_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_matrix_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class ProductPricingContent extends StatefulWidget {
  const ProductPricingContent({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  State<ProductPricingContent> createState() => _ProductPricingContentState();
}

class _ProductPricingContentState extends State<ProductPricingContent> {
  String _section = 'prices';

  @override
  Widget build(BuildContext context) {
    final access = sl<AccessCubit>();
    final canManage = access.can(const Permission('pricing.manage'));
    final canViewCosts = access.can(const Permission('costs.view')) ||
        access.can(const Permission('costs.manage'));
    final canManageCosts = access.can(const Permission('costs.manage'));
    return BlocBuilder<ProductPricingCubit, ProductPricingState>(
      builder: (context, state) => _content(
        context, state, canManage, canViewCosts, canManageCosts,
      ),
    );
  }

  Widget _content(
    BuildContext context,
    ProductPricingState state,
    bool canManage,
    bool canViewCosts,
    bool canManageCosts,
  ) {
    if (!canManage && !canViewCosts) {
      return const InlineBanner(
        messageKey: ProductPricingKeys.noPermission,
        variant: InlineBannerVariant.warning,
      );
    }
    final cubit = context.read<ProductPricingCubit>();
    if (state.loading && state.priceLists.isEmpty) {
      return const Center(child: AppLoadingIndicator());
    }
    if (state.failure != null && state.priceLists.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(state.failure!.messageKey),
          AppButton(ProductPricingKeys.retry, onPressed: cubit.load),
        ],
      );
    }
    if (state.priceLists.isEmpty) {
      return const InlineBanner(
        messageKey: ProductPricingKeys.noLists,
        variant: InlineBannerVariant.warning,
      );
    }
    return _pricingBody(
      context, state, canManage, canViewCosts, canManageCosts,
    );
  }

  Widget _pricingBody(
    BuildContext context,
    ProductPricingState state,
    bool canManage,
    bool canViewCosts,
    bool canManageCosts,
  ) {
    final modelPrice = ProductPricingFormatters.inferModelPrice(state.variants);
    final noRate = state.exchangeRate == null ||
        state.variants.any((row) => row.priceSource.toUpperCase() == 'NO_RATE');
    final options = <AppChipOption<String>>[
      AppChipOption(
        value: 'prices',
        label: ProductPricingKeys.pricesTab.tr(context: context),
      ),
      if (canManage || canViewCosts)
        AppChipOption(
          value: 'rules',
          label: ProductPricingKeys.rulesTab.tr(context: context),
        ),
      if (canViewCosts)
        AppChipOption(
          value: 'costs',
          label: ProductPricingKeys.costsTab.tr(context: context),
        ),
    ];
    if (!options.any((option) => option.value == _section)) {
      _section = 'prices';
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProductPricingHeader(
          state: state,
          onPriceListChanged: context.read<ProductPricingCubit>().selectPriceList,
          onToggleBaseCurrency: context.read<ProductPricingCubit>().toggleBaseCurrencyPrices,
        ),
        AppChipSelect<String>(
          multiple: false,
          options: options,
          selected: {_section},
          onChanged: (values) {
            if (values.isNotEmpty) setState(() => _section = values.first);
          },
        ),
        if (state.failure != null)
          InlineBanner(
            messageKey: state.failure!.messageKey,
            variant: InlineBannerVariant.error,
          ),
        _successBanner(state),
        if (_section == 'prices') ...[
          if (!canManage)
            const InlineBanner(
              messageKey: ProductPricingKeys.noPermission,
              variant: InlineBannerVariant.info,
            ),
          if (state.showBaseCurrencyPrices)
            const InlineBanner(
              messageKey: ProductPricingKeys.baseCurrencyReadOnly,
              variant: InlineBannerVariant.info,
            ),
          if (state.rulePricingUnavailable || state.applicableRulesUnavailable)
            const InlineBanner(
              messageKey: ProductPricingKeys.ruleDataUnavailable,
              variant: InlineBannerVariant.warning,
            ),
          ProductPricingSummary(state: state, canViewCosts: false),
          if (noRate)
            const InlineBanner(
              messageKey: ProductPricingKeys.missingRateWarning,
              variant: InlineBannerVariant.warning,
            ),
          ProductPricingMatrixSection(
            state: state,
            canManage: canManage && !state.showBaseCurrencyPrices,
          ),
          ProductPricingAllListsSection(state: state),
          ProductPricingVariantsSection(
            state: state,
            canManage: canManage && !state.showBaseCurrencyPrices,
            canViewCosts: false,
            canManageCosts: false,
            modelPrice: modelPrice,
          ),
        ],
        if (_section == 'rules') ...[
          if (state.rulePricingUnavailable || state.applicableRulesUnavailable)
            const InlineBanner(
              messageKey: ProductPricingKeys.ruleDataUnavailable,
              variant: InlineBannerVariant.warning,
            ),
          _ruleOutcomeBanner(context, state),
          ProductPricingRulesSection(
            state: state,
            productId: widget.scope.productId!,
            canManage: canManage,
          ),
        ],
        if (_section == 'costs' && canViewCosts) ...[
          if (canManageCosts && state.baseCurrency == null)
            const InlineBanner(
              messageKey: ProductPricingKeys.noBaseCurrency,
              variant: InlineBannerVariant.warning,
            ),
          ProductPricingSummary(state: state, canViewCosts: true),
          ProductPricingVariantsSection(
            state: state,
            canManage: false,
            canViewCosts: true,
            canManageCosts: canManageCosts,
            modelPrice: null,
            showCostsOnly: true,
          ),
        ],
      ],
    );
  }


  Future<void> _printPriceCards(BuildContext context, ProductPricingState state) async {
    if (!sl.isRegistered<PrintService>() || !sl<PrintService>().capabilities.isSupported) {
      MessageViewWidgets.showMessage(
        context,
        messageKey: ProductPricingKeys.priceCardsUnsupported,
        type: MessageType.warning,
      );
      return;
    }
    final request = await showAppFormDialog<PriceCardsRequest>(
      context,
      (_) => PricingPriceCardsDialog(
        state: state,
        scope: widget.scope,
        scanService: sl<ScanService>(),
        titleKey: ProductPricingKeys.priceCardsTitle,
        selectionLabel: ProductPricingKeys.priceCardsSelection.tr(context: context),
        colorLabel: ProductPricingKeys.priceCardsColor.tr(context: context),
        sizeLabel: ProductPricingKeys.priceCardsSize.tr(context: context),
        manualLabel: ProductPricingKeys.priceCardsManual.tr(context: context),
        scanLabel: ProductPricingKeys.priceCardsScan.tr(context: context),
        copiesLabel: ProductPricingKeys.priceCardsCopies.tr(context: context),
        secondPriceLabel: ProductPricingKeys.priceCardsSecondPrice.tr(context: context),
        sizeLabelText: ProductPricingKeys.priceCardsSelection.tr(context: context),
        layoutLabel: ProductPricingKeys.priceCardsLayout.tr(context: context),
        thermalLabel: ProductPricingKeys.priceCardsThermal.tr(context: context),
        a4Label: ProductPricingKeys.priceCardsA4.tr(context: context),
        previewLabel: ProductPricingKeys.priceCardsPreview.tr(context: context),
        confirmLabel: ProductPricingKeys.confirm.tr(context: context),
        cancelLabel: ProductPricingKeys.cancel.tr(context: context),
        excludedLabel: ProductPricingKeys.priceCardsExcluded.tr(context: context),
        missingBarcodeLabel: ProductPricingKeys.priceCardsMissingBarcode.tr(context: context),
        priceMissingLabel: ProductPricingKeys.priceCardsMissingPrice.tr(context: context),
        rateMissingLabel: ProductPricingKeys.priceCardsMissingRate.tr(context: context),
      ),
    );
    if (request == null || !context.mounted) return;
    final copies = request.batch.layout == PriceCardLayout.a4Grid
        ? 1
        : request.batch.copies;
    final result = await sl<PrintService>().print(
      PrintJob(
        document: PricingPriceCardsDocument(batch: request.batch),
        copies: copies,
      ),
    );
    if (!context.mounted) return;
    switch (result) {
      case PrintDispatched():
        MessageViewWidgets.showMessage(
          context,
          messageKey: ProductPricingKeys.priceCardsDispatched,
          type: MessageType.success,
        );
      case PrintUnsupported():
        MessageViewWidgets.showMessage(
          context,
          messageKey: ProductPricingKeys.priceCardsUnsupported,
          type: MessageType.warning,
        );
      case PrintFailed():
        MessageViewWidgets.showMessage(
          context,
          messageKey: ProductPricingKeys.priceCardsFailed,
          type: MessageType.error,
        );
    }
  }

  Widget _successBanner(ProductPricingState state) => switch (state.successMessage) {
    ProductPricingSuccess.pricesSaved => const InlineBanner(
      messageKey: ProductPricingKeys.saveSuccess,
      variant: InlineBannerVariant.success,
    ),
    ProductPricingSuccess.automaticRestored => const InlineBanner(
      messageKey: ProductPricingKeys.clearSuccess,
      variant: InlineBannerVariant.success,
    ),
    ProductPricingSuccess.costSaved => const InlineBanner(
      messageKey: ProductPricingKeys.costSaved,
      variant: InlineBannerVariant.success,
    ),
    null => const SizedBox.shrink(),
  };

  Widget _ruleOutcomeBanner(BuildContext context, ProductPricingState state) {
    final outcome = state.ruleOutcome;
    if (outcome == null) return const SizedBox.shrink();
    if (outcome.kind == ProductRuleOutcomeKind.won) {
      return const InlineBanner(
        messageKey: ProductPricingKeys.ruleIsWinner,
        variant: InlineBannerVariant.success,
      );
    }
    return AppText.raw(
      ProductPricingKeys.ruleWasOverridden.tr(
        context: context,
        namedArgs: {'rule': outcome.winningRuleName ?? ProductPricingKeys.notAvailable.tr(context: context)},
      ),
    );
  }
}
