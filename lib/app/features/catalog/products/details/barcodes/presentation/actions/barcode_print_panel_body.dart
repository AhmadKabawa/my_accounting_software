import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_panel.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/labels/barcode_label_limits.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/use_cases/print_barcode_labels.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/dialogs/barcode_print_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcode_print_keys.dart';

class BarcodePrintPanelBody extends StatelessWidget {
  const BarcodePrintPanelBody({
    super.key,
    required this.section,
    required this.variantIds,
  });

  final ProductBarcodesSection section;
  final List<int> variantIds;

  List<ProductBarcodeVariant> get _eligible => [
    for (final variant in section.activeVariants)
      if (variantIds.contains(variant.id) && _isEligible(variant)) variant,
  ];

  bool _isEligible(ProductBarcodeVariant variant) {
    final primary = section.primaryOf(variant.id);
    return primary != null &&
        primary.id != null &&
        !primary.generateInternal &&
        primary.barcode.trim().isNotEmpty;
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

  Future<void> _print(BuildContext context, BarcodePrintRequest request) async {
    final labels = [
      for (final variant in _eligible)
        if (request.variantIds.contains(variant.id)) _labelFor(variant),
    ];
    final outcome = await sl<PrintBarcodeLabels>()(
      labels: labels,
      copies: request.copies,
      media: request.media,
    );
    if (!context.mounted) return;
    final skipped = outcome.skipped.length;
    switch (outcome.status) {
      case BarcodePrintStatus.dispatched:
        MessageViewWidgets.showMessage(
          context,
          messageKey: skipped == 0
              ? BarcodePrintKeys.dispatched
              : BarcodePrintKeys.dispatchedWithSkipped,
          messageArgs: skipped == 0 ? null : {'count': skipped.toString()},
          type: skipped == 0 ? MessageType.success : MessageType.warning,
        );
      case BarcodePrintStatus.unsupported:
        MessageViewWidgets.showMessage(
          context,
          messageKey: BarcodePrintKeys.unsupported,
          type: MessageType.warning,
        );
      case BarcodePrintStatus.failed:
        MessageViewWidgets.showMessage(
          context,
          messageKey: skipped == 0
              ? BarcodePrintKeys.failed
              : BarcodePrintKeys.failedWithSkipped,
          messageArgs: skipped == 0 ? null : {'count': skipped.toString()},
          type: MessageType.error,
        );
      case BarcodePrintStatus.outOfLimits:
        MessageViewWidgets.showMessage(
          context,
          messageKey: BarcodePrintKeys.overLimit,
          messageArgs: {
            'maxCopies': BarcodeLabelLimits.maxCopiesPerLabel.toString(),
            'maxTotal': BarcodeLabelLimits.maxTotalLabels.toString(),
          },
          type: MessageType.error,
        );
      case BarcodePrintStatus.nothingPrintable:
        MessageViewWidgets.showMessage(
          context,
          messageKey: skipped == 0
              ? BarcodePrintKeys.nothingPrintable
              : BarcodePrintKeys.allSkipped,
          messageArgs: skipped == 0 ? null : {'count': skipped.toString()},
          type: MessageType.warning,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (section.isDirty) {
      return const SalesUnitsPanelForm(
        children: [
          InlineBanner(
            messageKey: BarcodePrintKeys.saveFirst,
            variant: InlineBannerVariant.warning,
          ),
        ],
      );
    }
    final eligible = _eligible;
    if (eligible.isEmpty)
      return const SalesUnitsPanelForm(
        children: [AppText(BarcodePrintKeys.noEligibleVariants)],
      );
    return BarcodePrintDialog(
      key: ValueKey(eligible.map((variant) => variant.id).join(',')),
      variants: eligible,
      onSubmitRequest: (request) => _print(context, request),
    );
  }
}
