import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

class PrintTemplateStructurePanel extends StatelessWidget {
  const PrintTemplateStructurePanel({
    super.key,
    required this.elements,
    required this.selectedIndex,
    required this.onSelect,
    required this.onAdd,
    required this.onMove,
    required this.onDuplicate,
    required this.onRemove,
    required this.enabled,
    required this.assetKeys,
  });

  final List<PrintTemplateElement> elements;
  final int? selectedIndex;
  final ValueChanged<int> onSelect;
  final ValueChanged<PrintTemplateElement> onAdd;
  final void Function(int from, int to) onMove;
  final ValueChanged<int> onDuplicate;
  final ValueChanged<int> onRemove;
  final bool enabled;
  final List<String> assetKeys;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(PrintTemplateKeys.structure, type: AppTextType.titleMedium),
        context.ui.spacing.gap(AppSpacing.sm),
        Wrap(
          spacing: context.ui.spacing.xs,
          runSpacing: context.ui.spacing.xs,
          children: [
            AppButton(PrintTemplateKeys.addField, onPressed: enabled
                ? () => onAdd(const PrintTextFieldElement(fieldId: 'productName'))
                : null, size: AppButtonSize.small),
            AppButton(PrintTemplateKeys.addText, onPressed: enabled
                ? () => onAdd(PrintStaticTextElement(PrintTemplateKeys.staticText.tr(context: context)))
                : null, size: AppButtonSize.small),
            AppButton(PrintTemplateKeys.addBarcode, onPressed: enabled
                ? () => onAdd(const PrintBarcodeElement(
                    fieldId: 'barcode',
                    symbology: BarcodeSymbology.code128,
                  ))
                : null, size: AppButtonSize.small),
            AppButton(PrintTemplateKeys.addImage, onPressed: enabled && assetKeys.isNotEmpty
                ? () => onAdd(PrintImageElement(
                    assetPath: assetKeys.first,
                    heightMm: 10,
                  ))
                : null, size: AppButtonSize.small),
            AppButton(PrintTemplateKeys.addRow, onPressed: enabled
                ? () => onAdd(const PrintTwoColumnRowElement(
                    left: PrintTextFieldElement(fieldId: 'color'),
                    right: PrintTextFieldElement(fieldId: 'size'),
                  ))
                : null, size: AppButtonSize.small),
          ],
        ),
        if (assetKeys.isEmpty)
          AppText(PrintTemplateKeys.noExistingAssets),
        context.ui.spacing.gap(AppSpacing.md),
        if (elements.isEmpty)
          AppText(PrintTemplateKeys.noElements)
        else
          for (var index = 0; index < elements.length; index++)
            Padding(
              padding: EdgeInsets.only(bottom: context.ui.spacing.xs),
              child: AppCard(
                padding: AppSpacing.sm,
                selected: selectedIndex == index,
                onTap: enabled ? () => onSelect(index) : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppText.raw(_elementLabel(context, elements[index])),
                    if (selectedIndex == index)
                      Wrap(
                        spacing: context.ui.spacing.xs,
                        children: [
                          AppButton(PrintTemplateKeys.moveUp,
                            size: AppButtonSize.small,
                            onPressed: enabled && index > 0
                                ? () => onMove(index, index - 1) : null),
                          AppButton(PrintTemplateKeys.moveDown,
                            size: AppButtonSize.small,
                            onPressed: enabled && index < elements.length - 1
                                ? () => onMove(index, index + 1) : null),
                          AppButton(PrintTemplateKeys.duplicateElement,
                            size: AppButtonSize.small,
                            onPressed: enabled ? () => onDuplicate(index) : null),
                          AppButton(PrintTemplateKeys.removeElement,
                            size: AppButtonSize.small,
                            variant: AppButtonVariant.outlined,
                            onPressed: enabled ? () => onRemove(index) : null),
                        ],
                      ),
                  ],
                ),
              ),
            ),
      ],
    ),
  );

  String _elementLabel(BuildContext context, PrintTemplateElement element) =>
      switch (element) {
        PrintTextFieldElement(:final fieldId) =>
          '${PrintTemplateKeys.field.tr(context: context)} · $fieldId',
        PrintStaticTextElement(:final text) =>
          '${PrintTemplateKeys.staticText.tr(context: context)} · $text',
        PrintBarcodeElement(:final fieldId, :final symbology) =>
          '${PrintTemplateKeys.barcode.tr(context: context)} · $fieldId · ${_barcodeLabel(context, symbology)}',
        PrintImageElement(:final assetPath) =>
          '${PrintTemplateKeys.image.tr(context: context)} · $assetPath',
        PrintTwoColumnRowElement() =>
          PrintTemplateKeys.twoColumnRow.tr(context: context),
      };

  String _barcodeLabel(BuildContext context, BarcodeSymbology value) =>
      switch (value) {
        BarcodeSymbology.code128 => PrintTemplateKeys.code128.tr(context: context),
        BarcodeSymbology.code39 => PrintTemplateKeys.code39.tr(context: context),
        BarcodeSymbology.ean13 => PrintTemplateKeys.ean13.tr(context: context),
        BarcodeSymbology.ean8 => PrintTemplateKeys.ean8.tr(context: context),
        BarcodeSymbology.upcA => PrintTemplateKeys.upcA.tr(context: context),
        BarcodeSymbology.upcE => PrintTemplateKeys.upcE.tr(context: context),
        BarcodeSymbology.itf14 => PrintTemplateKeys.itf14.tr(context: context),
      };
}