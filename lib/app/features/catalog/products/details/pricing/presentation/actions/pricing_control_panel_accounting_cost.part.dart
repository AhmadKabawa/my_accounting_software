part of 'pricing_control_panel_action.dart';

class _AccountingCostBody extends StatefulWidget {
  const _AccountingCostBody({required this.count, required this.currencyId, required this.onApply});
  final int count;
  final int? currencyId;
  final Future<void> Function(String amount, String reason)? onApply;

  @override
  State<_AccountingCostBody> createState() => _AccountingCostBodyState();
}

class _AccountingCostBodyState extends State<_AccountingCostBody> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final valid = (double.tryParse(_amount.text.trim()) ?? 0) > 0 && _reason.text.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.raw('${widget.count}'),
        AppTextField(controller: _amount, labelKey: ProductPricingKeys.editCost, onChanged: (_) => setState(() {})),
        AppTextField(controller: _reason, labelKey: ProductPricingKeys.marketCostReason, onChanged: (_) => setState(() {})),
        const AppText(SalesUnitsKeys.immediateSaveNotice),
        AppButton(SalesUnitsKeys.panelRun, isLoading: _busy, onPressed: valid && widget.currencyId != null && widget.onApply != null ? () async {
          setState(() => _busy = true);
          await widget.onApply!(_amount.text.trim(), _reason.text.trim());
          if (mounted) setState(() => _busy = false);
        } : null),
      ],
    );
  }

  @override
  void dispose() { _amount.dispose(); _reason.dispose(); super.dispose(); }
}
