import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_print_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_publish_keys.dart';

class BarcodeSectionActions extends StatelessWidget {
  const BarcodeSectionActions({
    super.key,
    required this.section,
    required this.productName,
    required this.scanBarBuilder,
    required this.onFoundBarcode,
    required this.hasUnsavedVariants,
    required this.isSaving,
    required this.onSave,
    required this.readOnly,
    required this.bulkRequestedCount,
    required this.onGenerateInternalForEmpty,
  });

  final ProductBarcodesSection section;
  final String? productName;
  final Widget Function(ValueChanged<String> onFoundHere)? scanBarBuilder;
  final ValueChanged<String> onFoundBarcode;
  final bool hasUnsavedVariants;
  final bool isSaving;
  final Future<void> Function()? onSave;
  final bool readOnly;
  final int? bulkRequestedCount;
  final VoidCallback onGenerateInternalForEmpty;

  @override
  Widget build(BuildContext context) {
    final activeVariants = section.activeVariants;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (scanBarBuilder != null) scanBarBuilder!(onFoundBarcode),
        if (hasUnsavedVariants) ...[
          const InlineBanner(
            messageKey: ProductBarcodesKeys.unsavedVariantsInBarcodes,
            variant: InlineBannerVariant.warning,
          ),
          SizedBox(height: context.ui.spacing.xs),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              ProductPublishKeys.saveNow,
              isLoading: isSaving,
              onPressed: isSaving || onSave == null ? null : () => onSave!(),
            ),
          ),
        ],
        BarcodePrintButton(
          section: section,
          productName: productName,
          hasUnsavedVariants: hasUnsavedVariants,
        ),
        if (!readOnly) ...[
          SizedBox(height: context.ui.spacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              ProductBarcodesKeys.generateInternalForEmptyVariants,
              variant: AppButtonVariant.secondary,
              onPressed: activeVariants.isEmpty
                  ? null
                  : onGenerateInternalForEmpty,
            ),
          ),
        ],
        if (bulkRequestedCount != null)
          Padding(
            padding: EdgeInsets.only(top: context.ui.spacing.xs),
            child: AppText.raw(
              bulkRequestedCount == 0
                  ? ProductBarcodesKeys.bulkNoEmptyVariants.tr(context: context)
                  : ProductBarcodesKeys.bulkInternalRequested.tr(
                      context: context,
                      namedArgs: {'count': bulkRequestedCount.toString()},
                    ),
              type: AppTextType.bodySmall,
            ),
          ),
      ],
    );
  }
}
