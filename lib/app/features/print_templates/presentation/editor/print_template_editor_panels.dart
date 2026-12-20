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

class PrintTemplateElementPropertiesPanel extends StatefulWidget {
  const PrintTemplateElementPropertiesPanel({
    super.key,
    required this.element,
    required this.selectedIndex,
    required this.onChanged,
    required this.enabled,
  });

  final PrintTemplateElement? element;
  final int? selectedIndex;
  final ValueChanged<PrintTemplateElement> onChanged;
  final bool enabled;

  @override
  State<PrintTemplateElementPropertiesPanel> createState() =>
      _PrintTemplateElementPropertiesPanelState();
}

class _PrintTemplateElementPropertiesPanelState
    extends State<PrintTemplateElementPropertiesPanel> {
  late final TextEditingController _value;
  late final TextEditingController _fontSize;
  late final TextEditingController _height;
  late final TextEditingController _width;

  static const _fieldIds = [
    'productName', 'sku', 'brand', 'modelCode', 'size', 'color',
    'barcode', 'price', 'description', 'origin', 'materials', 'fabrics',
    'care', 'priceAll', 'colorParts',
  ];

  @override
  void initState() {
    super.initState();
    _value = TextEditingController();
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

  void _sync() {
    final element = widget.element;
    switch (element) {
      case PrintTextFieldElement(:final fieldId, :final fontSizePt):
        _value.text = fieldId;
        _fontSize.text = '$fontSizePt';
      case PrintStaticTextElement(:final text, :final fontSizePt):
        _value.text = text;
        _fontSize.text = '$fontSizePt';
      case PrintBarcodeElement(:final fieldId, :final heightMm):
        _value.text = fieldId;
        _height.text = '$heightMm';
      case PrintImageElement(:final assetPath, :final heightMm, :final widthMm):
        _value.text = assetPath;
        _height.text = '$heightMm';
        _width.text = widthMm?.toString() ?? '';
      case PrintTwoColumnRowElement():
        _value.text = '';
      case null:
        _value.text = '';
    }
  }

  @override
  void dispose() {
    _value.dispose();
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
                heightMm: element.heightMm))),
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
                AppChipOption(value: value, label: value.name)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintBarcodeElement(fieldId: element.fieldId, symbology: values.first,
                  showValue: element.showValue, heightMm: element.heightMm)); },
            ),
          ] else if (element is PrintImageElement) ...[
            AppTextField(controller: _value, labelKey: PrintTemplateKeys.assetKey,
              enabled: widget.enabled,
              textDirection: TextDirection.ltr,
              onChanged: (value) => widget.onChanged(PrintImageElement(
                assetPath: value, widthMm: element.widthMm,
                heightMm: element.heightMm, fit: element.fit))),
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
                AppChipOption(value: value, label: value.name)],
              onChanged: (values) { if (values.isNotEmpty) widget.onChanged(
                PrintImageElement(assetPath: element.assetPath, widthMm: element.widthMm,
                  heightMm: element.heightMm, fit: values.first)); },
            ),
          ] else
            AppText(PrintTemplateKeys.selectElement),
        ],
      ),
    );
  }

  Widget _fieldPicker(BuildContext context, String selected,
      ValueChanged<String> onChanged) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: widget.enabled,
    options: [for (final id in _fieldIds) AppChipOption(value: id, label: id)],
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

extension on PrintTextFieldElement {
  PrintTextFieldElement copyWith({
    String? fieldId,
    String? caption,
    int? fontSizePt,
    bool? bold,
    PrintTextAlignment? alignment,
    int? priority,
    bool? visible,
  }) => PrintTextFieldElement(
    fieldId: fieldId ?? this.fieldId,
    caption: caption ?? this.caption,
    fontSizePt: fontSizePt ?? this.fontSizePt,
    bold: bold ?? this.bold,
    alignment: alignment ?? this.alignment,
    priority: priority ?? this.priority,
    visible: visible ?? this.visible,
  );

  PrintTextFieldElement copyWithField(String value) => copyWith(fieldId: value);
}
