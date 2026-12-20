import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

import '../localization/print_template_editor_keys.dart';
import '../localization/print_template_editor_property_keys.dart';
import 'print_template_editor_field_catalog.dart';
import 'print_template_editor_labels.dart';
import 'print_template_editor_special_element_panel.dart';
import 'print_template_input_formatters.dart';
import 'print_text_field_element_extensions.dart';

class PrintTemplateEditorPanels extends StatefulWidget {
  const PrintTemplateEditorPanels({
    super.key,
    required this.element,
    required this.enabled,
    required this.assetKeys,
    required this.onChanged,
  });

  final PrintTemplateElement? element;
  final bool enabled;
  final Set<String> assetKeys;
  final ValueChanged<PrintTemplateElement> onChanged;

  @override
  State<PrintTemplateEditorPanels> createState() => _PrintTemplateEditorPanelsState();
}

class _PrintTemplateEditorPanelsState extends State<PrintTemplateEditorPanels> {
  late final TextEditingController _value;
  late final TextEditingController _caption;
  late final TextEditingController _fontSize;
  late final TextEditingController _height;
  late final TextEditingController _width;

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
  void didUpdateWidget(PrintTemplateEditorPanels oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.element != widget.element) _sync();
  }

  void _set(TextEditingController controller, String value) {
    if (controller.text != value) controller.text = value;
  }

  String _format(double value) =>
      value % 1 == 0 ? value.toInt().toString() : value.toString();

  void _sync() {
    switch (widget.element) {
      case PrintTextFieldElement(:final fieldId, :final caption, :final fontSizePt):
        _set(_value, fieldId);
        _set(_caption, caption ?? '');
        _set(_fontSize, '$fontSizePt');
        _set(_height, '');
        _set(_width, '');
        break;
      case PrintStaticTextElement(:final text, :final fontSizePt):
        _set(_value, text);
        _set(_caption, '');
        _set(_fontSize, '$fontSizePt');
        _set(_height, '');
        _set(_width, '');
        break;
      case PrintBarcodeElement(:final fieldId, :final heightMm):
        _set(_value, fieldId);
        _set(_caption, '');
        _set(_fontSize, '');
        _set(_height, _format(heightMm));
        _set(_width, '');
        break;
      case PrintImageElement(:final assetPath, :final heightMm, :final widthMm):
        _set(_value, assetPath);
        _set(_caption, '');
        _set(_fontSize, '');
        _set(_height, _format(heightMm));
        _set(_width, widthMm == null ? '' : _format(widthMm));
        break;
      case PrintTwoColumnRowElement(:final leftRatio, :final rightRatio):
        _set(_value, '');
        _set(_caption, '');
        _set(_fontSize, '');
        _set(_height, '$leftRatio');
        _set(_width, '$rightRatio');
        break;
      case null:
        _set(_value, '');
        _set(_caption, '');
        _set(_fontSize, '');
        _set(_height, '');
        _set(_width, '');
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
            _fieldPicker(element.fieldId,
              (id) => widget.onChanged(element.copyWithField(id))),
            AppTextField(
              controller: _caption,
              labelKey: PrintTemplateEditorPropertyKeys.caption,
              enabled: widget.enabled,
              onChanged: (value) => widget.onChanged(
                element.copyWith(caption: value, clearCaption: value.isEmpty)),
            ),
            AppTextField(
              controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              inputFormatters: [PrintTemplateInputFormatters.integer],
              textDirection: TextDirection.ltr,
              onChanged: (value) {
                final font = int.tryParse(value);
                if (font != null) {
                  widget.onChanged(element.copyWith(fontSizePt: font));
                }
              },
            ),
            AppSwitch(
              value: element.bold,
              labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(bold: value))
                  : null,
            ),
            AppSwitch(
              value: element.visible,
              labelKey: PrintTemplateEditorPropertyKeys.visible,
              onChanged: widget.enabled
                  ? (value) => widget.onChanged(element.copyWith(visible: value))
                  : null,
            ),
            _alignmentPicker(context, element.alignment,
              (value) => widget.onChanged(element.copyWith(alignment: value))),
          ] else if (element is PrintStaticTextElement) ...[
            AppTextField(
              controller: _value,
              labelKey: PrintTemplateEditorPropertyKeys.staticText,
              enabled: widget.enabled,
              maxLines: 3,
              onChanged: (value) => widget.onChanged(PrintStaticTextElement(
                value, fontSizePt: element.fontSizePt,
                bold: element.bold, alignment: element.alignment,
              )),
            ),
            AppTextField(
              controller: _fontSize,
              labelKey: PrintTemplateEditorPropertyKeys.fontSize,
              enabled: widget.enabled,
              keyboardType: TextInputType.number,
              inputFormatters: [PrintTemplateInputFormatters.integer],
              textDirection: TextDirection.ltr,
              onChanged: (value) {
                final font = int.tryParse(value);
                if (font != null) {
                  widget.onChanged(PrintStaticTextElement(
                    element.text, fontSizePt: font,
                    bold: element.bold, alignment: element.alignment,
                  ));
                }
              },
            ),
            AppSwitch(
              value: element.bold,
              labelKey: PrintTemplateEditorPropertyKeys.bold,
              onChanged: widget.enabled ? (value) => widget.onChanged(
                PrintStaticTextElement(element.text,
                  fontSizePt: element.fontSizePt, bold: value,
                  alignment: element.alignment,
                )) : null,
            ),
            _alignmentPicker(context, element.alignment, (value) =>
              widget.onChanged(PrintStaticTextElement(element.text,
                fontSizePt: element.fontSizePt, bold: element.bold,
                alignment: value,
              ))),
          ] else
            PrintTemplateEditorSpecialElementPanel(
              element: element,
              enabled: widget.enabled,
              assetKeys: widget.assetKeys,
              heightController: _height,
              widthController: _width,
              onChanged: widget.onChanged,
            ),
        ],
      ),
    );
  }

  Widget _fieldPicker(String selected, ValueChanged<String> onChanged) =>
      Directionality(
        textDirection: TextDirection.ltr,
        child: AppChipSelect<String>(
          multiple: false,
          searchable: true,
          selected: {selected},
          enabled: widget.enabled,
          options: [
            for (final id in PrintTemplateEditorFieldCatalog.ids)
              AppChipOption(value: id, label: id),
          ],
          onChanged: (values) {
            if (values.isNotEmpty) { onChanged(values.first); }
          },
        ),
      );

  Widget _alignmentPicker(BuildContext context, PrintTextAlignment selected,
      ValueChanged<PrintTextAlignment> onChanged) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: widget.enabled,
    options: [
      AppChipOption(value: PrintTextAlignment.start,
        label: PrintTemplateEditorLabels.alignment(context, PrintTextAlignment.start)),
      AppChipOption(value: PrintTextAlignment.center,
        label: PrintTemplateEditorLabels.alignment(context, PrintTextAlignment.center)),
      AppChipOption(value: PrintTextAlignment.end,
        label: PrintTemplateEditorLabels.alignment(context, PrintTextAlignment.end)),
    ],
    onChanged: (values) {
      if (values.isNotEmpty) { onChanged(values.first); }
    },
  );
}
