import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';

import 'print_template_editor_field_catalog.dart';
import 'print_template_editor_labels.dart';

class PrintTemplateFieldPicker extends StatelessWidget {
  const PrintTemplateFieldPicker({
    super.key,
    required this.selected,
    required this.enabled,
    required this.onChanged,
    this.allowedIds,
  });

  final String selected;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final List<String>? allowedIds;

  @override
  Widget build(BuildContext context) => AppChipSelect<String>(
    multiple: false,
    searchable: true,
    selected: {selected},
    enabled: enabled,
    options: [
      for (final id in allowedIds ?? PrintTemplateEditorFieldCatalog.ids)
        if (id != printBrandLogoFieldId)
          AppChipOption(
            value: id,
            label: PrintTemplateEditorFieldCatalog.label(
              id,
            ).tr(context: context),
          ),
    ],
    onChanged: (values) {
      if (values.isNotEmpty) onChanged(values.first);
    },
  );
}

class PrintTemplateAlignmentPicker extends StatelessWidget {
  const PrintTemplateAlignmentPicker({
    super.key,
    required this.selected,
    required this.enabled,
    required this.onChanged,
  });

  final PrintTextAlignment selected;
  final bool enabled;
  final ValueChanged<PrintTextAlignment> onChanged;

  @override
  Widget build(BuildContext context) => AppChipSelect<PrintTextAlignment>(
    multiple: false,
    selected: {selected},
    enabled: enabled,
    options: [
      for (final alignment in PrintTextAlignment.values)
        AppChipOption(
          value: alignment,
          label: PrintTemplateEditorLabels.alignment(context, alignment),
        ),
    ],
    onChanged: (values) {
      if (values.isNotEmpty) onChanged(values.first);
    },
  );
}
