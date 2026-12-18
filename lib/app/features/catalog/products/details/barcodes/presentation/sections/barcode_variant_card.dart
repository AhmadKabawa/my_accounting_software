import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_count_label.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_entry_row.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_factory_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_factory_form.dart';

class BarcodeVariantCard extends StatefulWidget {
  const BarcodeVariantCard({
    super.key,
    required this.section,
    required this.variant,
    required this.readOnly,
    required this.controller,
    required this.barcodeType,
    required this.isManualType,
    required this.barcodeTypes,
    required this.onBarcodeTypeChanged,
    required this.onBarcodeChanged,
    required this.onAddFactory,
    required this.onGenerateInternal,
    this.useInlineFactoryForm = false,
    this.errorKey,
  });

  final ProductBarcodesSection section;
  final ProductBarcodeVariant variant;
  final bool readOnly;
  final TextEditingController controller;
  final String barcodeType;
  final bool isManualType;
  final List<String> barcodeTypes;
  final ValueChanged<String> onBarcodeTypeChanged;
  final ValueChanged<String> onBarcodeChanged;
  final Future<bool> Function() onAddFactory;
  final VoidCallback onGenerateInternal;
  final bool useInlineFactoryForm;
  final AppKey? errorKey;

  @override
  State<BarcodeVariantCard> createState() => _BarcodeVariantCardState();
}

class _BarcodeVariantCardState extends State<BarcodeVariantCard> {
  bool _showFactoryForm = false;

  @override
  Widget build(BuildContext context) {
    final entries = widget.section.entries
        .where((entry) => entry.variantId == widget.variant.id)
        .toList(growable: false);
    return Padding(
      padding: EdgeInsets.only(bottom: context.ui.spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText.raw(widget.variant.sku, type: AppTextType.titleSmall),
          SizedBox(height: context.ui.spacing.xs),
          BarcodeCountLabel(
            count: entries.where((entry) => entry.isActive).length,
          ),
          if (!widget.variant.isActive)
            const AppBadge(
              label: ProductBarcodesKeys.inactiveVariant,
              tone: AppBadgeTone.warning,
              size: AppBadgeSize.small,
            ),
          SizedBox(height: context.ui.spacing.xs),
          for (final entry in entries)
            BarcodeVariantEntryRow(
              section: widget.section,
              entry: entry,
              readOnly: widget.readOnly,
            ),
          if (entries.isEmpty) const AppText(ProductBarcodesKeys.noBarcodes),
          if (!widget.readOnly) ...[
            SizedBox(height: context.ui.spacing.sm),
            if (_showFactoryForm)
              BarcodeFactoryForm(
                section: widget.section,
                controller: widget.controller,
                barcodeType: widget.barcodeType,
                isManualType: widget.isManualType,
                barcodeTypes: widget.barcodeTypes,
                onBarcodeTypeChanged: widget.onBarcodeTypeChanged,
                onBarcodeChanged: widget.onBarcodeChanged,
                onAddFactory: widget.onAddFactory,
                errorKey: widget.errorKey,
                onCancel: () => setState(() => _showFactoryForm = false),
                onSaved: () => setState(() => _showFactoryForm = false),
              )
            else
              Wrap(
                spacing: context.ui.spacing.sm,
                runSpacing: context.ui.spacing.sm,
                children: [
                  AppButton(
                    ProductBarcodesKeys.addFactoryBarcode,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.secondary,
                    onPressed: () {
                      if (widget.useInlineFactoryForm) {
                        setState(() => _showFactoryForm = true);
                      } else {
                        _openFactoryDialog(context);
                      }
                    },
                  ),
                  AppButton(
                    ProductBarcodesKeys.generateInternalBarcode,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.secondary,
                    onPressed:
                        entries.any(
                          (entry) =>
                              entry.source == 'internal' && entry.isActive,
                        )
                        ? null
                        : widget.onGenerateInternal,
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _openFactoryDialog(BuildContext context) =>
      BarcodeFactoryDialog.show(
        context: context,
        section: widget.section,
        controller: widget.controller,
        barcodeType: widget.barcodeType,
        isManualType: widget.isManualType,
        barcodeTypes: widget.barcodeTypes,
        onBarcodeTypeChanged: widget.onBarcodeTypeChanged,
        onBarcodeChanged: widget.onBarcodeChanged,
        onAddFactory: widget.onAddFactory,
        errorKey: widget.errorKey,
      );
}
