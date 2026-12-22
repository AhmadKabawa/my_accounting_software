import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';

import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'localization/print_template_editor_keys.dart';
import 'editor/print_template_editor_panels.dart';
import 'editor/print_template_preview.dart';
import 'editor/print_template_structure_panel.dart';

class PrintTemplateEditorWorkspace extends StatelessWidget {
  const PrintTemplateEditorWorkspace({
    super.key,
    required this.template,
    required this.assetKeys,
    required this.selectedIndex,
    required this.enabled,
    required this.renderer,
    required this.onSelect,
    required this.onAdd,
    required this.onMove,
    required this.onDuplicate,
    required this.onRemove,
    required this.onChangeElement,
    this.onUpload,
  });

  final Future<String?> Function()? onUpload;
  final PrintTemplate template;
  final List<String> assetKeys;
  final int? selectedIndex;
  final bool enabled;
  final PrintTemplateRenderer renderer;
  final ValueChanged<int> onSelect;
  final ValueChanged<PrintTemplateElement> onAdd;
  final void Function(int from, int to) onMove;
  final ValueChanged<int> onDuplicate;
  final ValueChanged<int> onRemove;
  final ValueChanged<PrintTemplateElement> onChangeElement;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide =
          constraints.maxWidth >=
          AppComponentSize.detailContentWidth.of(context);
      final structure = PrintTemplateStructurePanel(
        elements: template.elements,
        assetKeys: assetKeys,
        selectedIndex: selectedIndex,
        onSelect: onSelect,
        onAdd: onAdd,
        onUpload: onUpload,
        onMove: onMove,
        onDuplicate: onDuplicate,
        onRemove: onRemove,
        enabled: enabled,
      );
      final preview = PrintTemplatePreview(
        template: template,
        renderer: renderer,
      );
      final properties = PrintTemplateEditorPanels(
        element: selectedIndex == null
            ? null
            : template.elements[selectedIndex!],
        assetKeys: assetKeys.toSet(),
        onChanged: onChangeElement,
        onUpload: onUpload,
        enabled: enabled,
      );
      if (wide) {
        return Row(
          key: const ValueKey('print-editor-wide-layout'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: structure),
            context.ui.spacing.gap(AppSpacing.md, axis: Axis.horizontal),
            Expanded(flex: 4, child: preview),
            context.ui.spacing.gap(AppSpacing.md, axis: Axis.horizontal),
            Expanded(flex: 3, child: properties),
          ],
        );
      }
      return AppTabs(
        key: const ValueKey('print-editor-stacked-layout'),
        sizeToActiveTab: true,
        tabs: [
          AppTab(label: PrintTemplateEditorKeys.elements, child: structure),
          AppTab(label: PrintTemplateKeys.preview, child: preview),
          AppTab(
            label: PrintTemplateEditorKeys.propertiesTab,
            child: properties,
          ),
        ],
      );
    },
  );
}
