import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_host.dart';

enum SalesUnitsSidePanelMode { preview, rowEdit, bulkEdit, tasks, add }

/// Shared responsive host for preview, row edit and bulk edit panel slots.
class SalesUnitsSidePanelHost extends StatelessWidget {
  const SalesUnitsSidePanelHost({
    super.key,
    required this.content,
    this.mode,
    this.previewSlot,
    this.rowEditSlot,
    this.bulkEditSlot,
  });

  final Widget content;
  final SalesUnitsSidePanelMode? mode;
  final Widget? previewSlot;
  final Widget? rowEditSlot;
  final Widget? bulkEditSlot;

  Widget? get activeSlot => switch (mode) {
    SalesUnitsSidePanelMode.preview => previewSlot,
    SalesUnitsSidePanelMode.rowEdit => rowEditSlot,
    SalesUnitsSidePanelMode.bulkEdit ||
    SalesUnitsSidePanelMode.tasks ||
    SalesUnitsSidePanelMode.add => bulkEditSlot,
    null => null,
  };

  @override
  Widget build(BuildContext context) =>
      WorkPanelHost(content: content, panel: activeSlot);

  static Future<T?> showMobileSheet<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    bool isScrollControlled = true,
  }) => WorkPanelHost.showSheet<T>(
    context,
    builder: builder,
    isScrollControlled: isScrollControlled,
    allowDismiss: false,
  );
}
