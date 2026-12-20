import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

import '../localization/print_template_editor_keys.dart';
import '../localization/print_template_editor_property_keys.dart';
import 'print_template_editor_field_catalog.dart';
import 'print_template_editor_labels.dart';
import 'print_text_field_element_extensions.dart';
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
    PrintTwoColumnRowElement() => _row(context, element as PrintTwoColumnRowElement),
    _ => AppText(PrintTemplateEditorKeys.selectElement),
  };

  Widget _barcode(BuildContext context, PrintBarcodeElement item) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _fieldPicker(context, item.fieldId, (id) => onChanged(PrintBarcodeElement(
        fieldId: id, symbology: item.symbology, showValue: item.showValue,
        heightMm: item.heightMm,
      )), allowedIds: const ['barcode']),
      AppTextField(
        controller: heightController,
        labelKey: PrintTemplateEditorPropertyKeys.height,
        enabled: enabled,
        keyboardType: TextInputType.number,
        inputFormatters: [PrintTemplateInputFormatters.decimal],
      textDirection: TextDirection.ltr,
        onChanged: (value) => onChanged(PrintBarcodeElement(
          fieldId: item.fieldId,
          symbology: item.symbology,
          showValue: item.showValue,
          heightMm: double.tryParse(value) ?? item.heightMm,
        )),
      ),
      AppSwitch(
        value: item.showValue,
        labelKey: PrintTemplateEditorPropertyKeys.showValue,
        onChanged: enabled ? (value) => onChanged(PrintBarcodeElement(
          fieldId: item.fieldId, symbology: item.symbology,
          showValue: value, heightMm: item.heightMm,
        )) : null,
      ),
      AppChipSelect<BarcodeSymbology>(
        multiple: false,
        selected: {item.symbology},
        enabled: enabled,
        options: [for (final value in BarcodeSymbology.values)
          AppChipOption(value: value,
            label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
        onChanged: (values) {
          if (values.isNotEmpty) {
            onChanged(PrintBarcodeElement(
              fieldId: item.fieldId, symbology: values.first,
              showValue: item.showValue, heightMm: item.heightMm,
            ));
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
        enabled: enabled && assetKeys.contains(item.assetPath),
        options: [for (final key in assetKeys) AppChipOption(value: key, label: key)],
          onChanged: (values) {
            if (values.isNotEmpty) {
              onChanged(PrintImageElement(
              assetPath: values.first, widthMm: item.widthMm,
                heightMm: item.heightMm, fit: item.fit,
              ));
            }
          },
        ),
      ),
      if (!assetKeys.contains(item.assetPath))
        AppText(PrintTemplateEditorKeys.assetKeyMissing),
      AppButton(PrintTemplateEditorPropertyKeys.uploadAsset,
        size: AppButtonSize.small, variant: AppButtonVariant.outlined,
        onPressed: null),
      AppText(PrintTemplateEditorKeys.uploadDisabled),
      AppTextField(
        controller: heightController,
        labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
        enabled: enabled,
        keyboardType: TextInputType.number,
        inputFormatters: [PrintTemplateInputFormatters.decimal],
          textDirection: TextDirection.ltr,
        onChanged: (value) => onChanged(PrintImageElement(
          assetPath: item.assetPath, widthMm: item.widthMm,
          heightMm: double.tryParse(value) ?? item.heightMm, fit: item.fit,
        )),
      ),
      AppTextField(
        controller: widthController,
        labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
        enabled: enabled,
        keyboardType: TextInputType.number,
        inputFormatters: [PrintTemplateInputFormatters.optionalDecimal],
      textDirection: TextDirection.ltr,
        onChanged: (value) => onChanged(PrintImageElement(
          assetPath: item.assetPath,
          widthMm: value.isEmpty ? null : double.tryParse(value),
          heightMm: item.heightMm, fit: item.fit,
        )),
      ),
      AppChipSelect<PrintImageFit>(
        multiple: false,
        selected: {item.fit},
        enabled: enabled,
        options: [for (final value in PrintImageFit.values)
          AppChipOption(value: value,
            label: PrintTemplateEditorLabels.imageFit(context, value))],
        onChanged: (values) {
          if (values.isNotEmpty) {
            onChanged(PrintImageElement(
              assetPath: item.assetPath, widthMm: item.widthMm,
              heightMm: item.heightMm, fit: values.first,
            ));
          }
        },
      ),
    ],
  );

  Widget _row(BuildContext context, PrintTwoColumnRowElement item) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText(PrintTemplateEditorPropertyKeys.left),
      if (item.left is PrintTextFieldElement)
        _fieldPicker(
          context,
          (item.left as PrintTextFieldElement).fieldId,
          (id) => onChanged(PrintTwoColumnRowElement(
            left: (item.left as PrintTextFieldElement).copyWithField(id),
            right: item.right,
            leftRatio: item.leftRatio,
            rightRatio: item.rightRatio,
          )),
        )
      else ...[
        AppText.raw(PrintTemplateEditorLabels.element(context, item.left)),
        AppText(PrintTemplateEditorKeys.nestedElementNotEditable),
      ],
      AppText(PrintTemplateEditorPropertyKeys.right),
      if (item.right is PrintTextFieldElement)
        _fieldPicker(
          context,
          (item.right as PrintTextFieldElement).fieldId,
          (id) => onChanged(PrintTwoColumnRowElement(
            left: item.left,
            right: (item.right as PrintTextFieldElement).copyWithField(id),
            leftRatio: item.leftRatio,
            rightRatio: item.rightRatio,
          )),
        )
      else ...[
        AppText.raw(PrintTemplateEditorLabels.element(context, item.right)),
        AppText(PrintTemplateEditorKeys.nestedElementNotEditable),
      ],
      Row(children: [
        Expanded(child: _ratioField(heightController,
          PrintTemplateEditorPropertyKeys.leftRatio,
          (value) => onChanged(PrintTwoColumnRowElement(
            left: item.left, right: item.right,
            leftRatio: value, rightRatio: item.rightRatio,
          )))),
        context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
        Expanded(child: _ratioField(widthController,
          PrintTemplateEditorPropertyKeys.rightRatio,
          (value) => onChanged(PrintTwoColumnRowElement(
            left: item.left, right: item.right,
            leftRatio: item.leftRatio, rightRatio: value,
          )))),
      ]),
    ],
  );

  Widget _ratioField(TextEditingController controller, AppKey label,
      ValueChanged<int> onValue) => AppTextField(
    controller: controller,
    labelKey: label,
    enabled: enabled,
    keyboardType: TextInputType.number,
    inputFormatters: [PrintTemplateInputFormatters.integer],
    textDirection: TextDirection.ltr,
    onChanged: (value) {
      final ratio = int.tryParse(value);
      if (ratio != null) { onValue(ratio); }
    },
  );

  Widget _fieldPicker(
    BuildContext context,
    String selected,
    ValueChanged<String> onValue, {
    List<String>? allowedIds,
  }) => Directionality(
    textDirection: TextDirection.ltr,
    child: AppChipSelect<String>(
      multiple: false,
      searchable: true,
      selected: {selected},
      enabled: enabled,
      options: [
        for (final id in allowedIds ?? PrintTemplateEditorFieldCatalog.ids)
          AppChipOption(value: id, label: id),
      ],
      onChanged: (values) {
        if (values.isNotEmpty) { onValue(values.first); }
      },
    ),
  );

}
