import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/product_print_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

import '../localization/print_template_editor_keys.dart';
import '../localization/print_template_editor_property_keys.dart';
import 'print_template_editor_labels.dart';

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
    this.onUpload,
    this.showSection = true,
  });

  final Future<String?> Function()? onUpload;
  final bool showSection;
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
        AppText(
          PrintTemplateEditorKeys.structure,
          type: AppTextType.titleMedium,
        ),
        context.ui.spacing.gap(AppSpacing.sm),
        Wrap(
          spacing: context.ui.spacing.xs,
          runSpacing: context.ui.spacing.xs,
          children: [
            AppButton(
              PrintTemplateEditorKeys.addField,
              onPressed: enabled
                  ? () => onAdd(
                      const PrintTextFieldElement(fieldId: 'productName'),
                    )
                  : null,
              size: AppButtonSize.small,
            ),
            AppButton(
              PrintTemplateEditorKeys.addText,
              onPressed: enabled
                  ? () => onAdd(
                      PrintStaticTextElement(
                        PrintTemplateEditorPropertyKeys.staticText.tr(
                          context: context,
                        ),
                      ),
                    )
                  : null,
              size: AppButtonSize.small,
            ),
            AppButton(
              PrintTemplateEditorKeys.addBarcode,
              onPressed: enabled
                  ? () => onAdd(
                      const PrintBarcodeElement(
                        fieldId: 'barcode',
                        symbology: BarcodeSymbology.code128,
                      ),
                    )
                  : null,
              size: AppButtonSize.small,
            ),
            AppButton(
              PrintTemplateEditorKeys.addImage,
              onPressed: enabled && assetKeys.isNotEmpty
                  ? () => onAdd(
                      PrintImageElement(
                        assetPath: assetKeys.first,
                        heightMm: 10,
                      ),
                    )
                  : null,
              size: AppButtonSize.small,
            ),
            AppButton(
              PrintTemplateEditorKeys.addDivider,
              size: AppButtonSize.small,
              onPressed: enabled
                  ? () => onAdd(const PrintDividerElement())
                  : null,
            ),
            if (showSection)
              AppButton(
                PrintTemplateEditorKeys.addSection,
                size: AppButtonSize.small,
                onPressed: enabled
                    ? () => onAdd(
                        PrintSectionElement(
                          title: '',
                          children: const [
                            PrintTextFieldElement(fieldId: 'materials'),
                          ],
                        ),
                      )
                    : null,
              ),
            AppButton(
              PrintTemplateEditorPropertyKeys.uploadAsset,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: !enabled || onUpload == null
                  ? null
                  : () async {
                      final path = await onUpload!();
                      if (path != null && context.mounted) {
                        onAdd(PrintImageElement(assetPath: path, heightMm: 10));
                      }
                    },
            ),
            AppButton(
              ProductPrintKeys.brandLogo,
              size: AppButtonSize.small,
              onPressed: enabled
                  ? () => onAdd(const PrintImageElement.brandLogo(heightMm: 10))
                  : null,
            ),
            AppButton(
              PrintTemplateEditorKeys.addRow,
              onPressed: enabled
                  ? () => onAdd(
                      const PrintTwoColumnRowElement(
                        left: PrintTextFieldElement(fieldId: 'color'),
                        right: PrintTextFieldElement(fieldId: 'size'),
                      ),
                    )
                  : null,
              size: AppButtonSize.small,
            ),
          ],
        ),
        if (assetKeys.isEmpty)
          AppText(PrintTemplateEditorKeys.noExistingAssets),
        context.ui.spacing.gap(AppSpacing.md),
        if (elements.isEmpty)
          AppText(PrintTemplateEditorKeys.noElements)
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
                    AppText.raw(
                      PrintTemplateEditorLabels.element(
                        context,
                        elements[index],
                      ),
                    ),
                    if (selectedIndex == index)
                      Wrap(
                        spacing: context.ui.spacing.xs,
                        children: [
                          AppButton(
                            PrintTemplateEditorKeys.moveUp,
                            size: AppButtonSize.small,
                            onPressed: enabled && index > 0
                                ? () => onMove(index, index - 1)
                                : null,
                          ),
                          AppButton(
                            PrintTemplateEditorKeys.moveDown,
                            size: AppButtonSize.small,
                            onPressed: enabled && index < elements.length - 1
                                ? () => onMove(index, index + 1)
                                : null,
                          ),
                          AppButton(
                            PrintTemplateEditorKeys.duplicateElement,
                            size: AppButtonSize.small,
                            onPressed: enabled
                                ? () => onDuplicate(index)
                                : null,
                          ),
                          AppButton(
                            PrintTemplateEditorKeys.removeElement,
                            size: AppButtonSize.small,
                            variant: AppButtonVariant.outlined,
                            onPressed: enabled ? () => onRemove(index) : null,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
      ],
    ),
  );
}
