import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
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
      return AppCard(child: AppText(PrintTemplateKeys.selectElement));
    }
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(PrintTemplateKeys.properties, type: AppTextType.titleMedium),
          context.ui.spacing.gap(AppSpacing.sm),
          if (element is PrintTextFieldElement) ...[
            _fieldPicker(context, element.fieldId,
              (id) => widget.onChanged(element.copyWithField(id))),
            AppTextField(controller: _caption,
              labelKey: PrintTemplateKeys.caption,
              enabled: widget.enabled,
              onChanged: (value) => widget.onChanged(
                element.copyWith(caption: value.isEmpty ? null : value))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateTextFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null),
            AppSwitch(value: element.visible, labelKey: PrintTemplateKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null),
            _alignmentPicker(element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(controller: _value,
              labelKey: PrintTemplateKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(
                PrintStaticTextElement(value, fontSizePt: element.fontSizePt,
                  bold: element.bold, alignment: element.alignment))),
            AppTextField(controller: _fontSize,
              labelKey: PrintTemplateKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              onChanged: (value) => _updateStaticFont(element, value)),
            AppSwitch(value: element.bold, labelKey: PrintTemplateKeys.bold,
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
            AppTextField(controller: _height, labelKey: PrintTemplateKeys.height,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintBarcodeElement(
                fieldId: element.fieldId, symbology: element.symbology,
                showValue: element.showValue, heightMm: double.tryParse(value) ?? element.heightMm))),
            AppSwitch(value: element.showValue, labelKey: PrintTemplateKeys.showValue,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: element.symbology,
                  showValue: value, heightMm: element.heightMm)) : null),
            AppChipSelect<BarcodeSymbology>(
              multiple: false,
              selected: {element.symbology},
              enabled: widget.enabled,
              options: [for (final value in BarcodeSymbology.values)
                AppChipOption(value: value, label: _barcodeLabel(context, value))],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppText(PrintTemplateKeys.assetKey),
            AppChipSelect<String>(
              multiple: false,
              selected: {element.assetPath},
              enabled: widget.enabled && widget.assetKeys.contains(element.assetPath),
              options: [for (final key in widget.assetKeys)
                AppChipOption(value: key, label: key)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: values.first, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: element.fit)); },
            ),
            if (!widget.assetKeys.contains(element.assetPath))
              AppText(PrintTemplateKeys.assetKeyMissing),
            AppButton(PrintTemplateKeys.uploadDisabled,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: null),
            AppTextField(controller: _height, labelKey: PrintTemplateKeys.imageHeight,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: element.widthMm,
                heightMm: double.tryParse(value) ?? element.heightMm, fit: element.fit))),
            AppTextField(controller: _width, labelKey: PrintTemplateKeys.imageWidth,
              enabled: widget.enabled, keyboardType: TextInputType.number,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: element.assetPath, widthMm: double.tryParse(value),
                heightMm: element.heightMm, fit: element.fit))),
            AppChipSelect<PrintImageFit>(
              multiple: false, selected: {element.fit}, enabled: widget.enabled,
              options: [for (final value in PrintImageFit.values)
                AppChipOption(value: value, label: switch (value) {
                  PrintImageFit.contain => PrintTemplateKeys.contain.tr(context: context),
                  PrintImageFit.cover => PrintTemplateKeys.cover.tr(context: context),
                  PrintImageFit.fill => PrintTemplateKeys.fill.tr(context: context),
                })],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else if (element is PrintTwoColumnRowElement) ...[
            AppText(PrintTemplateKeys.left),
            if (element.left is PrintTextFieldElement)
              _fieldPicker(context, (element.left as PrintTextFieldElement).fieldId,
                (id) => widget.onChanged(PrintTwoColumnRowElement(
                  left: (element.left as PrintTextFieldElement).copyWithField(id),
                  right: element.right,
                  leftRatio: element.leftRatio,
                  rightRatio: element.rightRatio,
                ))),
            AppText(PrintTemplateKeys.right),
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
                labelKey: PrintTemplateKeys.leftRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: ratio, rightRatio: element.rightRatio));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateKeys.rightRatio,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                onChanged: (value) {
                  final ratio = int.tryParse(value);
                  if (ratio != null && ratio > 0) widget.onChanged(
                    PrintTwoColumnRowElement(left: element.left, right: element.right,
                      leftRatio: element.leftRatio, rightRatio: ratio));
                })),
            ]),
          ] else
            AppText(PrintTemplateKeys.selectElement),
        ],
      ),
    );
  }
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
      AppChipOption(value: PrintTextAlignment.start, label: PrintTemplateKeys.start.tr()),
      AppChipOption(value: PrintTextAlignment.center, label: PrintTemplateKeys.center.tr()),
      AppChipOption(value: PrintTextAlignment.end, label: PrintTemplateKeys.end.tr()),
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