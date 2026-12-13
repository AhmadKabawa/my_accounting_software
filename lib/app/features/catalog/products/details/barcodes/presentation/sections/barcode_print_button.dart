import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label_limits.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/use_cases/print_barcode_labels.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/dialogs/barcode_print_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcode_print_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';

class BarcodePrintButton extends StatelessWidget {
  const BarcodePrintButton({
    super.key,
    required this.section,
    this.productName,
    required this.hasUnsavedVariants,
  });

  final ProductBarcodesSection section;
  final String? productName;
  final bool hasUnsavedVariants;

  List<ProductBarcodeVariant> get _eligibleVariants => [
    for (final variant in section.activeVariants)
      if (_isEligible(variant)) variant,
  ];

  bool _isEligible(ProductBarcodeVariant variant) {
    final primary = section.primaryOf(variant.id);
    return primary != null &&
        primary.id != null &&
        !primary.generateInternal &&
        primary.barcode.trim().isNotEmpty;
  }

  bool get _dirty => hasUnsavedVariants || section.isDirty;

  AppKey? _disabledReason(PrintService? service) {
    if (_dirty) return BarcodePrintKeys.saveFirst;
    if (service == null || !service.capabilities.isSupported) {
      return BarcodePrintKeys.unsupported;
    }
    if (_eligibleVariants.isEmpty) {
      return BarcodePrintKeys.noEligibleVariants;
    }
    return null;
  }

  Future<void> _openDialog(BuildContext context) async {
    final variants = _eligibleVariants;
    final request = await showAppFormDialog<BarcodePrintRequest>(
      context,
      (_) => BarcodePrintDialog(variants: variants),
    );
    if (request == null || !context.mounted) return;

    final labels = [
      for (final variant in variants)
        if (request.variantIds.contains(variant.id))
          _labelFor(variant),
    ];
    final outcome = await sl<PrintBarcodeLabels>()(
      labels: labels,
      copies: request.copies,
      productName: productName,
    );
    if (!context.mounted) return;

    final skippedCount = outcome.skipped.length;
    switch (outcome.status) {
      case PrintLabelsStatus.dispatched:
        MessageViewWidgets.showMessage(
          context,
          messageKey: skippedCount == 0
              ? BarcodePrintKeys.dispatched
              : BarcodePrintKeys.dispatchedWithSkipped,
          messageArgs: skippedCount == 0
              ? null
              : {'count': skippedCount.toString()},
          type: skippedCount == 0 ? MessageType.success : MessageType.warning,
        );
      case PrintLabelsStatus.unsupported:
        MessageViewWidgets.showMessage(
          context,
          messageKey: BarcodePrintKeys.unsupported,
          type: MessageType.warning,
        );
      case PrintLabelsStatus.failed:
        MessageViewWidgets.showMessage(
          context,
          messageKey: skippedCount == 0
              ? BarcodePrintKeys.failed
              : BarcodePrintKeys.failedWithSkipped,
          messageArgs: skippedCount == 0
              ? null
              : {'count': skippedCount.toString()},
          type: MessageType.error,
        );
      case PrintLabelsStatus.outOfLimits:
        MessageViewWidgets.showMessage(
          context,
          messageKey: BarcodePrintKeys.overLimit,
          messageArgs: {
            'maxCopies': BarcodeLabelLimits.maxCopiesPerLabel.toString(),
            'maxTotal': BarcodeLabelLimits.maxTotalLabels.toString(),
          },
          type: MessageType.error,
        );
      case PrintLabelsStatus.nothingPrintable:
        MessageViewWidgets.showMessage(
          context,
          messageKey: skippedCount == 0
              ? BarcodePrintKeys.nothingPrintable
              : BarcodePrintKeys.allSkipped,
          messageArgs: skippedCount == 0
              ? null
              : {'count': skippedCount.toString()},
          type: MessageType.warning,
        );
    }
  }

  BarcodeLabel _labelFor(ProductBarcodeVariant variant) {
    final primary = section.primaryOf(variant.id)!;
    return BarcodeLabel(
      barcode: primary.barcode,
      barcodeType: primary.barcodeType,
      sku: variant.sku,
      colorName: variant.colorName,
      sizeName: variant.sizeName,
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = sl.isRegistered<PrintService>()
        ? sl<PrintService>()
        : null;
    final reason = _disabledReason(service);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_dirty)
          const InlineBanner(
            messageKey: BarcodePrintKeys.saveFirst,
            variant: InlineBannerVariant.warning,
          ),
        AppButton(
          BarcodePrintKeys.printLabels,
          onPressed: reason == null ? () => _openDialog(context) : null,
        ),
        if (reason != null && !_dirty)
          AppText(reason),
      ],
    );
  }
}
