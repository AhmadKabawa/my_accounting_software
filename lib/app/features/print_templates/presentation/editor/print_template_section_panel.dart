import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';

import '../localization/print_template_editor_property_keys.dart';
import 'print_template_editor_panels.dart';
import 'print_template_structure_panel.dart';

class PrintTemplateSectionPanel extends StatefulWidget {
  const PrintTemplateSectionPanel({
    super.key,
    required this.section,
    required this.enabled,
    required this.assetKeys,
    required this.titleController,
    required this.onChanged,
    this.onUpload,
  });

  final PrintSectionElement section;
  final bool enabled;
  final Set<String> assetKeys;
  final TextEditingController titleController;
  final ValueChanged<PrintTemplateElement> onChanged;
  final Future<String?> Function()? onUpload;

  @override
  State<PrintTemplateSectionPanel> createState() =>
      _PrintTemplateSectionPanelState();
}

class _PrintTemplateSectionPanelState extends State<PrintTemplateSectionPanel> {
  int? _selected;

  void _change(List<PrintTemplateElement> children, int? index) {
    setState(() => _selected = index);
    widget.onChanged(
      PrintSectionElement(title: widget.section.title, children: children),
    );
  }

  @override
  Widget build(BuildContext context) {
    final children = widget.section.children;
    final index = _selected;
    final selected = index != null && index < children.length ? index : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.md,
      children: [
        AppTextField(
          controller: widget.titleController,
          labelKey: PrintTemplateEditorPropertyKeys.sectionTitle,
          enabled: widget.enabled,
          onChanged: (title) => widget.onChanged(
            PrintSectionElement(title: title, children: children),
          ),
        ),
        PrintTemplateStructurePanel(
          elements: children,
          selectedIndex: selected,
          enabled: widget.enabled,
          assetKeys: widget.assetKeys.toList(),
          onUpload: widget.onUpload,
          showSection: false,
          onSelect: (next) => setState(() => _selected = next),
          onAdd: (element) {
            if (children.length < PrintTemplateLimits.maxElements) {
              _change([...children, element], children.length);
            }
          },
          onMove: (from, to) {
            final next = [...children];
            final moved = next.removeAt(from);
            next.insert(to, moved);
            _change(next, to);
          },
          onDuplicate: (child) {
            if (children.length < PrintTemplateLimits.maxElements) {
              _change(
                [...children]..insert(child + 1, children[child]),
                child + 1,
              );
            }
          },
          onRemove: (child) => _change([...children]..removeAt(child), null),
        ),
        if (selected != null)
          PrintTemplateEditorPanels(
            element: children[selected],
            enabled: widget.enabled,
            assetKeys: widget.assetKeys,
            onUpload: widget.onUpload,
            onChanged: (element) =>
                _change([...children]..[selected] = element, selected),
          ),
      ],
    );
  }
}
