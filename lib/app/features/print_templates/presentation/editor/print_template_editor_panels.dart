import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../localization/print_template_editor_property_keys.dart';

import '../localization/print_template_editor_keys.dart';

import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'print_template_editor_field_catalog.dart';
import 'print_text_field_element_extensions.dart';
import 'print_template_editor_labels.dart';
class PrintTemplateElementPropertiesPanel extends StatefulWidget {
  const PrintTemplateElementPropertiesPanel({
    super.key,
    required this.element,
    required this.selectedIndex,
    required this.onChanged,
    required this.enabled,
    required this.assetKeys,
  });
  final PrintTemplateElement? element;
  final int? selectedIndex;
  final ValueChanged<PrintTemplateElement> onChanged;
  final bool enabled;
  final List<String> assetKeys;
  @override
  State<PrintTemplateElementPropertiesPanel> createState() =>
      _PrintTemplateElementPropertiesPanelState();
}
class _PrintTemplateElementPropertiesPanelState
    extends State<PrintTemplateElementPropertiesPanel> {
  late final TextEditingController _value;
  late final TextEditingController _caption;
  late final TextEditingController _fontSize;
  late final TextEditingController _height;
  late final TextEditingController _width;
  static const _fieldIds = PrintTemplateEditorFieldCatalog.ids;
  @override
  void initState() {
    super.initState();
    _value = TextEditingController();
    _caption = TextEditingController();
    _fontSize = TextEditingController();
    _height = TextEditingController();
    _width = TextEditingController();
    _sync();
  }
  @override
  void didUpdateWidget(PrintTemplateElementPropertiesPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex ||
        oldWidget.element != widget.element) {
      _sync();
    }
  }
  void _set(TextEditingController controller, String value) {
    if (controller.text != value) controller.text = value;
  }
  void _sync() {
    final element = widget.element;
    switch (element) {
      case PrintTextFieldElement(:final fieldId, :final fontSizePt, :final caption):
        _set(_value, fieldId);
        _set(_caption, caption ?? '');
        _set(_fontSize, '$fontSizePt');
        break;
      case PrintStaticTextElement(:final text, :final fontSizePt):
        _set(_value, text);
        _set(_fontSize, '$fontSizePt');
        break;
      case PrintBarcodeElement(:final fieldId, :final heightMm):
        _set(_value, fieldId);
        _set(_height, '$heightMm');
        break;
      case PrintImageElement(:final assetPath, :final heightMm, :final widthMm):
        _set(_value, assetPath);
        _set(_height, '$heightMm');
        _set(_width, widthMm?.toString() ?? '');
        break;
      case PrintTwoColumnRowElement(:final leftRatio, :final rightRatio):
        _set(_value, '');
        _set(_width, '$leftRatio');
        _set(_height, '$rightRatio');
        break;
      case null:
        _set(_value, '');
        break;
    }
  }
  @override
  void dispose() {
    _value.dispose();
    _caption.dispose();
    _fontSize.dispose();
    _height.dispose();
    _width.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final element = widget.element;
    if (element == null) {
      return AppCard(child: AppText(PrintTemplateEditorKeys.selectElement));
    }
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(PrintTemplateEditorKeys.properties, type: AppTextType.titleMedium),
          context.ui.spacing.gap(AppSpacing.sm),
          if (element is PrintTextFieldElement) ...[
            _fieldPicker(context, element.fieldId,
              (id) => widget.onChanged(element.copyWithField(id))),
            AppTextField(controller: _caption,
              labelKey: PrintTemplateEditorPropertyKeys.caption,
              enabled: widget.enabled,
              onChanged: (value) => widget.onChanged(
                element.copyWith(caption: value.isEmpty ? null : value))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+(?:\.\d*)?(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+(?:\.\d*)?
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^$|^\d+(?:\.\d*)?
                assetPath: element.assetPath, widthMm: value.isEmpty ? null : double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}))],
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                  bold: value, alignment: element.alignment)) : null),
            _alignmentPicker(element.alignment, (value) => widget.onChanged(
              PrintStaticTextElement(element.text, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: value))),
          ] else if (element is PrintBarcodeElement) ...[
            _fieldPicker(context, element.fieldId, (id) =>
              widget.onChanged(PrintBarcodeElement(fieldId: id,
                symbology: element.symbology, showValue: element.showValue,
                heightMm: element.heightMm)), allowedIds: const ['barcode']),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateEditorPropertyKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.barcodeSymbology(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              searchable: true,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            AppButton(PrintTemplateEditorKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateEditorPropertyKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateEditorPropertyKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: PrintTemplateEditorLabels.imageFit(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateEditorPropertyKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateEditorPropertyKeys.right),
            if (element.right is PrintTextFieldElement)
              _fieldPicker(context, (element.right as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: element.left,
                  right: (element.right as PrintTextFieldElement).copyWithField(id),
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            Row(children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateEditorKeys.selectElement),
        ],
      ),
    );
  }
  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged, {List<String>? allowedIds}) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in allowedIds ?? _fieldIds) AppChipOption(value: id, label: id)],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  Widget _alignmentPicker(PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateEditorPropertyKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateEditorPropertyKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateEditorPropertyKeys.end.tr()),
    ],
    onChanged: (values) { if (values.isNotEmpty) onChanged(values.first); },
  );
  void _updateTextFont(PrintTextFieldElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(element.copyWith(fontSizePt: font));
  }
  void _updateStaticFont(PrintStaticTextElement element, String value) {
    final font = int.tryParse(value);
    if (font == null) return;
    widget.onChanged(PrintStaticTextElement(element.text, fontSizePt: font,
      bold: element.bold, alignment: element.alignment));
  }
}