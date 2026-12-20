import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import '../localization/print_template_editor_property_keys.dart';

import '../localization/print_template_editor_keys.dart';

import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'print_template_editor_labels.dart';
class PrintTemplateSettingsPanel extends StatefulWidget {
  const PrintTemplateSettingsPanel({
    super.key,
    required this.template,
    required this.onChanged,
    required this.enabled,
    required this.assetKeys,
  });
  final PrintTemplate template;
  final ValueChanged<PrintTemplate> onChanged;
  final bool enabled;
  final List<String> assetKeys;
  @override
  State<PrintTemplateSettingsPanel> createState() =>
      _PrintTemplateSettingsPanelState();
}
class _PrintTemplateSettingsPanelState extends State<PrintTemplateSettingsPanel> {
  late final TextEditingController _name;
  late final TextEditingController _width;
  late final TextEditingController _height;
  late final TextEditingController _top;
  late final TextEditingController _right;
  late final TextEditingController _bottom;
  late final TextEditingController _left;
  late final TextEditingController _columns;
  late final TextEditingController _rows;
  late final TextEditingController _cellWidth;
  late final TextEditingController _cellHeight;
  late final TextEditingController _gapX;
  late final TextEditingController _gapY;
  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _width = TextEditingController();
    _height = TextEditingController();
    _top = TextEditingController();
    _right = TextEditingController();
    _bottom = TextEditingController();
    _left = TextEditingController();
    _columns = TextEditingController();
    _rows = TextEditingController();
    _cellWidth = TextEditingController();
    _cellHeight = TextEditingController();
    _gapX = TextEditingController();
    _gapY = TextEditingController();
    _sync();
  }
  @override
  void didUpdateWidget(PrintTemplateSettingsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.template != widget.template) _sync();
  }
  void _set(TextEditingController controller, String value) {
    if (controller.text != value) controller.text = value;
  }
  void _sync() {
    final t = widget.template;
    _set(_name, t.name);
    _set(_width, _format(t.widthMm));
    _set(_height, t.heightMm == null ? '' : _format(t.heightMm!));
    _set(_top, _format(t.margins.topMm));
    _set(_right, _format(t.margins.rightMm));
    _set(_bottom, _format(t.margins.bottomMm));
    _set(_left, _format(t.margins.leftMm));
    final sheet = t.sheet;
    _set(_columns, '${sheet?.columns ?? 3}');
    _set(_rows, '${sheet?.rows ?? 8}');
    _set(_cellWidth, _format(sheet?.cellWidthMm ?? 70));
    _set(_cellHeight, _format(sheet?.cellHeightMm ?? 37));
    _set(_gapX, _format(sheet?.gapXMm ?? 0));
    _set(_gapY, _format(sheet?.gapYMm ?? 0));
  }
  String _format(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();
  @override
  void dispose() {
    for (final controller in [
      _name, _width, _height, _top, _right, _bottom, _left,
      _columns, _rows, _cellWidth, _cellHeight, _gapX, _gapY
    ]) {
      controller.dispose();
    }
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final t = widget.template;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(PrintTemplateEditorKeys.templateSettings,
            type: AppTextType.titleMedium),
          context.ui.spacing.gap(AppSpacing.sm),
          AppTextField(
            controller: _name,
            labelKey: PrintTemplateKeys.templateName,
            enabled: widget.enabled,
            inputFormatters: [LengthLimitingTextInputFormatter(100)],
            onChanged: (value) => widget.onChanged(t.copyWith(name: value)),
          ),
          AppText(PrintTemplateKeys.kind),
          AppChipSelect<PrintTemplateKind>(
            multiple: false,
            selected: {t.kind},
            enabled: widget.enabled,
            options: [
              AppChipOption(value: PrintTemplateKind.label,
                label: PrintTemplateKeys.label.tr(context: context)),
              AppChipOption(value: PrintTemplateKind.priceTag,
                label: PrintTemplateKeys.priceTag.tr(context: context)),
              AppChipOption(value: PrintTemplateKind.sheet,
                label: PrintTemplateKeys.sheet.tr(context: context)),
            ],
            onChanged: (values) {
              if (values.isEmpty || values.first == t.kind) return;
              final kind = values.first;
              if (kind == PrintTemplateKind.sheet) {
                widget.onChanged(t.copyWith(
                  kind: kind, printerRole: PrinterRole.document,
                  widthMm: 210, heightMm: 297,
                  sheet: const PrintSheetLayout(
                    columns: 3, rows: 8, cellWidthMm: 70, cellHeightMm: 37,
                  ),
                ));
              } else {
                widget.onChanged(t.copyWith(
                  kind: kind,
                  printerRole: PrinterRole.label,
                  clearSheet: true,
                  widthMm: kind == PrintTemplateKind.priceTag ? 70 : 50,
                  heightMm: kind == PrintTemplateKind.priceTag ? 50 : 30,
                ));
              }
            },
          ),
          AppText(PrintTemplateKeys.printer),
          AppChipSelect<PrinterRole>(
            multiple: false,
            selected: {t.printerRole},
            enabled: widget.enabled,
            options: [
              for (final role in PrinterRole.values)
                AppChipOption(value: role, label: switch (role) {
                  PrinterRole.label => PrintTemplateKeys.label.tr(context: context),
                  PrinterRole.receipt => PrintTemplateKeys.receipt.tr(context: context),
                  PrinterRole.document => PrintTemplateKeys.document.tr(context: context),
                }),
            ],
            onChanged: (values) {
              if (values.isNotEmpty) widget.onChanged(
                t.copyWith(printerRole: values.first));
            },
          ),
          Row(
            children: [
              Expanded(child: AppTextField(controller: _width,
                labelKey: PrintTemplateEditorPropertyKeys.width,
                enabled: widget.enabled, keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+(?:\.\d*)?
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(widthMm: number));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.height,
                enabled: widget.enabled && t.kind != PrintTemplateKind.sheet,
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(heightMm: number));
                })),
            ],
          ),
          AppText(PrintTemplateEditorKeys.backgroundAsset),
          AppChipSelect<String>(
            multiple: false,
            searchable: true,
            selected: t.backgroundAssetPath == null
                ? <String>{}
                : {t.backgroundAssetPath!},
            enabled: widget.enabled && widget.assetKeys.isNotEmpty,
            options: [for (final key in widget.assetKeys)
              AppChipOption(value: key, label: key)],
            onChanged: (values) => widget.onChanged(values.isEmpty
                ? t.copyWith(clearBackgroundAsset: true)
                : t.copyWith(backgroundAssetPath: values.first)),
          ),
          if (widget.assetKeys.isEmpty) AppText(PrintTemplateEditorKeys.noExistingAssets),
          AppButton(PrintTemplateEditorKeys.clearBackground,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: widget.enabled && t.backgroundAssetPath != null
                ? () => widget.onChanged(t.copyWith(clearBackgroundAsset: true))
                : null),
          AppButton(PrintTemplateEditorKeys.uploadDisabled,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: null),
          AppText(PrintTemplateEditorPropertyKeys.margins),
          Row(children: [
            Expanded(child: _marginField(_top, PrintTemplateEditorPropertyKeys.top, t, (v) =>
              PrintMargins(topMm: v, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_right, PrintTemplateEditorPropertyKeys.right, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: v,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
          ]),
          Row(children: [
            Expanded(child: _marginField(_bottom, PrintTemplateEditorPropertyKeys.bottom, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: v, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_left, PrintTemplateEditorPropertyKeys.left, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: v))),
          ]),
          if (t.kind == PrintTemplateKind.sheet) ...[
            AppText(PrintTemplateKeys.sheet),
            Row(children: [
              Expanded(child: _integerField(_columns, PrintTemplateEditorPropertyKeys.columns,
                (v) => _sheet(t, columns: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _integerField(_rows, PrintTemplateEditorPropertyKeys.rows,
                (v) => _sheet(t, rows: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_cellWidth, PrintTemplateEditorPropertyKeys.cellWidth,
                (v) => _sheet(t, cellWidthMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_cellHeight, PrintTemplateEditorPropertyKeys.cellHeight,
                (v) => _sheet(t, cellHeightMm: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_gapX, PrintTemplateEditorPropertyKeys.gapX,
                (v) => _sheet(t, gapXMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_gapY, PrintTemplateEditorPropertyKeys.gapY,
                (v) => _sheet(t, gapYMm: v))),
            ]),
          ],
        ],
      ),
    );
  }
  Widget _marginField(TextEditingController controller, AppKey label,
      PrintTemplate t, PrintMargins Function(double) build) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+(?:\.\d*)?
      final number = double.tryParse(value);
      if (number != null) widget.onChanged(t.copyWith(margins: build(number)));
    },
  );
  Widget _integerField(TextEditingController controller, AppKey label,
      ValueChanged<int> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+ if (number != null) change(number); });
  Widget _numberField(TextEditingController controller, AppKey label,
      ValueChanged<double> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+(?:\.\d*)? if (number != null) change(number); });
  void _sheet(PrintTemplate t, {
    int? columns, int? rows, double? cellWidthMm, double? cellHeightMm,
    double? gapXMm, double? gapYMm,
  }) {
    final old = t.sheet ?? const PrintSheetLayout(
      columns: 3, rows: 8, cellWidthMm: 70, cellHeightMm: 37);
    widget.onChanged(t.copyWith(sheet: PrintSheetLayout(
      columns: columns ?? old.columns, rows: rows ?? old.rows,
      cellWidthMm: cellWidthMm ?? old.cellWidthMm,
      cellHeightMm: cellHeightMm ?? old.cellHeightMm,
      gapXMm: gapXMm ?? old.gapXMm, gapYMm: gapYMm ?? old.gapYMm,
      paddingMm: old.paddingMm,
    )));
  }
}
))],
                onChanged: (value) {
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(widthMm: number));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.height,
                enabled: widget.enabled && t.kind != PrintTemplateKind.sheet,
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(heightMm: number));
                })),
            ],
          ),
          AppText(PrintTemplateEditorKeys.backgroundAsset),
          AppChipSelect<String>(
            multiple: false,
            searchable: true,
            selected: t.backgroundAssetPath == null
                ? <String>{}
                : {t.backgroundAssetPath!},
            enabled: widget.enabled && widget.assetKeys.isNotEmpty,
            options: [for (final key in widget.assetKeys)
              AppChipOption(value: key, label: key)],
            onChanged: (values) => widget.onChanged(values.isEmpty
                ? t.copyWith(clearBackgroundAsset: true)
                : t.copyWith(backgroundAssetPath: values.first)),
          ),
          if (widget.assetKeys.isEmpty) AppText(PrintTemplateEditorKeys.noExistingAssets),
          AppButton(PrintTemplateEditorKeys.clearBackground,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: widget.enabled && t.backgroundAssetPath != null
                ? () => widget.onChanged(t.copyWith(clearBackgroundAsset: true))
                : null),
          AppButton(PrintTemplateEditorKeys.uploadDisabled,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: null),
          AppText(PrintTemplateEditorPropertyKeys.margins),
          Row(children: [
            Expanded(child: _marginField(_top, PrintTemplateEditorPropertyKeys.top, t, (v) =>
              PrintMargins(topMm: v, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_right, PrintTemplateEditorPropertyKeys.right, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: v,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
          ]),
          Row(children: [
            Expanded(child: _marginField(_bottom, PrintTemplateEditorPropertyKeys.bottom, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: v, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_left, PrintTemplateEditorPropertyKeys.left, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: v))),
          ]),
          if (t.kind == PrintTemplateKind.sheet) ...[
            AppText(PrintTemplateKeys.sheet),
            Row(children: [
              Expanded(child: _integerField(_columns, PrintTemplateEditorPropertyKeys.columns,
                (v) => _sheet(t, columns: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _integerField(_rows, PrintTemplateEditorPropertyKeys.rows,
                (v) => _sheet(t, rows: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_cellWidth, PrintTemplateEditorPropertyKeys.cellWidth,
                (v) => _sheet(t, cellWidthMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_cellHeight, PrintTemplateEditorPropertyKeys.cellHeight,
                (v) => _sheet(t, cellHeightMm: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_gapX, PrintTemplateEditorPropertyKeys.gapX,
                (v) => _sheet(t, gapXMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_gapY, PrintTemplateEditorPropertyKeys.gapY,
                (v) => _sheet(t, gapYMm: v))),
            ]),
          ],
        ],
      ),
    );
  }
  Widget _marginField(TextEditingController controller, AppKey label,
      PrintTemplate t, PrintMargins Function(double) build) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) {
      final number = double.tryParse(value);
      if (number != null) widget.onChanged(t.copyWith(margins: build(number)));
    },
  );
  Widget _integerField(TextEditingController controller, AppKey label,
      ValueChanged<int> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = int.tryParse(value); if (number != null) change(number); });
  Widget _numberField(TextEditingController controller, AppKey label,
      ValueChanged<double> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = double.tryParse(value); if (number != null) change(number); });
  void _sheet(PrintTemplate t, {
    int? columns, int? rows, double? cellWidthMm, double? cellHeightMm,
    double? gapXMm, double? gapYMm,
  }) {
    final old = t.sheet ?? const PrintSheetLayout(
      columns: 3, rows: 8, cellWidthMm: 70, cellHeightMm: 37);
    widget.onChanged(t.copyWith(sheet: PrintSheetLayout(
      columns: columns ?? old.columns, rows: rows ?? old.rows,
      cellWidthMm: cellWidthMm ?? old.cellWidthMm,
      cellHeightMm: cellHeightMm ?? old.cellHeightMm,
      gapXMm: gapXMm ?? old.gapXMm, gapYMm: gapYMm ?? old.gapYMm,
      paddingMm: old.paddingMm,
    )));
  }
}
))],
    onChanged: (value) {
      final number = double.tryParse(value);
      if (number != null) widget.onChanged(t.copyWith(margins: build(number)));
    },
  );
  Widget _integerField(TextEditingController controller, AppKey label,
      ValueChanged<int> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = int.tryParse(value); if (number != null) change(number); });
  Widget _numberField(TextEditingController controller, AppKey label,
      ValueChanged<double> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = double.tryParse(value); if (number != null) change(number); });
  void _sheet(PrintTemplate t, {
    int? columns, int? rows, double? cellWidthMm, double? cellHeightMm,
    double? gapXMm, double? gapYMm,
  }) {
    final old = t.sheet ?? const PrintSheetLayout(
      columns: 3, rows: 8, cellWidthMm: 70, cellHeightMm: 37);
    widget.onChanged(t.copyWith(sheet: PrintSheetLayout(
      columns: columns ?? old.columns, rows: rows ?? old.rows,
      cellWidthMm: cellWidthMm ?? old.cellWidthMm,
      cellHeightMm: cellHeightMm ?? old.cellHeightMm,
      gapXMm: gapXMm ?? old.gapXMm, gapYMm: gapYMm ?? old.gapYMm,
      paddingMm: old.paddingMm,
    )));
  }
}
))],
                onChanged: (value) {
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(widthMm: number));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.height,
                enabled: widget.enabled && t.kind != PrintTemplateKind.sheet,
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(heightMm: number));
                })),
            ],
          ),
          AppText(PrintTemplateEditorKeys.backgroundAsset),
          AppChipSelect<String>(
            multiple: false,
            searchable: true,
            selected: t.backgroundAssetPath == null
                ? <String>{}
                : {t.backgroundAssetPath!},
            enabled: widget.enabled && widget.assetKeys.isNotEmpty,
            options: [for (final key in widget.assetKeys)
              AppChipOption(value: key, label: key)],
            onChanged: (values) => widget.onChanged(values.isEmpty
                ? t.copyWith(clearBackgroundAsset: true)
                : t.copyWith(backgroundAssetPath: values.first)),
          ),
          if (widget.assetKeys.isEmpty) AppText(PrintTemplateEditorKeys.noExistingAssets),
          AppButton(PrintTemplateEditorKeys.clearBackground,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: widget.enabled && t.backgroundAssetPath != null
                ? () => widget.onChanged(t.copyWith(clearBackgroundAsset: true))
                : null),
          AppButton(PrintTemplateEditorKeys.uploadDisabled,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: null),
          AppText(PrintTemplateEditorPropertyKeys.margins),
          Row(children: [
            Expanded(child: _marginField(_top, PrintTemplateEditorPropertyKeys.top, t, (v) =>
              PrintMargins(topMm: v, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_right, PrintTemplateEditorPropertyKeys.right, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: v,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
          ]),
          Row(children: [
            Expanded(child: _marginField(_bottom, PrintTemplateEditorPropertyKeys.bottom, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: v, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_left, PrintTemplateEditorPropertyKeys.left, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: v))),
          ]),
          if (t.kind == PrintTemplateKind.sheet) ...[
            AppText(PrintTemplateKeys.sheet),
            Row(children: [
              Expanded(child: _integerField(_columns, PrintTemplateEditorPropertyKeys.columns,
                (v) => _sheet(t, columns: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _integerField(_rows, PrintTemplateEditorPropertyKeys.rows,
                (v) => _sheet(t, rows: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_cellWidth, PrintTemplateEditorPropertyKeys.cellWidth,
                (v) => _sheet(t, cellWidthMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_cellHeight, PrintTemplateEditorPropertyKeys.cellHeight,
                (v) => _sheet(t, cellHeightMm: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_gapX, PrintTemplateEditorPropertyKeys.gapX,
                (v) => _sheet(t, gapXMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_gapY, PrintTemplateEditorPropertyKeys.gapY,
                (v) => _sheet(t, gapYMm: v))),
            ]),
          ],
        ],
      ),
    );
  }
  Widget _marginField(TextEditingController controller, AppKey label,
      PrintTemplate t, PrintMargins Function(double) build) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) {
      final number = double.tryParse(value);
      if (number != null) widget.onChanged(t.copyWith(margins: build(number)));
    },
  );
  Widget _integerField(TextEditingController controller, AppKey label,
      ValueChanged<int> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = int.tryParse(value); if (number != null) change(number); });
  Widget _numberField(TextEditingController controller, AppKey label,
      ValueChanged<double> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = double.tryParse(value); if (number != null) change(number); });
  void _sheet(PrintTemplate t, {
    int? columns, int? rows, double? cellWidthMm, double? cellHeightMm,
    double? gapXMm, double? gapYMm,
  }) {
    final old = t.sheet ?? const PrintSheetLayout(
      columns: 3, rows: 8, cellWidthMm: 70, cellHeightMm: 37);
    widget.onChanged(t.copyWith(sheet: PrintSheetLayout(
      columns: columns ?? old.columns, rows: rows ?? old.rows,
      cellWidthMm: cellWidthMm ?? old.cellWidthMm,
      cellHeightMm: cellHeightMm ?? old.cellHeightMm,
      gapXMm: gapXMm ?? old.gapXMm, gapYMm: gapYMm ?? old.gapYMm,
      paddingMm: old.paddingMm,
    )));
  }
}
))],
    onChanged: (value) { final number = int.tryParse(value); if (number != null) change(number); });
  Widget _numberField(TextEditingController controller, AppKey label,
      ValueChanged<double> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = double.tryParse(value); if (number != null) change(number); });
  void _sheet(PrintTemplate t, {
    int? columns, int? rows, double? cellWidthMm, double? cellHeightMm,
    double? gapXMm, double? gapYMm,
  }) {
    final old = t.sheet ?? const PrintSheetLayout(
      columns: 3, rows: 8, cellWidthMm: 70, cellHeightMm: 37);
    widget.onChanged(t.copyWith(sheet: PrintSheetLayout(
      columns: columns ?? old.columns, rows: rows ?? old.rows,
      cellWidthMm: cellWidthMm ?? old.cellWidthMm,
      cellHeightMm: cellHeightMm ?? old.cellHeightMm,
      gapXMm: gapXMm ?? old.gapXMm, gapYMm: gapYMm ?? old.gapYMm,
      paddingMm: old.paddingMm,
    )));
  }
}
))],
                onChanged: (value) {
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(widthMm: number));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.height,
                enabled: widget.enabled && t.kind != PrintTemplateKind.sheet,
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(heightMm: number));
                })),
            ],
          ),
          AppText(PrintTemplateEditorKeys.backgroundAsset),
          AppChipSelect<String>(
            multiple: false,
            searchable: true,
            selected: t.backgroundAssetPath == null
                ? <String>{}
                : {t.backgroundAssetPath!},
            enabled: widget.enabled && widget.assetKeys.isNotEmpty,
            options: [for (final key in widget.assetKeys)
              AppChipOption(value: key, label: key)],
            onChanged: (values) => widget.onChanged(values.isEmpty
                ? t.copyWith(clearBackgroundAsset: true)
                : t.copyWith(backgroundAssetPath: values.first)),
          ),
          if (widget.assetKeys.isEmpty) AppText(PrintTemplateEditorKeys.noExistingAssets),
          AppButton(PrintTemplateEditorKeys.clearBackground,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: widget.enabled && t.backgroundAssetPath != null
                ? () => widget.onChanged(t.copyWith(clearBackgroundAsset: true))
                : null),
          AppButton(PrintTemplateEditorKeys.uploadDisabled,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: null),
          AppText(PrintTemplateEditorPropertyKeys.margins),
          Row(children: [
            Expanded(child: _marginField(_top, PrintTemplateEditorPropertyKeys.top, t, (v) =>
              PrintMargins(topMm: v, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_right, PrintTemplateEditorPropertyKeys.right, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: v,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
          ]),
          Row(children: [
            Expanded(child: _marginField(_bottom, PrintTemplateEditorPropertyKeys.bottom, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: v, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_left, PrintTemplateEditorPropertyKeys.left, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: v))),
          ]),
          if (t.kind == PrintTemplateKind.sheet) ...[
            AppText(PrintTemplateKeys.sheet),
            Row(children: [
              Expanded(child: _integerField(_columns, PrintTemplateEditorPropertyKeys.columns,
                (v) => _sheet(t, columns: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _integerField(_rows, PrintTemplateEditorPropertyKeys.rows,
                (v) => _sheet(t, rows: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_cellWidth, PrintTemplateEditorPropertyKeys.cellWidth,
                (v) => _sheet(t, cellWidthMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_cellHeight, PrintTemplateEditorPropertyKeys.cellHeight,
                (v) => _sheet(t, cellHeightMm: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_gapX, PrintTemplateEditorPropertyKeys.gapX,
                (v) => _sheet(t, gapXMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_gapY, PrintTemplateEditorPropertyKeys.gapY,
                (v) => _sheet(t, gapYMm: v))),
            ]),
          ],
        ],
      ),
    );
  }
  Widget _marginField(TextEditingController controller, AppKey label,
      PrintTemplate t, PrintMargins Function(double) build) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) {
      final number = double.tryParse(value);
      if (number != null) widget.onChanged(t.copyWith(margins: build(number)));
    },
  );
  Widget _integerField(TextEditingController controller, AppKey label,
      ValueChanged<int> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = int.tryParse(value); if (number != null) change(number); });
  Widget _numberField(TextEditingController controller, AppKey label,
      ValueChanged<double> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = double.tryParse(value); if (number != null) change(number); });
  void _sheet(PrintTemplate t, {
    int? columns, int? rows, double? cellWidthMm, double? cellHeightMm,
    double? gapXMm, double? gapYMm,
  }) {
    final old = t.sheet ?? const PrintSheetLayout(
      columns: 3, rows: 8, cellWidthMm: 70, cellHeightMm: 37);
    widget.onChanged(t.copyWith(sheet: PrintSheetLayout(
      columns: columns ?? old.columns, rows: rows ?? old.rows,
      cellWidthMm: cellWidthMm ?? old.cellWidthMm,
      cellHeightMm: cellHeightMm ?? old.cellHeightMm,
      gapXMm: gapXMm ?? old.gapXMm, gapYMm: gapYMm ?? old.gapYMm,
      paddingMm: old.paddingMm,
    )));
  }
}
))],
    onChanged: (value) {
      final number = double.tryParse(value);
      if (number != null) widget.onChanged(t.copyWith(margins: build(number)));
    },
  );
  Widget _integerField(TextEditingController controller, AppKey label,
      ValueChanged<int> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = int.tryParse(value); if (number != null) change(number); });
  Widget _numberField(TextEditingController controller, AppKey label,
      ValueChanged<double> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = double.tryParse(value); if (number != null) change(number); });
  void _sheet(PrintTemplate t, {
    int? columns, int? rows, double? cellWidthMm, double? cellHeightMm,
    double? gapXMm, double? gapYMm,
  }) {
    final old = t.sheet ?? const PrintSheetLayout(
      columns: 3, rows: 8, cellWidthMm: 70, cellHeightMm: 37);
    widget.onChanged(t.copyWith(sheet: PrintSheetLayout(
      columns: columns ?? old.columns, rows: rows ?? old.rows,
      cellWidthMm: cellWidthMm ?? old.cellWidthMm,
      cellHeightMm: cellHeightMm ?? old.cellHeightMm,
      gapXMm: gapXMm ?? old.gapXMm, gapYMm: gapYMm ?? old.gapYMm,
      paddingMm: old.paddingMm,
    )));
  }
}
))],
                onChanged: (value) {
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(widthMm: number));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.height,
                enabled: widget.enabled && t.kind != PrintTemplateKind.sheet,
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(heightMm: number));
                })),
            ],
          ),
          AppText(PrintTemplateEditorKeys.backgroundAsset),
          AppChipSelect<String>(
            multiple: false,
            searchable: true,
            selected: t.backgroundAssetPath == null
                ? <String>{}
                : {t.backgroundAssetPath!},
            enabled: widget.enabled && widget.assetKeys.isNotEmpty,
            options: [for (final key in widget.assetKeys)
              AppChipOption(value: key, label: key)],
            onChanged: (values) => widget.onChanged(values.isEmpty
                ? t.copyWith(clearBackgroundAsset: true)
                : t.copyWith(backgroundAssetPath: values.first)),
          ),
          if (widget.assetKeys.isEmpty) AppText(PrintTemplateEditorKeys.noExistingAssets),
          AppButton(PrintTemplateEditorKeys.clearBackground,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: widget.enabled && t.backgroundAssetPath != null
                ? () => widget.onChanged(t.copyWith(clearBackgroundAsset: true))
                : null),
          AppButton(PrintTemplateEditorKeys.uploadDisabled,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: null),
          AppText(PrintTemplateEditorPropertyKeys.margins),
          Row(children: [
            Expanded(child: _marginField(_top, PrintTemplateEditorPropertyKeys.top, t, (v) =>
              PrintMargins(topMm: v, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_right, PrintTemplateEditorPropertyKeys.right, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: v,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
          ]),
          Row(children: [
            Expanded(child: _marginField(_bottom, PrintTemplateEditorPropertyKeys.bottom, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: v, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_left, PrintTemplateEditorPropertyKeys.left, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: v))),
          ]),
          if (t.kind == PrintTemplateKind.sheet) ...[
            AppText(PrintTemplateKeys.sheet),
            Row(children: [
              Expanded(child: _integerField(_columns, PrintTemplateEditorPropertyKeys.columns,
                (v) => _sheet(t, columns: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _integerField(_rows, PrintTemplateEditorPropertyKeys.rows,
                (v) => _sheet(t, rows: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_cellWidth, PrintTemplateEditorPropertyKeys.cellWidth,
                (v) => _sheet(t, cellWidthMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_cellHeight, PrintTemplateEditorPropertyKeys.cellHeight,
                (v) => _sheet(t, cellHeightMm: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_gapX, PrintTemplateEditorPropertyKeys.gapX,
                (v) => _sheet(t, gapXMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_gapY, PrintTemplateEditorPropertyKeys.gapY,
                (v) => _sheet(t, gapYMm: v))),
            ]),
          ],
        ],
      ),
    );
  }
  Widget _marginField(TextEditingController controller, AppKey label,
      PrintTemplate t, PrintMargins Function(double) build) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) {
      final number = double.tryParse(value);
      if (number != null) widget.onChanged(t.copyWith(margins: build(number)));
    },
  );
  Widget _integerField(TextEditingController controller, AppKey label,
      ValueChanged<int> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = int.tryParse(value); if (number != null) change(number); });
  Widget _numberField(TextEditingController controller, AppKey label,
      ValueChanged<double> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = double.tryParse(value); if (number != null) change(number); });
  void _sheet(PrintTemplate t, {
    int? columns, int? rows, double? cellWidthMm, double? cellHeightMm,
    double? gapXMm, double? gapYMm,
  }) {
    final old = t.sheet ?? const PrintSheetLayout(
      columns: 3, rows: 8, cellWidthMm: 70, cellHeightMm: 37);
    widget.onChanged(t.copyWith(sheet: PrintSheetLayout(
      columns: columns ?? old.columns, rows: rows ?? old.rows,
      cellWidthMm: cellWidthMm ?? old.cellWidthMm,
      cellHeightMm: cellHeightMm ?? old.cellHeightMm,
      gapXMm: gapXMm ?? old.gapXMm, gapYMm: gapYMm ?? old.gapYMm,
      paddingMm: old.paddingMm,
    )));
  }
}
))],
    onChanged: (value) { final number = double.tryParse(value); if (number != null) change(number); });
  void _sheet(PrintTemplate t, {
    int? columns, int? rows, double? cellWidthMm, double? cellHeightMm,
    double? gapXMm, double? gapYMm,
  }) {
    final old = t.sheet ?? const PrintSheetLayout(
      columns: 3, rows: 8, cellWidthMm: 70, cellHeightMm: 37);
    widget.onChanged(t.copyWith(sheet: PrintSheetLayout(
      columns: columns ?? old.columns, rows: rows ?? old.rows,
      cellWidthMm: cellWidthMm ?? old.cellWidthMm,
      cellHeightMm: cellHeightMm ?? old.cellHeightMm,
      gapXMm: gapXMm ?? old.gapXMm, gapYMm: gapYMm ?? old.gapYMm,
      paddingMm: old.paddingMm,
    )));
  }
}
))],
                onChanged: (value) {
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(widthMm: number));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.height,
                enabled: widget.enabled && t.kind != PrintTemplateKind.sheet,
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(heightMm: number));
                })),
            ],
          ),
          AppText(PrintTemplateEditorKeys.backgroundAsset),
          AppChipSelect<String>(
            multiple: false,
            searchable: true,
            selected: t.backgroundAssetPath == null
                ? <String>{}
                : {t.backgroundAssetPath!},
            enabled: widget.enabled && widget.assetKeys.isNotEmpty,
            options: [for (final key in widget.assetKeys)
              AppChipOption(value: key, label: key)],
            onChanged: (values) => widget.onChanged(values.isEmpty
                ? t.copyWith(clearBackgroundAsset: true)
                : t.copyWith(backgroundAssetPath: values.first)),
          ),
          if (widget.assetKeys.isEmpty) AppText(PrintTemplateEditorKeys.noExistingAssets),
          AppButton(PrintTemplateEditorKeys.clearBackground,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: widget.enabled && t.backgroundAssetPath != null
                ? () => widget.onChanged(t.copyWith(clearBackgroundAsset: true))
                : null),
          AppButton(PrintTemplateEditorKeys.uploadDisabled,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: null),
          AppText(PrintTemplateEditorPropertyKeys.margins),
          Row(children: [
            Expanded(child: _marginField(_top, PrintTemplateEditorPropertyKeys.top, t, (v) =>
              PrintMargins(topMm: v, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_right, PrintTemplateEditorPropertyKeys.right, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: v,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
          ]),
          Row(children: [
            Expanded(child: _marginField(_bottom, PrintTemplateEditorPropertyKeys.bottom, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: v, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_left, PrintTemplateEditorPropertyKeys.left, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: v))),
          ]),
          if (t.kind == PrintTemplateKind.sheet) ...[
            AppText(PrintTemplateKeys.sheet),
            Row(children: [
              Expanded(child: _integerField(_columns, PrintTemplateEditorPropertyKeys.columns,
                (v) => _sheet(t, columns: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _integerField(_rows, PrintTemplateEditorPropertyKeys.rows,
                (v) => _sheet(t, rows: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_cellWidth, PrintTemplateEditorPropertyKeys.cellWidth,
                (v) => _sheet(t, cellWidthMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_cellHeight, PrintTemplateEditorPropertyKeys.cellHeight,
                (v) => _sheet(t, cellHeightMm: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_gapX, PrintTemplateEditorPropertyKeys.gapX,
                (v) => _sheet(t, gapXMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_gapY, PrintTemplateEditorPropertyKeys.gapY,
                (v) => _sheet(t, gapYMm: v))),
            ]),
          ],
        ],
      ),
    );
  }
  Widget _marginField(TextEditingController controller, AppKey label,
      PrintTemplate t, PrintMargins Function(double) build) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) {
      final number = double.tryParse(value);
      if (number != null) widget.onChanged(t.copyWith(margins: build(number)));
    },
  );
  Widget _integerField(TextEditingController controller, AppKey label,
      ValueChanged<int> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = int.tryParse(value); if (number != null) change(number); });
  Widget _numberField(TextEditingController controller, AppKey label,
      ValueChanged<double> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = double.tryParse(value); if (number != null) change(number); });
  void _sheet(PrintTemplate t, {
    int? columns, int? rows, double? cellWidthMm, double? cellHeightMm,
    double? gapXMm, double? gapYMm,
  }) {
    final old = t.sheet ?? const PrintSheetLayout(
      columns: 3, rows: 8, cellWidthMm: 70, cellHeightMm: 37);
    widget.onChanged(t.copyWith(sheet: PrintSheetLayout(
      columns: columns ?? old.columns, rows: rows ?? old.rows,
      cellWidthMm: cellWidthMm ?? old.cellWidthMm,
      cellHeightMm: cellHeightMm ?? old.cellHeightMm,
      gapXMm: gapXMm ?? old.gapXMm, gapYMm: gapYMm ?? old.gapYMm,
      paddingMm: old.paddingMm,
    )));
  }
}
))],
    onChanged: (value) {
      final number = double.tryParse(value);
      if (number != null) widget.onChanged(t.copyWith(margins: build(number)));
    },
  );
  Widget _integerField(TextEditingController controller, AppKey label,
      ValueChanged<int> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = int.tryParse(value); if (number != null) change(number); });
  Widget _numberField(TextEditingController controller, AppKey label,
      ValueChanged<double> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = double.tryParse(value); if (number != null) change(number); });
  void _sheet(PrintTemplate t, {
    int? columns, int? rows, double? cellWidthMm, double? cellHeightMm,
    double? gapXMm, double? gapYMm,
  }) {
    final old = t.sheet ?? const PrintSheetLayout(
      columns: 3, rows: 8, cellWidthMm: 70, cellHeightMm: 37);
    widget.onChanged(t.copyWith(sheet: PrintSheetLayout(
      columns: columns ?? old.columns, rows: rows ?? old.rows,
      cellWidthMm: cellWidthMm ?? old.cellWidthMm,
      cellHeightMm: cellHeightMm ?? old.cellHeightMm,
      gapXMm: gapXMm ?? old.gapXMm, gapYMm: gapYMm ?? old.gapYMm,
      paddingMm: old.paddingMm,
    )));
  }
}
))],
                onChanged: (value) {
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(widthMm: number));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.height,
                enabled: widget.enabled && t.kind != PrintTemplateKind.sheet,
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(heightMm: number));
                })),
            ],
          ),
          AppText(PrintTemplateEditorKeys.backgroundAsset),
          AppChipSelect<String>(
            multiple: false,
            searchable: true,
            selected: t.backgroundAssetPath == null
                ? <String>{}
                : {t.backgroundAssetPath!},
            enabled: widget.enabled && widget.assetKeys.isNotEmpty,
            options: [for (final key in widget.assetKeys)
              AppChipOption(value: key, label: key)],
            onChanged: (values) => widget.onChanged(values.isEmpty
                ? t.copyWith(clearBackgroundAsset: true)
                : t.copyWith(backgroundAssetPath: values.first)),
          ),
          if (widget.assetKeys.isEmpty) AppText(PrintTemplateEditorKeys.noExistingAssets),
          AppButton(PrintTemplateEditorKeys.clearBackground,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: widget.enabled && t.backgroundAssetPath != null
                ? () => widget.onChanged(t.copyWith(clearBackgroundAsset: true))
                : null),
          AppButton(PrintTemplateEditorKeys.uploadDisabled,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: null),
          AppText(PrintTemplateEditorPropertyKeys.margins),
          Row(children: [
            Expanded(child: _marginField(_top, PrintTemplateEditorPropertyKeys.top, t, (v) =>
              PrintMargins(topMm: v, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_right, PrintTemplateEditorPropertyKeys.right, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: v,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
          ]),
          Row(children: [
            Expanded(child: _marginField(_bottom, PrintTemplateEditorPropertyKeys.bottom, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: v, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_left, PrintTemplateEditorPropertyKeys.left, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: v))),
          ]),
          if (t.kind == PrintTemplateKind.sheet) ...[
            AppText(PrintTemplateKeys.sheet),
            Row(children: [
              Expanded(child: _integerField(_columns, PrintTemplateEditorPropertyKeys.columns,
                (v) => _sheet(t, columns: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _integerField(_rows, PrintTemplateEditorPropertyKeys.rows,
                (v) => _sheet(t, rows: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_cellWidth, PrintTemplateEditorPropertyKeys.cellWidth,
                (v) => _sheet(t, cellWidthMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_cellHeight, PrintTemplateEditorPropertyKeys.cellHeight,
                (v) => _sheet(t, cellHeightMm: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_gapX, PrintTemplateEditorPropertyKeys.gapX,
                (v) => _sheet(t, gapXMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_gapY, PrintTemplateEditorPropertyKeys.gapY,
                (v) => _sheet(t, gapYMm: v))),
            ]),
          ],
        ],
      ),
    );
  }
  Widget _marginField(TextEditingController controller, AppKey label,
      PrintTemplate t, PrintMargins Function(double) build) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) {
      final number = double.tryParse(value);
      if (number != null) widget.onChanged(t.copyWith(margins: build(number)));
    },
  );
  Widget _integerField(TextEditingController controller, AppKey label,
      ValueChanged<int> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = int.tryParse(value); if (number != null) change(number); });
  Widget _numberField(TextEditingController controller, AppKey label,
      ValueChanged<double> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = double.tryParse(value); if (number != null) change(number); });
  void _sheet(PrintTemplate t, {
    int? columns, int? rows, double? cellWidthMm, double? cellHeightMm,
    double? gapXMm, double? gapYMm,
  }) {
    final old = t.sheet ?? const PrintSheetLayout(
      columns: 3, rows: 8, cellWidthMm: 70, cellHeightMm: 37);
    widget.onChanged(t.copyWith(sheet: PrintSheetLayout(
      columns: columns ?? old.columns, rows: rows ?? old.rows,
      cellWidthMm: cellWidthMm ?? old.cellWidthMm,
      cellHeightMm: cellHeightMm ?? old.cellHeightMm,
      gapXMm: gapXMm ?? old.gapXMm, gapYMm: gapYMm ?? old.gapYMm,
      paddingMm: old.paddingMm,
    )));
  }
}
))],
    onChanged: (value) { final number = int.tryParse(value); if (number != null) change(number); });
  Widget _numberField(TextEditingController controller, AppKey label,
      ValueChanged<double> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = double.tryParse(value); if (number != null) change(number); });
  void _sheet(PrintTemplate t, {
    int? columns, int? rows, double? cellWidthMm, double? cellHeightMm,
    double? gapXMm, double? gapYMm,
  }) {
    final old = t.sheet ?? const PrintSheetLayout(
      columns: 3, rows: 8, cellWidthMm: 70, cellHeightMm: 37);
    widget.onChanged(t.copyWith(sheet: PrintSheetLayout(
      columns: columns ?? old.columns, rows: rows ?? old.rows,
      cellWidthMm: cellWidthMm ?? old.cellWidthMm,
      cellHeightMm: cellHeightMm ?? old.cellHeightMm,
      gapXMm: gapXMm ?? old.gapXMm, gapYMm: gapYMm ?? old.gapYMm,
      paddingMm: old.paddingMm,
    )));
  }
}
))],
                onChanged: (value) {
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(widthMm: number));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.height,
                enabled: widget.enabled && t.kind != PrintTemplateKind.sheet,
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(heightMm: number));
                })),
            ],
          ),
          AppText(PrintTemplateEditorKeys.backgroundAsset),
          AppChipSelect<String>(
            multiple: false,
            searchable: true,
            selected: t.backgroundAssetPath == null
                ? <String>{}
                : {t.backgroundAssetPath!},
            enabled: widget.enabled && widget.assetKeys.isNotEmpty,
            options: [for (final key in widget.assetKeys)
              AppChipOption(value: key, label: key)],
            onChanged: (values) => widget.onChanged(values.isEmpty
                ? t.copyWith(clearBackgroundAsset: true)
                : t.copyWith(backgroundAssetPath: values.first)),
          ),
          if (widget.assetKeys.isEmpty) AppText(PrintTemplateEditorKeys.noExistingAssets),
          AppButton(PrintTemplateEditorKeys.clearBackground,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: widget.enabled && t.backgroundAssetPath != null
                ? () => widget.onChanged(t.copyWith(clearBackgroundAsset: true))
                : null),
          AppButton(PrintTemplateEditorKeys.uploadDisabled,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: null),
          AppText(PrintTemplateEditorPropertyKeys.margins),
          Row(children: [
            Expanded(child: _marginField(_top, PrintTemplateEditorPropertyKeys.top, t, (v) =>
              PrintMargins(topMm: v, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_right, PrintTemplateEditorPropertyKeys.right, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: v,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
          ]),
          Row(children: [
            Expanded(child: _marginField(_bottom, PrintTemplateEditorPropertyKeys.bottom, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: v, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_left, PrintTemplateEditorPropertyKeys.left, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: v))),
          ]),
          if (t.kind == PrintTemplateKind.sheet) ...[
            AppText(PrintTemplateKeys.sheet),
            Row(children: [
              Expanded(child: _integerField(_columns, PrintTemplateEditorPropertyKeys.columns,
                (v) => _sheet(t, columns: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _integerField(_rows, PrintTemplateEditorPropertyKeys.rows,
                (v) => _sheet(t, rows: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_cellWidth, PrintTemplateEditorPropertyKeys.cellWidth,
                (v) => _sheet(t, cellWidthMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_cellHeight, PrintTemplateEditorPropertyKeys.cellHeight,
                (v) => _sheet(t, cellHeightMm: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_gapX, PrintTemplateEditorPropertyKeys.gapX,
                (v) => _sheet(t, gapXMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_gapY, PrintTemplateEditorPropertyKeys.gapY,
                (v) => _sheet(t, gapYMm: v))),
            ]),
          ],
        ],
      ),
    );
  }
  Widget _marginField(TextEditingController controller, AppKey label,
      PrintTemplate t, PrintMargins Function(double) build) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) {
      final number = double.tryParse(value);
      if (number != null) widget.onChanged(t.copyWith(margins: build(number)));
    },
  );
  Widget _integerField(TextEditingController controller, AppKey label,
      ValueChanged<int> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = int.tryParse(value); if (number != null) change(number); });
  Widget _numberField(TextEditingController controller, AppKey label,
      ValueChanged<double> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = double.tryParse(value); if (number != null) change(number); });
  void _sheet(PrintTemplate t, {
    int? columns, int? rows, double? cellWidthMm, double? cellHeightMm,
    double? gapXMm, double? gapYMm,
  }) {
    final old = t.sheet ?? const PrintSheetLayout(
      columns: 3, rows: 8, cellWidthMm: 70, cellHeightMm: 37);
    widget.onChanged(t.copyWith(sheet: PrintSheetLayout(
      columns: columns ?? old.columns, rows: rows ?? old.rows,
      cellWidthMm: cellWidthMm ?? old.cellWidthMm,
      cellHeightMm: cellHeightMm ?? old.cellHeightMm,
      gapXMm: gapXMm ?? old.gapXMm, gapYMm: gapYMm ?? old.gapYMm,
      paddingMm: old.paddingMm,
    )));
  }
}
))],
    onChanged: (value) {
      final number = double.tryParse(value);
      if (number != null) widget.onChanged(t.copyWith(margins: build(number)));
    },
  );
  Widget _integerField(TextEditingController controller, AppKey label,
      ValueChanged<int> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = int.tryParse(value); if (number != null) change(number); });
  Widget _numberField(TextEditingController controller, AppKey label,
      ValueChanged<double> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = double.tryParse(value); if (number != null) change(number); });
  void _sheet(PrintTemplate t, {
    int? columns, int? rows, double? cellWidthMm, double? cellHeightMm,
    double? gapXMm, double? gapYMm,
  }) {
    final old = t.sheet ?? const PrintSheetLayout(
      columns: 3, rows: 8, cellWidthMm: 70, cellHeightMm: 37);
    widget.onChanged(t.copyWith(sheet: PrintSheetLayout(
      columns: columns ?? old.columns, rows: rows ?? old.rows,
      cellWidthMm: cellWidthMm ?? old.cellWidthMm,
      cellHeightMm: cellHeightMm ?? old.cellHeightMm,
      gapXMm: gapXMm ?? old.gapXMm, gapYMm: gapYMm ?? old.gapYMm,
      paddingMm: old.paddingMm,
    )));
  }
}
))],
                onChanged: (value) {
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(widthMm: number));
                })),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: AppTextField(controller: _height,
                labelKey: PrintTemplateEditorPropertyKeys.height,
                enabled: widget.enabled && t.kind != PrintTemplateKind.sheet,
                keyboardType: TextInputType.number,
                onChanged: (value) {
                  final number = double.tryParse(value);
                  if (number != null) widget.onChanged(t.copyWith(heightMm: number));
                })),
            ],
          ),
          AppText(PrintTemplateEditorKeys.backgroundAsset),
          AppChipSelect<String>(
            multiple: false,
            searchable: true,
            selected: t.backgroundAssetPath == null
                ? <String>{}
                : {t.backgroundAssetPath!},
            enabled: widget.enabled && widget.assetKeys.isNotEmpty,
            options: [for (final key in widget.assetKeys)
              AppChipOption(value: key, label: key)],
            onChanged: (values) => widget.onChanged(values.isEmpty
                ? t.copyWith(clearBackgroundAsset: true)
                : t.copyWith(backgroundAssetPath: values.first)),
          ),
          if (widget.assetKeys.isEmpty) AppText(PrintTemplateEditorKeys.noExistingAssets),
          AppButton(PrintTemplateEditorKeys.clearBackground,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: widget.enabled && t.backgroundAssetPath != null
                ? () => widget.onChanged(t.copyWith(clearBackgroundAsset: true))
                : null),
          AppButton(PrintTemplateEditorKeys.uploadDisabled,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: null),
          AppText(PrintTemplateEditorPropertyKeys.margins),
          Row(children: [
            Expanded(child: _marginField(_top, PrintTemplateEditorPropertyKeys.top, t, (v) =>
              PrintMargins(topMm: v, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_right, PrintTemplateEditorPropertyKeys.right, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: v,
                bottomMm: t.margins.bottomMm, leftMm: t.margins.leftMm))),
          ]),
          Row(children: [
            Expanded(child: _marginField(_bottom, PrintTemplateEditorPropertyKeys.bottom, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: v, leftMm: t.margins.leftMm))),
            context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(child: _marginField(_left, PrintTemplateEditorPropertyKeys.left, t, (v) =>
              PrintMargins(topMm: t.margins.topMm, rightMm: t.margins.rightMm,
                bottomMm: t.margins.bottomMm, leftMm: v))),
          ]),
          if (t.kind == PrintTemplateKind.sheet) ...[
            AppText(PrintTemplateKeys.sheet),
            Row(children: [
              Expanded(child: _integerField(_columns, PrintTemplateEditorPropertyKeys.columns,
                (v) => _sheet(t, columns: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _integerField(_rows, PrintTemplateEditorPropertyKeys.rows,
                (v) => _sheet(t, rows: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_cellWidth, PrintTemplateEditorPropertyKeys.cellWidth,
                (v) => _sheet(t, cellWidthMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_cellHeight, PrintTemplateEditorPropertyKeys.cellHeight,
                (v) => _sheet(t, cellHeightMm: v))),
            ]),
            Row(children: [
              Expanded(child: _numberField(_gapX, PrintTemplateEditorPropertyKeys.gapX,
                (v) => _sheet(t, gapXMm: v))),
              context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
              Expanded(child: _numberField(_gapY, PrintTemplateEditorPropertyKeys.gapY,
                (v) => _sheet(t, gapYMm: v))),
            ]),
          ],
        ],
      ),
    );
  }
  Widget _marginField(TextEditingController controller, AppKey label,
      PrintTemplate t, PrintMargins Function(double) build) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) {
      final number = double.tryParse(value);
      if (number != null) widget.onChanged(t.copyWith(margins: build(number)));
    },
  );
  Widget _integerField(TextEditingController controller, AppKey label,
      ValueChanged<int> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = int.tryParse(value); if (number != null) change(number); });
  Widget _numberField(TextEditingController controller, AppKey label,
      ValueChanged<double> change) => AppTextField(
    controller: controller, labelKey: label, enabled: widget.enabled,
    keyboardType: TextInputType.number,
    onChanged: (value) { final number = double.tryParse(value); if (number != null) change(number); });
  void _sheet(PrintTemplate t, {
    int? columns, int? rows, double? cellWidthMm, double? cellHeightMm,
    double? gapXMm, double? gapYMm,
  }) {
    final old = t.sheet ?? const PrintSheetLayout(
      columns: 3, rows: 8, cellWidthMm: 70, cellHeightMm: 37);
    widget.onChanged(t.copyWith(sheet: PrintSheetLayout(
      columns: columns ?? old.columns, rows: rows ?? old.rows,
      cellWidthMm: cellWidthMm ?? old.cellWidthMm,
      cellHeightMm: cellHeightMm ?? old.cellHeightMm,
      gapXMm: gapXMm ?? old.gapXMm, gapYMm: gapYMm ?? old.gapYMm,
      paddingMm: old.paddingMm,
    )));
  }
}
