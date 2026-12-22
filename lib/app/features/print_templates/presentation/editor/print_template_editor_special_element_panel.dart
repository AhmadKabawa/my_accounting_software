import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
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
  });

  final PrintTemplateElement element;
  final bool enabled;
  final Set<String> assetKeys;
  final TextEditingController heightController;
  final TextEditingController widthController;
  final ValueChanged<PrintTemplateElement> onChanged;

  @override
  Widget build(BuildContext context) => switch (element) {
    PrintBarcodeElement() => _barcode(context, element as PrintBarcodeElement),
    PrintImageElement() => _image(context, element as PrintImageElement),
    PrintTwoColumnRowElement() => PrintTemplateRowPanel(
      row: element as PrintTwoColumnRowElement,
      enabled: enabled,
      assetKeys: assetKeys,
      leftRatioController: heightController,
      rightRatioController: widthController,
      onChanged: onChanged,
    ),
    _ => AppText(PrintTemplateEditorKeys.selectElement),
  };

  Widget _barcode(BuildContext context, PrintBarcodeElement item) => Column(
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

  Widget _image(BuildContext context, PrintImageElement item) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText(PrintTemplateEditorPropertyKeys.assetKey),
      Directionality(
        textDirection: TextDirection.ltr,
        child: AppChipSelect<String>(
          multiple: false,
          searchable: true,
          selected: assetKeys.contains(item.assetPath)
              ? {item.assetPath}
              : <String>{},
          enabled: enabled && assetKeys.isNotEmpty,
          options: [
            for (final key in assetKeys) AppChipOption(value: key, label: key),
          ],
          onChanged: (values) {
            if (values.isNotEmpty) {
              onChanged(
                PrintImageElement(
                  assetPath: values.first,
                  widthMm: item.widthMm,
                  heightMm: item.heightMm,
                  fit: item.fit,
                ),
              );
            }
          },
        ),
      ),
      if (!assetKeys.contains(item.assetPath))
        AppText(PrintTemplateEditorKeys.assetKeyMissing),
      AppButton(
        PrintTemplateEditorPropertyKeys.uploadAsset,
        size: AppButtonSize.small,
        variant: AppButtonVariant.outlined,
        onPressed: null,
      ),
      AppText(PrintTemplateEditorKeys.uploadDisabled),
      AppTextField(
        controller: heightController,
        labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
        enabled: enabled,
        keyboardType: TextInputType.number,
        inputFormatters: [PrintTemplateInputFormatters.decimal],
        textDirection: TextDirection.ltr,
        onChanged: (value) => onChanged(
          PrintImageElement(
            assetPath: item.assetPath,
            widthMm: item.widthMm,
            heightMm: double.tryParse(value) ?? item.heightMm,
            fit: item.fit,
          ),
        ),
      ),
      AppTextField(
        controller: widthController,
        labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
        enabled: enabled,
        keyboardType: TextInputType.number,
        inputFormatters: [PrintTemplateInputFormatters.optionalDecimal],
        textDirection: TextDirection.ltr,
        onChanged: (value) => onChanged(
          PrintImageElement(
            assetPath: item.assetPath,
            widthMm: value.isEmpty ? null : double.tryParse(value),
            heightMm: item.heightMm,
            fit: item.fit,
          ),
        ),
      ),
      AppChipSelect<PrintImageFit>(
        multiple: false,
        selected: {item.fit},
        enabled: enabled,
        options: [
          for (final value in PrintImageFit.values)
            AppChipOption(
              value: value,
              label: PrintTemplateEditorLabels.imageFit(context, value),
            ),
        ],
        onChanged: (values) {
          if (values.isNotEmpty) {
            onChanged(
              PrintImageElement(
                assetPath: item.assetPath,
                widthMm: item.widthMm,
                heightMm: item.heightMm,
                fit: values.first,
              ),
            );
          }
        },
      ),
    ],
  );
}
