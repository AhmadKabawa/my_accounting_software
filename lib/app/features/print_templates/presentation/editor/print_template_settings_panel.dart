import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';

import '../localization/print_template_editor_keys.dart';
import '../localization/print_template_editor_property_keys.dart';
import 'print_template_input_formatters.dart';
import 'print_template_kind_fields.dart';
import 'print_template_sheet_settings_panel.dart';

class PrintTemplateSettingsPanel extends StatefulWidget {
  const PrintTemplateSettingsPanel({
    super.key,
    required this.template,
    required this.onChanged,
    required this.enabled,
    required this.assetKeys,
    this.onUpload,
  });
  final Future<String?> Function()? onUpload;
  final PrintTemplate template;
  final ValueChanged<PrintTemplate> onChanged;
  final bool enabled;
  final List<String> assetKeys;
  @override
  State<PrintTemplateSettingsPanel> createState() =>
      _PrintTemplateSettingsPanelState();
}

class _PrintTemplateSettingsPanelState
    extends State<PrintTemplateSettingsPanel> {
  late final TextEditingController _name;
  late final TextEditingController _width;
  late final TextEditingController _height;
  late final TextEditingController _top;
  late final TextEditingController _right;
  late final TextEditingController _bottom;
  late final TextEditingController _left;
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
    _sync();
  }

  @override
  void didUpdateWidget(PrintTemplateSettingsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.template != widget.template) _sync();
  }

  void _set(TextEditingController c, String v) {
    if (c.text != v) c.text = v;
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
  }

  String _format(double v) => v % 1 == 0 ? '${v.toInt()}' : '$v';
  @override
  void dispose() {
    for (final controller in [
      _name,
      _width,
      _height,
      _top,
      _right,
      _bottom,
      _left,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.template;
    return AppCard(
      child: AppCollapsible(
        initiallyExpanded: t.id == 'draft',
        header: const AppText(
          PrintTemplateEditorKeys.templateSettings,
          type: AppTextType.titleMedium,
        ),
        child: Column(
          spacing: context.ui.spacing.md,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: _name,
              labelKey: PrintTemplateKeys.templateName,
              enabled: widget.enabled,
              inputFormatters: [LengthLimitingTextInputFormatter(100)],
              onChanged: (value) => widget.onChanged(t.copyWith(name: value)),
            ),
            if (t.name.trim().isEmpty)
              AppText(PrintTemplateEditorKeys.nameRequired),
            PrintTemplateKindFields(template: t, enabled: widget.enabled, onChanged: widget.onChanged),
            FormFieldRow(
              children: [
                _numberField(
                  _width,
                  PrintTemplateEditorPropertyKeys.width,
                  (value) => widget.onChanged(t.copyWith(widthMm: value)),
                ),
                _numberField(
                  _height,
                  PrintTemplateEditorPropertyKeys.height,
                  (value) => widget.onChanged(t.copyWith(heightMm: value)),
                  editable: t.kind != PrintTemplateKind.sheet,
                ),
              ],
            ),
            AppText(PrintTemplateEditorKeys.backgroundAsset),
            Directionality(
              textDirection: TextDirection.ltr,
              child: AppChipSelect<String>(
                multiple: false,
                searchable: true,
                selected:
                    t.backgroundAssetPath != null &&
                        widget.assetKeys.contains(t.backgroundAssetPath)
                    ? {t.backgroundAssetPath!}
                    : <String>{},
                enabled: widget.enabled && widget.assetKeys.isNotEmpty,
                options: [
                  for (final key in widget.assetKeys)
                    AppChipOption(value: key, label: key),
                ],
                onChanged: (values) => widget.onChanged(
                  values.isEmpty
                      ? t.copyWith(clearBackgroundAsset: true)
                      : t.copyWith(backgroundAssetPath: values.first),
                ),
              ),
            ),
            if (t.backgroundAssetPath != null &&
                !widget.assetKeys.contains(t.backgroundAssetPath))
              AppText(PrintTemplateEditorKeys.assetKeyMissing),
            if (widget.assetKeys.isEmpty)
              AppText(PrintTemplateEditorKeys.noExistingAssets),
            AppButton(
              PrintTemplateEditorKeys.clearBackground,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: widget.enabled && t.backgroundAssetPath != null
                  ? () =>
                        widget.onChanged(t.copyWith(clearBackgroundAsset: true))
                  : null,
            ),
            AppButton(
              PrintTemplateEditorPropertyKeys.uploadAsset,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: !widget.enabled || widget.onUpload == null
                  ? null
                  : () async {
                      final path = await widget.onUpload!();
                      if (path != null && mounted) {
                        widget.onChanged(
                          widget.template.copyWith(backgroundAssetPath: path),
                        );
                      }
                    },
            ),
            FormSection(
              title: PrintTemplateEditorPropertyKeys.margins,
              children: [
                FormFieldRow(
                  children: [
                    _marginField(
                      _top,
                      PrintTemplateEditorPropertyKeys.top,
                      t,
                      (value) => PrintMargins(
                        topMm: value,
                        rightMm: t.margins.rightMm,
                        bottomMm: t.margins.bottomMm,
                        leftMm: t.margins.leftMm,
                      ),
                    ),
                    _marginField(
                      _right,
                      PrintTemplateEditorPropertyKeys.right,
                      t,
                      (value) => PrintMargins(
                        topMm: t.margins.topMm,
                        rightMm: value,
                        bottomMm: t.margins.bottomMm,
                        leftMm: t.margins.leftMm,
                      ),
                    ),
                    _marginField(
                      _bottom,
                      PrintTemplateEditorPropertyKeys.bottom,
                      t,
                      (value) => PrintMargins(
                        topMm: t.margins.topMm,
                        rightMm: t.margins.rightMm,
                        bottomMm: value,
                        leftMm: t.margins.leftMm,
                      ),
                    ),
                    _marginField(
                      _left,
                      PrintTemplateEditorPropertyKeys.left,
                      t,
                      (value) => PrintMargins(
                        topMm: t.margins.topMm,
                        rightMm: t.margins.rightMm,
                        bottomMm: t.margins.bottomMm,
                        leftMm: value,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (t.kind == PrintTemplateKind.sheet)
              PrintTemplateSheetSettingsPanel(
                template: t,
                enabled: widget.enabled,
                onChanged: widget.onChanged,
              ),
          ],
        ),
      ),
    );
  }

  Widget _numberField(
    TextEditingController controller,
    AppKey label,
    ValueChanged<double> update, {
    bool editable = true,
  }) => AppTextField(
    controller: controller,
    labelKey: label,
    enabled: widget.enabled && editable,
    fieldWidth: AppFieldWidth.small,
    keyboardType: TextInputType.number,
    inputFormatters: [PrintTemplateInputFormatters.decimal],
    textDirection: TextDirection.ltr,
    onChanged: (text) {
      if (double.tryParse(text) case final value?) update(value);
    },
  );

  Widget _marginField(
    TextEditingController controller,
    AppKey label,
    PrintTemplate t,
    PrintMargins Function(double) build,
  ) => _numberField(
    controller,
    label,
    (value) => widget.onChanged(t.copyWith(margins: build(value))),
  );
}
