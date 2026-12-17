part of 'pricing_control_panel_action.dart';

class _PriceBody extends StatefulWidget {
  const _PriceBody({required this.count, required this.onApply});
  final int count;
  final Future<void> Function(String amount)? onApply;

  @override
  State<_PriceBody> createState() => _PriceBodyState();
}

class _PriceBodyState extends State<_PriceBody> {
  late final _amount = TextEditingController(text: widget.initialAmount);
  bool _busy = false;
  bool get _valid => (double.tryParse(_amount.text.trim()) ?? 0) > 0;

  Future<void> _apply() async {
    final apply = widget.onApply;
    if (apply == null || !_valid || _busy) return;
    setState(() => _busy = true);
    await apply(_amount.text.trim());
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText.raw('${widget.count}'),
      AppTextField(
        controller: _amount,
        labelKey: SalesUnitsKeys.panelAmount,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _apply(),
      ),
      const AppText(SalesUnitsKeys.draftSaveNotice),
      AppButton(SalesUnitsKeys.panelRun, isLoading: _busy, onPressed: widget.onApply != null && _valid ? _apply : null),
    ],
  );

  @override
  void dispose() { _amount.dispose(); super.dispose(); }
}

class _PercentageBody extends StatefulWidget {
  const _PercentageBody({required this.count, required this.listName, required this.onApply});
  final int count;
  final String listName;
  final Future<void> Function(String value)? onApply;

  @override
  State<_PercentageBody> createState() => _PercentageBodyState();
}

class _PercentageBodyState extends State<_PercentageBody> {
  final _value = TextEditingController();
  bool _busy = false;
  bool get _valid {
    final value = double.tryParse(_value.text.trim());
    return value != null && value > -100 && value <= 1000;
  }

  Future<void> _apply() async {
    if (!_valid || widget.onApply == null || _busy) return;
    setState(() => _busy = true);
    await widget.onApply!(_value.text.trim());
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText.raw(ProductPricingKeys.bulkPercentageImpact.tr(
        context: context,
        namedArgs: {'count': widget.count.toString(), 'percentage': _value.text.isEmpty ? '0' : _value.text, 'list': widget.listName},
      )),
      AppTextField(
        controller: _value,
        labelKey: ProductPricingKeys.percentagePrompt,
        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
        onChanged: (_) => setState(() {}),
      ),
      const AppText(SalesUnitsKeys.draftSaveNotice),
      AppButton(SalesUnitsKeys.panelRun, isLoading: _busy, onPressed: _valid && widget.onApply != null ? _apply : null),
    ],
  );

  @override
  void dispose() { _value.dispose(); super.dispose(); }
}

class _CopyFromListBody extends StatefulWidget {
  const _CopyFromListBody({required this.lists, required this.targetListId, required this.count, required this.onApply});
  final List<ProductPricingPriceList> lists;
  final int targetListId;
  final int count;
  final Future<void> Function(int sourceId)? onApply;

  @override
  State<_CopyFromListBody> createState() => _CopyFromListBodyState();
}

class _CopyFromListBodyState extends State<_CopyFromListBody> {
  int? _sourceId;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final sources = widget.lists.where((item) => item.id != widget.targetListId).toList();
    final sourceName = sources.where((item) => item.id == _sourceId).firstOrNull?.name ?? '';
    final targetName = widget.lists.where((item) => item.id == widget.targetListId).firstOrNull?.name ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppChipSelect<int>(
          searchable: true,
          multiple: false,
          options: [for (final item in sources) AppChipOption(value: item.id, label: item.name)],
          selected: _sourceId == null ? const {} : {_sourceId!},
          onChanged: (values) => setState(() => _sourceId = values.firstOrNull),
        ),
        AppText.raw(SalesUnitsPanelKeys.copyPriceImpact.tr(
          context: context,
          namedArgs: {'count': widget.count.toString(), 'source': sourceName, 'target': targetName},
        )),
        const AppText(SalesUnitsKeys.draftSaveNotice),
        AppButton(SalesUnitsKeys.panelRun, isLoading: _busy, onPressed: _sourceId == null || widget.onApply == null ? null : () async {
          setState(() => _busy = true);
          await widget.onApply!(_sourceId!);
          if (mounted) setState(() => _busy = false);
        }),
      ],
    );
  }
}

class _ClearAutomaticBody extends StatefulWidget {
  const _ClearAutomaticBody({required this.count, required this.listName, required this.onApply});
  final int count;
  final String listName;
  final Future<void> Function()? onApply;

  @override
  State<_ClearAutomaticBody> createState() => _ClearAutomaticBodyState();
}

class _ClearAutomaticBodyState extends State<_ClearAutomaticBody> {
  bool _reviewing = false;
  bool _busy = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText.raw(ProductPricingKeys.clearAutomaticImpact.tr(
        context: context,
        namedArgs: {'count': widget.count.toString(), 'list': widget.listName},
      )),
      const AppText(SalesUnitsKeys.immediateSaveNotice),
      if (_reviewing) ...[
        AppButton(SalesUnitsPanelKeys.back, onPressed: () => setState(() => _reviewing = false)),
        AppButton(SalesUnitsKeys.panelRun, isLoading: _busy, onPressed: widget.onApply == null ? null : () async {
          setState(() => _busy = true);
          await widget.onApply!();
          if (mounted) setState(() { _busy = false; _reviewing = false; });
        }),
      ] else
        AppButton(SalesUnitsKeys.panelRun, onPressed: widget.onApply == null ? null : () => setState(() => _reviewing = true)),
    ],
  );
}

class _MarketCostBody extends StatefulWidget {
  const _MarketCostBody({required this.count, required this.currencyId, required this.onApply});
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
    final valid = (double.tryParse(_amount.text.trim()) ?? 0) > 0 && _reason.text.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(ProductPricingKeys.marketCostDescription),
        AppText.raw(ProductPricingKeys.marketCostPreview.tr(
          context: context,
          namedArgs: {'count': widget.count.toString()},
        )),
        AppTextField(controller: _amount, labelKey: ProductPricingKeys.marketCostAmount, onChanged: (_) => setState(() {})),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(ProductPricingKeys.marketCostHistory),
        if (history.isEmpty) const AppText(ProductPricingKeys.marketCostNoHistory),
        for (final item in history)
          AppText.raw('${item.baseCost ?? item.inputAmount ?? ''} · ${item.createdAt ?? ''} · ${item.reason ?? ''}'),
        AppButton(
          ProductPricingKeys.marketCostHistory,
          isLoading: _loading,
          onPressed: widget.variantIds.length == 1 ? _load : null,
        ),
      ],
    );
  }
}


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
