import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/product_print_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';

import '../localization/print_template_editor_property_keys.dart';
import 'print_template_editor_panels.dart';
import 'print_template_input_formatters.dart';

enum _CellKind { field, text, barcode, image, brandLogo }

class PrintTemplateRowPanel extends StatelessWidget {
  const PrintTemplateRowPanel({
    super.key,
    required this.row,
    required this.enabled,
    required this.assetKeys,
    required this.leftRatioController,
    required this.rightRatioController,
    required this.onChanged,
    this.onUpload,
  });

  final Future<String?> Function()? onUpload;
  final PrintTwoColumnRowElement row;
  final bool enabled;
  final Set<String> assetKeys;
  final TextEditingController leftRatioController;
  final TextEditingController rightRatioController;
  final ValueChanged<PrintTemplateElement> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    spacing: context.ui.spacing.md,
    children: [
      _cell(
        context,
        PrintTemplateEditorPropertyKeys.left,
        row.left,
        (left) => onChanged(
          PrintTwoColumnRowElement(
            left: left,
            right: row.right,
            leftRatio: row.leftRatio,
            rightRatio: row.rightRatio,
          ),
        ),
      ),
      _cell(
        context,
        PrintTemplateEditorPropertyKeys.right,
        row.right,
        (right) => onChanged(
          PrintTwoColumnRowElement(
            left: row.left,
            right: right,
            leftRatio: row.leftRatio,
            rightRatio: row.rightRatio,
          ),
        ),
      ),
      _ratio(
        leftRatioController,
        PrintTemplateEditorPropertyKeys.leftRatio,
        (ratio) => onChanged(
          PrintTwoColumnRowElement(
            left: row.left,
            right: row.right,
            leftRatio: ratio,
            rightRatio: row.rightRatio,
          ),
        ),
      ),
      _ratio(
        rightRatioController,
        PrintTemplateEditorPropertyKeys.rightRatio,
        (ratio) => onChanged(
          PrintTwoColumnRowElement(
            left: row.left,
            right: row.right,
            leftRatio: row.leftRatio,
            rightRatio: ratio,
          ),
        ),
      ),
    ],
  );

  Widget _cell(
    BuildContext context,
    AppKey label,
    PrintTemplateElement element,
    ValueChanged<PrintTemplateElement> change,
  ) {
    final current = switch (element) {
      PrintImageElement(source: PrintImageSource.brandLogo) =>
        _CellKind.brandLogo,
      PrintImageElement() => _CellKind.image,
      PrintBarcodeElement() => _CellKind.barcode,
      PrintStaticTextElement() => _CellKind.text,
      _ => _CellKind.field,
    };
    const labels = <_CellKind, AppKey>{
      _CellKind.field: PrintTemplateEditorPropertyKeys.field,
      _CellKind.text: PrintTemplateEditorPropertyKeys.staticText,
      _CellKind.barcode: PrintTemplateEditorPropertyKeys.barcode,
      _CellKind.image: PrintTemplateEditorPropertyKeys.image,
      _CellKind.brandLogo: ProductPrintKeys.brandLogo,
    };
    return AppCollapsible(
      header: AppText(label),
      child: Column(
        spacing: context.ui.spacing.md,
        children: [
          AppChipSelect<_CellKind>(
            multiple: false,
            selected: {current},
            enabled: enabled,
            options: [
              for (final kind in _CellKind.values)
                if (kind != _CellKind.image ||
                    assetKeys.isNotEmpty ||
                    current == kind)
                  AppChipOption(
                    value: kind,
                    label: labels[kind]!.tr(context: context),
                  ),
            ],
            onChanged: (values) {
              final next = values.firstOrNull;
              if (next == null || next == current) return;
              change(switch (next) {
                _CellKind.field => const PrintTextFieldElement(
                  fieldId: 'productName',
                ),
                _CellKind.text => PrintStaticTextElement(
                  labels[next]!.tr(context: context),
                ),
                _CellKind.barcode => const PrintBarcodeElement(
                  fieldId: 'barcode',
                  symbology: BarcodeSymbology.code128,
                ),
                _CellKind.brandLogo => const PrintImageElement.brandLogo(
                  heightMm: 10,
                ),
                _CellKind.image => PrintImageElement(
                  assetPath: assetKeys.first,
                  heightMm: 10,
                ),
              });
            },
          ),
          if (element is! PrintTwoColumnRowElement)
            PrintTemplateEditorPanels(
              element: element,
              enabled: enabled,
              assetKeys: assetKeys,
              onUpload: onUpload,
              onChanged: change,
            ),
        ],
      ),
    );
  }

  Widget _ratio(
    TextEditingController controller,
    AppKey label,
    ValueChanged<int> update,
  ) => AppTextField(
    controller: controller,
    labelKey: label,
    enabled: enabled,
    keyboardType: TextInputType.number,
    inputFormatters: [PrintTemplateInputFormatters.integer],
    onChanged: (value) {
      if (int.tryParse(value) case final ratio?) update(ratio);
    },
  );
}
