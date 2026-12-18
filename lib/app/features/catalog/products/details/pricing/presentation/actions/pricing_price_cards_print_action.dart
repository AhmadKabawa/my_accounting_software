import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_price_card_batch.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_price_card_label_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/pricing_price_cards_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

final class PricingPriceCardsPrintAction {
  const PricingPriceCardsPrintAction._();

  static bool get isSupported =>
      (sl.isRegistered<BrowserPrintTransport>() &&
          sl<BrowserPrintTransport>().isAvailable) ||
      (sl.isRegistered<SerialPrintTransport>() &&
          sl<SerialPrintTransport>().isAvailable);

  static Future<void> show(
    BuildContext context, {
    required ProductDetailsScope scope,
    required ProductPricingState state,
  }) async {
    if (!isSupported) {
      MessageViewWidgets.showMessage(
        context,
        messageKey: ProductPricingKeys.priceCardsUnsupported,
        type: MessageType.warning,
      );
      return;
    }
    final pricingCubit = context.read<ProductPricingCubit>();
    final barcodeRepository = sl<ProductDetailsBarcodeSource>();
    final request = await showAppFormDialog<PriceCardsRequest>(
      context,
      (_) => PricingPriceCardsDialog(
        state: state,
        cubit: pricingCubit,
        barcodeRepository: barcodeRepository,
        scope: scope,
        scanService: sl<ScanService>(),
        titleKey: ProductPricingKeys.priceCardsTitle,
        selectionLabel: ProductPricingKeys.priceCardsSelection.tr(
          context: context,
        ),
        colorLabel: ProductPricingKeys.priceCardsColor.tr(context: context),
        sizeLabel: ProductPricingKeys.priceCardsSize.tr(context: context),
        manualLabel: ProductPricingKeys.priceCardsManual.tr(context: context),
        scanLabel: ProductPricingKeys.priceCardsScan.tr(context: context),
        sizeLabelText: ProductPricingKeys.priceCardsCardSize.tr(
          context: context,
        ),
        layoutLabel: ProductPricingKeys.priceCardsLayout.tr(context: context),
        thermalLabel: ProductPricingKeys.priceCardsThermal.tr(context: context),
        a4Label: ProductPricingKeys.priceCardsA4.tr(context: context),
        previewLabel: ProductPricingKeys.priceCardsPreview.tr(context: context),
        invalidCopiesLabel: ProductPricingKeys.priceCardsInvalidCopies.tr(
          context: context,
        ),
        noEligibleVariantsLabel: ProductPricingKeys.priceCardsNoEligibleVariants
            .tr(context: context),
        fixedNonBaseLabel: ProductPricingKeys.fixedNonBaseBadge.tr(
          context: context,
        ),
        originalPriceLabel: ProductPricingKeys.originalPriceLabel.tr(
          context: context,
        ),
        excludedLabel: ProductPricingKeys.priceCardsExcluded.tr(
          context: context,
        ),
        missingBarcodeLabel: ProductPricingKeys.priceCardsMissingBarcode.tr(
          context: context,
        ),
        priceMissingLabel: ProductPricingKeys.priceCardsMissingPrice.tr(
          context: context,
        ),
        rateMissingLabel: ProductPricingKeys.priceCardsMissingRate.tr(
          context: context,
        ),
      ),
    );
    if (request == null || !context.mounted) return;
    await _dispatch(context, request);
  }

  static Widget inline(
    BuildContext context, {
    required ProductDetailsScope scope,
    required ProductPricingState state,
    required ProductPricingCubit cubit,
  }) {
    if (!isSupported) {
      return const AppText(ProductPricingKeys.priceCardsUnsupported);
    }
    return PricingPriceCardsDialog(
      state: state,
      cubit: cubit,
      barcodeRepository: sl<ProductDetailsBarcodeSource>(),
      scope: scope,
      scanService: sl<ScanService>(),
      titleKey: ProductPricingKeys.priceCardsTitle,
      selectionLabel: ProductPricingKeys.priceCardsSelection.tr(
        context: context,
      ),
      colorLabel: ProductPricingKeys.priceCardsColor.tr(context: context),
      sizeLabel: ProductPricingKeys.priceCardsSize.tr(context: context),
      manualLabel: ProductPricingKeys.priceCardsManual.tr(context: context),
      scanLabel: ProductPricingKeys.priceCardsScan.tr(context: context),
      sizeLabelText: ProductPricingKeys.priceCardsCardSize.tr(context: context),
      layoutLabel: ProductPricingKeys.priceCardsLayout.tr(context: context),
      thermalLabel: ProductPricingKeys.priceCardsThermal.tr(context: context),
      a4Label: ProductPricingKeys.priceCardsA4.tr(context: context),
      previewLabel: ProductPricingKeys.priceCardsPreview.tr(context: context),
      invalidCopiesLabel: ProductPricingKeys.priceCardsInvalidCopies.tr(
        context: context,
      ),
      noEligibleVariantsLabel: ProductPricingKeys.priceCardsNoEligibleVariants
          .tr(context: context),
      fixedNonBaseLabel: ProductPricingKeys.fixedNonBaseBadge.tr(
        context: context,
      ),
      originalPriceLabel: ProductPricingKeys.originalPriceLabel.tr(
        context: context,
      ),
      excludedLabel: ProductPricingKeys.priceCardsExcluded.tr(context: context),
      missingBarcodeLabel: ProductPricingKeys.priceCardsMissingBarcode.tr(
        context: context,
      ),
      priceMissingLabel: ProductPricingKeys.priceCardsMissingPrice.tr(
        context: context,
      ),
      rateMissingLabel: ProductPricingKeys.priceCardsMissingRate.tr(
        context: context,
      ),
      onSubmitRequest: (request) => _dispatch(context, request),
    );
  }

  static Future<void> _dispatch(
    BuildContext context,
    PriceCardsRequest request,
  ) async {
    final batch = request.batch;
    final media = switch (batch.layout) {
      PriceCardLayout.a4Grid => MediaPresets.a4Sheet,
      PriceCardLayout.thermalPage => MediaSpec(
        kind: MediaKind.gap,
        widthMm: batch.size == PriceCardSize.mm50x30 ? 50 : 70,
        heightMm: batch.size == PriceCardSize.mm50x30 ? 30 : 50,
      ),
      PriceCardLayout.roll => MediaSpec(
        kind: MediaKind.continuous,
        widthMm: batch.size == PriceCardSize.mm50x30 ? 50 : 70,
        heightMm: batch.size == PriceCardSize.mm50x30 ? 30 : 50,
      ),
    };
    final profile = batch.layout == PriceCardLayout.roll
        ? sl<PrinterProfileResolver>().resolve(media)
        : PrinterProfiles.browser(media);
    final labels = batch.cards
        .map(PricingPriceCardLabelSpec.from)
        .toList(growable: false);
    final result = await sl<PrintLabelsUseCase>()(
      batch: LabelBatch(labels: labels, copies: batch.copies),
      profile: profile,
    );
    if (!context.mounted) return;
    switch (result) {
      case PrintLabelsDispatched():
        MessageViewWidgets.showMessage(
          context,
          messageKey: ProductPricingKeys.priceCardsDispatched,
          type: MessageType.success,
        );
      case PrintLabelsUnsupported(reason: _):
        MessageViewWidgets.showMessage(
          context,
          messageKey: ProductPricingKeys.priceCardsUnsupported,
          type: MessageType.warning,
        );
      case PrintLabelsFailed(error: _, kind: _):
        MessageViewWidgets.showMessage(
          context,
          messageKey: ProductPricingKeys.priceCardsFailed,
          type: MessageType.error,
        );
      case PrintLabelsInvalid(issue: _):
        MessageViewWidgets.showMessage(
          context,
          messageKey: ProductPricingKeys.priceCardsFailed,
          type: MessageType.error,
        );
    }
  }
}
