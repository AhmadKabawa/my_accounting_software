part of 'pricing_control_panel_action.dart';

class _MarketCostBody extends StatefulWidget {
  const _MarketCostBody({
    required this.count,
    required this.currencyId,
    required this.onApply,
  });
  final int count;
  final int? currencyId;
  final Future<void> Function(String amount, String reason)? onApply;

  @override
  State<_MarketCostBody> createState() => _MarketCostBodyState();
}

class _MarketCostBodyState extends State<_MarketCostBody> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final valid =
        (Decimal.tryParse(_amount.text.trim()) ?? Decimal.zero) >
            Decimal.zero &&
        _reason.text.trim().isNotEmpty;
    return SalesUnitsPanelForm(
      footer: AppButton(
        SalesUnitsKeys.panelRun,
        size: AppButtonSize.small,
        isLoading: _busy,
        onPressed: valid && widget.currencyId != null && widget.onApply != null
            ? () async {
                setState(() => _busy = true);
                await widget.onApply!(_amount.text.trim(), _reason.text.trim());
                if (mounted) setState(() => _busy = false);
              }
            : null,
      ),
      children: [
        AppText(ProductPricingKeys.marketCostDescription),
        AppText.raw(
          ProductPricingKeys.marketCostPreview.tr(
            context: context,
            namedArgs: {'count': widget.count.toString()},
          ),
        ),
        AppTextField(
          density: AppDensity.compact,
          controller: _amount,
          labelKey: ProductPricingKeys.marketCostAmount,
          onChanged: (_) => setState(() {}),
        ),
        AppTextField(
          density: AppDensity.compact,
          controller: _reason,
          labelKey: ProductPricingKeys.marketCostReason,
          onChanged: (_) => setState(() {}),
        ),
        const AppText(SalesUnitsKeys.immediateSaveNotice),
      ],
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }
}

class _MarketCostHistoryBody extends StatefulWidget {
  const _MarketCostHistoryBody({required this.cubit, required this.variantIds});
  final ProductPricingCubit cubit;
  final List<int> variantIds;

  @override
  State<_MarketCostHistoryBody> createState() => _MarketCostHistoryBodyState();
}

class _MarketCostHistoryBodyState extends State<_MarketCostHistoryBody> {
  bool _loading = false;

  Future<void> _load() async {
    if (widget.variantIds.length != 1 || _loading) return;
    setState(() => _loading = true);
    await widget.cubit.loadVariantMarketCostHistory(widget.variantIds.single);
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final history = widget.cubit.state.marketCostHistory;
    return SalesUnitsPanelForm(
      footer: AppButton(
        ProductPricingKeys.marketCostHistory,
        size: AppButtonSize.small,
        isLoading: _loading,
        onPressed: widget.variantIds.length == 1 ? _load : null,
      ),
      children: [
        AppText(ProductPricingKeys.marketCostHistory),
        if (history.isEmpty)
          const AppText(ProductPricingKeys.marketCostNoHistory),
        for (final item in history)
          AppText.raw(
            '${item.baseCost ?? item.inputAmount ?? ''} · ${item.createdAt ?? ''} · ${item.reason ?? ''}',
          ),
      ],
    );
  }
}
