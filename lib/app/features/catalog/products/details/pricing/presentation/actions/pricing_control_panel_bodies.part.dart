part of 'pricing_control_panel_action.dart';

List<({int id, String code})> _activeCurrencies(ProductPricingCubit cubit) => [
  for (final item in cubit.state.currenciesById.values)
    if (item.isActive) (id: item.id, code: item.code),
];

class _PriceBody extends StatefulWidget {
  const _PriceBody({
    required this.count,
    required this.currencies,
    required this.listCurrencyId,
    required this.onApply,
    this.initialAmount = '',
  });
  final int count;
  final List<({int id, String code})> currencies;
  final int listCurrencyId;
  final String initialAmount;
  final Future<void> Function(String amount, int currencyId)? onApply;

  @override
  State<_PriceBody> createState() => _PriceBodyState();
}

class _PriceBodyState extends State<_PriceBody> {
  late final _amount = TextEditingController(text: widget.initialAmount);
  bool _busy = false;
  int? _chosenCurrencyId;
  int get _currencyId => _chosenCurrencyId ?? widget.listCurrencyId;
  bool get _valid =>
      (Decimal.tryParse(_amount.text.trim()) ?? Decimal.zero) > Decimal.zero;

  @override
  void didUpdateWidget(covariant _PriceBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listCurrencyId != widget.listCurrencyId) {
      _chosenCurrencyId = null;
    }
  }

  void _apply() async {
    final apply = widget.onApply;
    if (apply == null || !_valid || _busy) return;
    setState(() => _busy = true);
    await apply(_amount.text.trim(), _currencyId);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => SalesUnitsPanelForm(
    footer: AppButton(
      SalesUnitsKeys.panelRun,
      size: AppButtonSize.small,
      isLoading: _busy,
      onPressed: widget.onApply != null && _valid ? _apply : null,
    ),
    children: [
      AppText.raw('${widget.count}'),
      if (widget.currencies.isNotEmpty)
        ProductPriceCurrencyField(
          currencies: widget.currencies,
          selectedId: _currencyId,
          enabled: !_busy,
          onChanged: (id) => setState(() => _chosenCurrencyId = id),
        ),
      AppTextField(
        density: AppDensity.compact,
        controller: _amount,
        labelKey: SalesUnitsKeys.panelAmount,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() {}),
        onSubmitted: _apply,
      ),
      const AppText(SalesUnitsKeys.immediateSaveNotice),
    ],
  );

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }
}

class _PercentageBody extends StatefulWidget {
  const _PercentageBody({
    required this.count,
    required this.listName,
    required this.onApply,
  });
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
    final value = Decimal.tryParse(_value.text.trim());
    return value != null &&
        value > Decimal.fromInt(-100) &&
        value <= Decimal.fromInt(1000);
  }

  Future<void> _apply() async {
    if (!_valid || widget.onApply == null || _busy) return;
    setState(() => _busy = true);
    await widget.onApply!(_value.text.trim());
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => SalesUnitsPanelForm(
    footer: AppButton(
      SalesUnitsKeys.panelRun,
      size: AppButtonSize.small,
      isLoading: _busy,
      onPressed: _valid && widget.onApply != null ? _apply : null,
    ),
    children: [
      AppText.raw(
        ProductPricingKeys.bulkPercentageImpact.tr(
          context: context,
          namedArgs: {
            'count': widget.count.toString(),
            'percentage': _value.text.isEmpty ? '0' : _value.text,
            'list': widget.listName,
          },
        ),
      ),
      AppTextField(
        density: AppDensity.compact,
        controller: _value,
        labelKey: ProductPricingKeys.percentagePrompt,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        onChanged: (_) => setState(() {}),
      ),
      const AppText(SalesUnitsKeys.immediateSaveNotice),
    ],
  );

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }
}

class _CopyFromListBody extends StatefulWidget {
  const _CopyFromListBody({
    required this.lists,
    required this.targetListId,
    required this.count,
    required this.onApply,
  });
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
    final sources = widget.lists
        .where((item) => item.id != widget.targetListId)
        .toList();
    final sourceName =
        sources.where((item) => item.id == _sourceId).firstOrNull?.name ?? '';
    final targetName =
        widget.lists
            .where((item) => item.id == widget.targetListId)
            .firstOrNull
            ?.name ??
        '';
    return SalesUnitsPanelForm(
      footer: AppButton(
        SalesUnitsKeys.panelRun,
        size: AppButtonSize.small,
        isLoading: _busy,
        onPressed: _sourceId == null || widget.onApply == null
            ? null
            : () async {
                setState(() => _busy = true);
                await widget.onApply!(_sourceId!);
                if (mounted) setState(() => _busy = false);
              },
      ),
      children: [
        ProductPriceListField(
          options: [
            for (final item in sources)
              AppEntityOption(value: item.id, label: item.name),
          ],
          selectedId: _sourceId,
          enabled: !_busy,
          onChanged: (id) => setState(() => _sourceId = id),
        ),
        AppText.raw(
          SalesUnitsPanelKeys.copyPriceImpact.tr(
            context: context,
            namedArgs: {
              'count': widget.count.toString(),
              'source': sourceName,
              'target': targetName,
            },
          ),
        ),
        const AppText(SalesUnitsKeys.immediateSaveNotice),
      ],
    );
  }
}

class _ClearAutomaticBody extends StatefulWidget {
  const _ClearAutomaticBody({
    required this.count,
    required this.listName,
    required this.onApply,
  });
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
  Widget build(BuildContext context) => SalesUnitsPanelForm(
    footer: Wrap(
      spacing: context.ui.spacing.sm,
      children: [
        if (_reviewing)
          AppButton(
            SalesUnitsPanelKeys.back,
            size: AppButtonSize.small,
            onPressed: _busy ? null : () => setState(() => _reviewing = false),
          ),
        AppButton(
          SalesUnitsKeys.panelRun,
          size: AppButtonSize.small,
          isLoading: _busy,
          onPressed: widget.onApply == null
              ? null
              : () async {
                  if (!_reviewing) {
                    setState(() => _reviewing = true);
                    return;
                  }
                  setState(() => _busy = true);
                  await widget.onApply!();
                  if (mounted)
                    setState(() {
                      _busy = false;
                      _reviewing = false;
                    });
                },
        ),
      ],
    ),
    children: [
      AppText.raw(
        ProductPricingKeys.clearAutomaticImpact.tr(
          context: context,
          namedArgs: {
            'count': widget.count.toString(),
            'list': widget.listName,
          },
        ),
      ),
      const AppText(SalesUnitsKeys.immediateSaveNotice),
    ],
  );
}
