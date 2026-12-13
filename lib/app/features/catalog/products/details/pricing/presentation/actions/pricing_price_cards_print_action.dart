import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_price_cards_document.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/pricing_price_cards_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

final class PricingPriceCardsPrintAction {
  const PricingPriceCardsPrintAction._();

  static bool get isSupported =>
      sl.isRegistered<PrintService>() && sl<PrintService>().capabilities.isSupported;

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
    final barcodeRepository = sl<ProductBarcodesRepository>();
    final request = await showAppFormDialog<PriceCardsRequest>(
      context,
      (_) => PricingPriceCardsDialog(
        state: state,
        cubit: pricingCubit,
        barcodeRepository: barcodeRepository,
        scope: scope,
        scanService: sl<ScanService>(),
        titleKey: ProductPricingKeys.priceCardsTitle,
        selectionLabel: ProductPricingKeys.priceCardsSelection.tr(context: context),
        colorLabel: ProductPricingKeys.priceCardsColor.tr(context: context),
        sizeLabel: ProductPricingKeys.priceCardsSize.tr(context: context),
        manualLabel: ProductPricingKeys.priceCardsManual.tr(context: context),
        scanLabel: ProductPricingKeys.priceCardsScan.tr(context: context),
        copiesLabel: ProductPricingKeys.priceCardsCopies.tr(context: context),
        secondPriceLabel: ProductPricingKeys.priceCardsSecondPrice.tr(context: context),
        sizeLabelText: ProductPricingKeys.priceCardsCardSize.tr(context: context),
        layoutLabel: ProductPricingKeys.priceCardsLayout.tr(context: context),
        thermalLabel: ProductPricingKeys.priceCardsThermal.tr(context: context),
        a4Label: ProductPricingKeys.priceCardsA4.tr(context: context),
        previewLabel: ProductPricingKeys.priceCardsPreview.tr(context: context),
        invalidCopiesLabel: ProductPricingKeys.priceCardsInvalidCopies.tr(context: context),
        noEligibleVariantsLabel: ProductPricingKeys.priceCardsNoEligibleVariants.tr(context: context),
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
}
