import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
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
  });

  final List<PrintTemplateElement> elements;
  final int? selectedIndex;
  final ValueChanged<int> onSelect;
  final ValueChanged<PrintTemplateElement> onAdd;
  final void Function(int from, int to) onMove;
  final ValueChanged<int> onDuplicate;
  final ValueChanged<int> onRemove;
  final bool enabled;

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
                ? () => onAdd(const PrintStaticTextElement('VAUDE'))
                : null, size: AppButtonSize.small),
            AppButton(PrintTemplateKeys.addBarcode, onPressed: enabled
                ? () => onAdd(const PrintBarcodeElement(
                    fieldId: 'barcode',
                    symbology: BarcodeSymbology.code128,
                  ))
                : null, size: AppButtonSize.small),
            AppButton(PrintTemplateKeys.addImage, onPressed: enabled
                ? () => onAdd(const PrintImageElement(
                    assetPath: '',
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
                    AppText.raw(_elementLabel(elements[index])),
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

  String _elementLabel(PrintTemplateElement element) => switch (element) {
    PrintTextFieldElement(:final fieldId) => 'Field · $fieldId',
    PrintStaticTextElement(:final text) => 'Text · $text',
    PrintBarcodeElement(:final fieldId, :final symbology) =>
      'Barcode · $fieldId · ${symbology.name}',
    PrintImageElement(:final assetPath) => 'Image · $assetPath',
    PrintTwoColumnRowElement() => 'Two-column row',
  };
}