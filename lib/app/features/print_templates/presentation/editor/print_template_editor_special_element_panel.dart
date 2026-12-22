import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'print_template_image_properties.dart';
import 'print_template_section_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

import '../localization/print_template_editor_keys.dart';
import '../localization/print_template_editor_property_keys.dart';
import 'print_template_property_fields.dart';
import 'print_template_row_panel.dart';
import 'print_template_editor_labels.dart';
import 'print_template_input_formatters.dart';

class PrintTemplateEditorSpecialElementPanel extends StatelessWidget {
  const PrintTemplateEditorSpecialElementPanel({
    super.key,
    required this.element,
    required this.enabled,
    required this.assetKeys,
    required this.heightController,
    required this.widthController,
    required this.onChanged,
    this.onUpload,
    required this.valueController,
  });

  final Future<String?> Function()? onUpload;
  final TextEditingController valueController;
  final PrintTemplateElement element;
  final bool enabled;
  final Set<String> assetKeys;
  final TextEditingController heightController;
  final TextEditingController widthController;
  final ValueChanged<PrintTemplateElement> onChanged;

  @override
  Widget build(BuildContext context) => switch (element) {
    PrintBarcodeElement() => _barcode(context, element as PrintBarcodeElement),
    PrintImageElement() => PrintTemplateImageProperties(
      item: element as PrintImageElement,
      enabled: enabled,
      assetKeys: assetKeys,
      heightController: heightController,
      widthController: widthController,
      onUpload: onUpload,
      onChanged: onChanged,
    ),
    PrintDividerElement() => AppTextField(
      controller: heightController,
      labelKey: PrintTemplateEditorPropertyKeys.dividerThickness,
      enabled: enabled,
      fieldWidth: AppFieldWidth.small,
      keyboardType: TextInputType.number,
      inputFormatters: [PrintTemplateInputFormatters.decimal],
      onChanged: (text) {
        if (double.tryParse(text) case final thickness?) {
          onChanged(PrintDividerElement(thicknessMm: thickness));
        }
      },
    ),
    PrintSectionElement() => PrintTemplateSectionPanel(
      section: element as PrintSectionElement,
      enabled: enabled,
      assetKeys: assetKeys,
      titleController: valueController,
      onUpload: onUpload,
      onChanged: onChanged,
    ),
    PrintTwoColumnRowElement() => PrintTemplateRowPanel(
      row: element as PrintTwoColumnRowElement,
      enabled: enabled,
      assetKeys: assetKeys,
      onUpload: onUpload,
      leftRatioController: heightController,
      rightRatioController: widthController,
      onChanged: onChanged,
    ),
    _ => AppText(PrintTemplateEditorKeys.selectElement),
  };

  Widget _barcode(BuildContext context, PrintBarcodeElement item) => Column(
    spacing: context.ui.spacing.md,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PrintTemplateFieldPicker(
        selected: item.fieldId,
        enabled: enabled,
        onChanged: (id) => onChanged(
          PrintBarcodeElement(
            fieldId: id,
            symbology: item.symbology,
            showValue: item.showValue,
            heightMm: item.heightMm,
          ),
        ),
        allowedIds: const ['barcode'],
      ),
      AppTextField(
        controller: heightController,
        labelKey: PrintTemplateEditorPropertyKeys.height,
        enabled: enabled,
        keyboardType: TextInputType.number,
        inputFormatters: [PrintTemplateInputFormatters.decimal],
        textDirection: TextDirection.ltr,
        onChanged: (value) => onChanged(
          PrintBarcodeElement(
            fieldId: item.fieldId,
            symbology: item.symbology,
            showValue: item.showValue,
            heightMm: double.tryParse(value) ?? item.heightMm,
          ),
        ),
      ),
      AppSwitch(
        value: item.showValue,
        labelKey: PrintTemplateEditorPropertyKeys.showValue,
        onChanged: enabled
            ? (value) => onChanged(
                PrintBarcodeElement(
                  fieldId: item.fieldId,
                  symbology: item.symbology,
                  showValue: value,
                  heightMm: item.heightMm,
                ),
              )
            : null,
      ),
      AppChipSelect<BarcodeSymbology>(
        multiple: false,
        selected: {item.symbology},
        enabled: enabled,
        options: [
          for (final value in BarcodeSymbology.values)
            AppChipOption(
              value: value,
              label: PrintTemplateEditorLabels.barcodeSymbology(context, value),
            ),
        ],
        onChanged: (values) {
          if (values.isNotEmpty) {
            onChanged(
              PrintBarcodeElement(
                fieldId: item.fieldId,
                symbology: values.first,
                showValue: item.showValue,
                heightMm: item.heightMm,
              ),
            );
          }
        },
      ),
    ],
  );
}
