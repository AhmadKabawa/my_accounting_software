import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';

enum SalesUnitsSidePanelMode { preview, rowEdit, bulkEdit }

/// Shared responsive host for preview, row edit and bulk edit panel slots.
class SalesUnitsSidePanelHost extends StatelessWidget {
  const SalesUnitsSidePanelHost({
    super.key,
    required this.content,
    this.mode,
    this.previewSlot,
    this.rowEditSlot,
    this.bulkEditSlot,
    this.panelWidth,
  });

  final Widget content;
  final SalesUnitsSidePanelMode? mode;
  final Widget? previewSlot;
  final Widget? rowEditSlot;
  final Widget? bulkEditSlot;
  final double? panelWidth;

  Widget? get activeSlot => switch (mode) {
        SalesUnitsSidePanelMode.preview => previewSlot,
        SalesUnitsSidePanelMode.rowEdit => rowEditSlot,
        SalesUnitsSidePanelMode.bulkEdit => bulkEditSlot,
        null => null,
      };

  @override
  Widget build(BuildContext context) {
    final panel = activeSlot;
    if (panel == null || !context.ui.screen.isDesktop) return content;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: content),
        SizedBox(width: context.ui.spacing.lg),
        SizedBox(
          width: panelWidth ??
              context.ui.size.width(
                AppComponentSize.detailsPanelWidth,
                mode: ResponsiveMode.adaptiveOnly,
              ),
          child: panel,
        ),
      ],
    );
  }

  static Future<T?> showMobileSheet<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    bool isScrollControlled = true,
  }) =>
      showModalBottomSheet<T>(
        context: context,
        isScrollControlled: isScrollControlled,
        useSafeArea: true,
        isDismissible: false,
        enableDrag: false,
        builder: builder,
      );
}
