part of 'sales_units_control_panel.dart';

/// Responsive entry point for selected-row actions. The owning screen keeps
/// the selection; closing the panel never clears it.
class SalesUnitsSelectionBar extends StatefulWidget {
  const SalesUnitsSelectionBar({
    super.key,
    required this.controller,
    required this.onOpen,
  });

  final SalesUnitsViewController controller;
  final ValueChanged<SalesUnitsAction?> onOpen;

  @override
  State<SalesUnitsSelectionBar> createState() => _SalesUnitsSelectionBarState();
}

class _SalesUnitsSelectionBarState extends State<SalesUnitsSelectionBar> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onSelectionChanged);
  }

  @override
  void didUpdateWidget(covariant SalesUnitsSelectionBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onSelectionChanged);
      widget.controller.addListener(_onSelectionChanged);
    }
  }

  void _onSelectionChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.controller.state.selectedRowKeys.length;
    if (count == 0) return const SizedBox.shrink();
    return Row(
      children: [
        Expanded(
          child: AppText.raw(
            SalesUnitsPanelKeys.selectedCount.tr(
              context: context,
              namedArgs: {'count': count.toString()},
            ),
          ),
        ),
        AppButton(
          SalesUnitsPanelKeys.selectionActions,
          size: AppButtonSize.small,
          onPressed: () => widget.onOpen(null),
        ),
      ],
    );
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onSelectionChanged);
    super.dispose();
  }
}
