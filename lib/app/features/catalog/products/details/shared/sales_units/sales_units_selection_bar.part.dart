part of 'sales_units_control_panel.dart';

/// Responsive entry point for selected-row actions. The owning screen keeps
/// the selection; closing the panel never clears it.
class SalesUnitsSelectionBar extends StatefulWidget {
  const SalesUnitsSelectionBar({
    super.key,
    required this.controller,
    required this.onOpen,
    this.autoOpen = true,
  });

  final SalesUnitsViewController controller;
  final ValueChanged<SalesUnitsAction?> onOpen;
  final bool autoOpen;

  @override
  State<SalesUnitsSelectionBar> createState() => _SalesUnitsSelectionBarState();
}

class _SalesUnitsSelectionBarState extends State<SalesUnitsSelectionBar> {
  late int _previousCount = widget.controller.state.selectedRowKeys.length;
  bool _desktopOpenScheduled = false;
  bool _desktopOpenedForSelection = false;

  @override
  void initState() {
    super.initState();
    _desktopOpenedForSelection = !widget.autoOpen;
    widget.controller.addListener(_onSelectionChanged);
  }

  @override
  void didUpdateWidget(covariant SalesUnitsSelectionBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onSelectionChanged);
      _previousCount = widget.controller.state.selectedRowKeys.length;
      widget.controller.addListener(_onSelectionChanged);
    }
  }

  void _onSelectionChanged() {
    final count = widget.controller.state.selectedRowKeys.length;
    final shouldOpenDesktop = _previousCount == 0 && count > 0;
    if (count == 0) _desktopOpenedForSelection = false;
    _previousCount = count;
    if (mounted) setState(() {});
    if (shouldOpenDesktop) _scheduleDesktopOpen();
  }

  void _scheduleDesktopOpen() {
    if (_desktopOpenScheduled || !mounted || !widget.autoOpen) return;
    _desktopOpenScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _desktopOpenScheduled = false;
      if (!mounted ||
          !widget.autoOpen ||
          widget.controller.state.selectedRowKeys.isEmpty)
        return;
      if (context.ui.screen.isDesktop) {
        _desktopOpenedForSelection = true;
        widget.onOpen(null);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.controller.state.selectedRowKeys.length;
    if (count > 0 &&
        !_desktopOpenedForSelection &&
        context.ui.screen.isDesktop) {
      _scheduleDesktopOpen();
    }
    if (count == 0 || context.ui.screen.isDesktop) {
      return const SizedBox.shrink();
    }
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
