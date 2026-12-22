import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

class PrintTemplateKindFields extends StatelessWidget {
  const PrintTemplateKindFields({super.key, required this.template, required this.enabled, required this.onChanged});

  final PrintTemplate template;
  final bool enabled;
  final ValueChanged<PrintTemplate> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = template;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
            AppText(PrintTemplateKeys.kind),
            AppChipSelect<PrintTemplateKind>(
              multiple: false,
              selected: {t.kind},
              enabled: enabled,
              options: [
                AppChipOption(
                  value: PrintTemplateKind.label,
                  label: PrintTemplateKeys.label.tr(context: context),
                ),
                AppChipOption(
                  value: PrintTemplateKind.priceTag,
                  label: PrintTemplateKeys.priceTag.tr(context: context),
                ),
                AppChipOption(
                  value: PrintTemplateKind.sheet,
                  label: PrintTemplateKeys.sheet.tr(context: context),
                ),
              ],
              onChanged: (values) {
                if (values.isEmpty || values.first == t.kind) return;
                final kind = values.first;
                if (kind == PrintTemplateKind.sheet) {
                  onChanged(
                    t.copyWith(
                      kind: kind,
                      printerRole: PrinterRole.document,
                      widthMm: 210,
                      heightMm: 297,
                      sheet: const PrintSheetLayout(
                        columns: 3,
                        rows: 8,
                        cellWidthMm: 70,
                        cellHeightMm: 37,
                      ),
                    ),
                  );
                } else {
                  onChanged(
                    t.copyWith(
                      kind: kind,
                      printerRole: PrinterRole.label,
                      clearSheet: true,
                      widthMm: kind == PrintTemplateKind.priceTag ? 70 : 50,
                      heightMm: kind == PrintTemplateKind.priceTag ? 50 : 30,
                    ),
                  );
                }
              },
            ),
            AppText(PrintTemplateKeys.printer),
            AppChipSelect<PrinterRole>(
              multiple: false,
              selected: {t.printerRole},
              enabled: enabled && t.kind != PrintTemplateKind.sheet,
              options: [
                for (final role in PrinterRole.values)
                  AppChipOption(
                    value: role,
                    label: switch (role) {
                      PrinterRole.label => PrintTemplateKeys.label.tr(
                        context: context,
                      ),
                      PrinterRole.receipt => PrintTemplateKeys.receipt.tr(
                        context: context,
                      ),
                      PrinterRole.document => PrintTemplateKeys.document.tr(
                        context: context,
                      ),
                    },
                  ),
              ],
              onChanged: (values) {
                if (values.isNotEmpty) {
                  onChanged(t.copyWith(printerRole: values.first));
                }
              },
            ),

      ],
    );
  }
}
