part of 'pricing_control_panel_action.dart';

class _PricingControlPanelHost extends StatefulWidget {
  const _PricingControlPanelHost({
    required this.initialTargetListId,
    required this.builder,
  });

  final int? initialTargetListId;
  final Widget Function(
    BuildContext context,
    int? selectedId,
    ValueChanged<int?> onChanged,
  )
  builder;

  @override
  State<_PricingControlPanelHost> createState() =>
      _PricingControlPanelHostState();
}

class _PricingControlPanelHostState extends State<_PricingControlPanelHost> {
  late int? _selectedTargetListId = widget.initialTargetListId;

  @override
  void didUpdateWidget(covariant _PricingControlPanelHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTargetListId != widget.initialTargetListId) {
      _selectedTargetListId = widget.initialTargetListId;
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    _selectedTargetListId,
    (id) => setState(() => _selectedTargetListId = id),
  );
}
