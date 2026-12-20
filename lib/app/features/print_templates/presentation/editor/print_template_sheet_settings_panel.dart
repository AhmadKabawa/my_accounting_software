import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

import '../localization/print_template_editor_property_keys.dart';
import 'print_template_input_formatters.dart';

class PrintTemplateSheetSettingsPanel extends StatefulWidget {
  const PrintTemplateSheetSettingsPanel({
    super.key,
    required this.template,
    required this.enabled,
    required this.onChanged,
  });

  final PrintTemplate template;
  final bool enabled;
  final ValueChanged<PrintTemplate> onChanged;

  @override
  State<PrintTemplateSheetSettingsPanel> createState() =>
      _PrintTemplateSheetSettingsPanelState();
}

class _PrintTemplateSheetSettingsPanelState
    extends State<PrintTemplateSheetSettingsPanel> {
  late final TextEditingController _columns;
  late final TextEditingController _rows;
  late final TextEditingController _cellWidth;
  late final TextEditingController _cellHeight;
  late final TextEditingController _gapX;
  late final TextEditingController _gapY;

  @override
  void initState() {
    super.initState();
    _columns = TextEditingController();
    _rows = TextEditingController();
    _cellWidth = TextEditingController();
    _cellHeight = TextEditingController();
    _gapX = TextEditingController();
    _gapY = TextEditingController();
    _sync();
  }

  @override
  void didUpdateWidget(PrintTemplateSheetSettingsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.template != widget.template) {
      _sync();
    }
  }

  void _set(TextEditingController controller, String value) {
    if (controller.text != value) {
      controller.text = value;
    }
  }

  String _format(double value) =>
      value % 1 == 0 ? value.toInt().toString() : value.toString();

  void _sync() {
    final sheet = widget.template.sheet;
    _set(_columns, '${sheet?.columns ?? 3}');
    _set(_rows, '${sheet?.rows ?? 8}');
    _set(_cellWidth, _format(sheet?.cellWidthMm ?? 70));
    _set(_cellHeight, _format(sheet?.cellHeightMm ?? 37));
    _set(_gapX, _format(sheet?.gapXMm ?? 0));
    _set(_gapY, _format(sheet?.gapYMm ?? 0));
  }

  void _update({
    int? columns,
    int? rows,
    double? cellWidthMm,
    double? cellHeightMm,
    double? gapXMm,
    double? gapYMm,
  }) {
    final old = widget.template.sheet ??
        const PrintSheetLayout(
          columns: 3,
          rows: 8,
          cellWidthMm: 70,
          cellHeightMm: 37,
        );
    widget.onChanged(widget.template.copyWith(
      sheet: PrintSheetLayout(
        columns: columns ?? old.columns,
        rows: rows ?? old.rows,
        cellWidthMm: cellWidthMm ?? old.cellWidthMm,
        cellHeightMm: cellHeightMm ?? old.cellHeightMm,
        gapXMm: gapXMm ?? old.gapXMm,
        gapYMm: gapYMm ?? old.gapYMm,
        paddingMm: old.paddingMm,
      ),
    ));
  }

  @override
  void dispose() {
    for (final controller in [
      _columns,
      _rows,
      _cellWidth,
      _cellHeight,
      _gapX,
      _gapY,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText(
        PrintTemplateEditorPropertyKeys.sheetLayout,
        type: AppTextType.titleSmall,
      ),
      Row(
        children: [
          Expanded(
            child: _integerField(
              _columns,
              PrintTemplateEditorPropertyKeys.columns,
              (value) => _update(columns: value),
            ),
          ),
          context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
          Expanded(
            child: _integerField(
              _rows,
              PrintTemplateEditorPropertyKeys.rows,
              (value) => _update(rows: value),
            ),
          ),
        ],
      ),
      Row(
        children: [
          Expanded(
            child: _numberField(
              _cellWidth,
              PrintTemplateEditorPropertyKeys.cellWidth,
              (value) => _update(cellWidthMm: value),
            ),
          ),
          context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
          Expanded(
            child: _numberField(
              _cellHeight,
              PrintTemplateEditorPropertyKeys.cellHeight,
              (value) => _update(cellHeightMm: value),
            ),
          ),
        ],
      ),
      Row(
        children: [
          Expanded(
            child: _numberField(
              _gapX,
              PrintTemplateEditorPropertyKeys.gapX,
              (value) => _update(gapXMm: value),
            ),
          ),
          context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
          Expanded(
            child: _numberField(
              _gapY,
              PrintTemplateEditorPropertyKeys.gapY,
              (value) => _update(gapYMm: value),
            ),
          ),
        ],
      ),
    ],
  );

  Widget _integerField(
    TextEditingController controller,
    AppKey label,
    ValueChanged<int> change,
  ) => AppTextField(
    controller: controller,
    labelKey: label,
    enabled: widget.enabled,
    keyboardType: TextInputType.number,
    inputFormatters: [PrintTemplateInputFormatters.integer],
    textDirection: TextDirection.ltr,
    onChanged: (value) {
      final number = int.tryParse(value);
      if (number != null) {
        change(number);
      }
    },
  );

  Widget _numberField(
    TextEditingController controller,
    AppKey label,
    ValueChanged<double> change,
  ) => AppTextField(
    controller: controller,
    labelKey: label,
    enabled: widget.enabled,
    keyboardType: TextInputType.number,
    inputFormatters: [PrintTemplateInputFormatters.decimal],
    textDirection: TextDirection.ltr,
    onChanged: (value) {
      final number = double.tryParse(value);
      if (number != null) {
        change(number);
      }
    },
  );
}
