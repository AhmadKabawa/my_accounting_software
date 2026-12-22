part of 'pricing_control_panel_action.dart';

class _AccountingCostBody extends StatefulWidget {
  const _AccountingCostBody({
    required this.count,
    required this.variantIds,
    required this.currency,
    required this.cubit,
  });

  final int count;
  final List<int> variantIds;
  final ProductPricingCurrency? currency;
  final ProductPricingCubit cubit;

  @override
  State<_AccountingCostBody> createState() => _AccountingCostBodyState();
}

class _AccountingCostBodyState extends State<_AccountingCostBody> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  List<ProductCostPreview>? _preview;
  bool _busy = false;

  Decimal get _totalQuantity {
    final rows = (_preview ?? const <ProductCostPreview>[]).where((row) {
      final quantity =
          ProductPricingFormatters.tryDecimal(row.quantityOnHand) ??
          Decimal.zero;
      return quantity.compareTo(Decimal.zero) > 0;
    });
    return rows.fold<Decimal>(
      Decimal.zero,
      (total, row) =>
          total +
          (ProductPricingFormatters.tryDecimal(row.quantityOnHand) ??
              Decimal.zero),
    );
  }

  Money get _totalDelta => Money.sum(
    widget.currency!.id,
    (_preview ?? const <ProductCostPreview>[])
        .where((row) {
          final quantity =
              ProductPricingFormatters.tryDecimal(row.quantityOnHand) ??
              Decimal.zero;
          return quantity.compareTo(Decimal.zero) > 0;
        })
        .map(
          (row) =>
              Money.fromRaw(row.valuationDelta ?? '0', widget.currency!.id),
        ),
  );

  Future<void> _previewImpact() async {
    final currency = widget.currency;
    if (currency == null) return;
    setState(() => _busy = true);
    final result = await widget.cubit.previewCostChange(
      widget.variantIds,
      _amount.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _preview = result;
      _busy = false;
    });
    if (result == null) {
      final failure = widget.cubit.state.failure;
      if (failure != null) {
        MessageViewWidgets.showMessage(
          context,
          messageKey: failure.messageKey,
          type: MessageType.error,
        );
      }
    }
  }

  Future<void> _confirm() async {
    final currency = widget.currency;
    if (currency == null) return;
    setState(() => _busy = true);
    await widget.cubit.setVariantsCost(
      widget.variantIds,
      _amount.text.trim(),
      currency.id,
      _reason.text.trim(),
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final valid =
        (Decimal.tryParse(_amount.text.trim()) ?? Decimal.zero) >
            Decimal.zero &&
        _reason.text.trim().isNotEmpty &&
        _reason.text.trim().runes.length <= 500;
    final currency = widget.currency;
    if (_preview != null && currency != null) {
      final delta = ProductPricingFormatters.formatLookupMoney(
        context,
        _totalDelta.amount.toString(),
        currency,
      );
      return SalesUnitsPanelForm(
        footer: Wrap(
          spacing: context.ui.spacing.sm,
          children: [
            AppButton(
              SalesUnitsPanelKeys.back,
              size: AppButtonSize.small,
              onPressed: _busy ? null : () => setState(() => _preview = null),
            ),
            AppButton(
              SalesUnitsKeys.panelRun,
              size: AppButtonSize.small,
              isLoading: _busy,
              onPressed: _busy ? null : _confirm,
            ),
          ],
        ),
        children: [
          const AppText(ProductPricingKeys.costPreviewTitle),
          AppText.raw('${_totalQuantity.toString()} · $delta'),
          const AppText(SalesUnitsKeys.immediateSaveNotice),
        ],
      );
    }
    return SalesUnitsPanelForm(
      footer: AppButton(
        ProductPricingKeys.costPreviewTitle,
        size: AppButtonSize.small,
        isLoading: _busy,
        onPressed: valid && widget.variantIds.isNotEmpty && currency != null
            ? _previewImpact
            : null,
      ),
      children: [
        AppText.raw('${widget.count}'),
        AppTextField(
          density: AppDensity.compact,
          controller: _amount,
          labelKey: ProductPricingKeys.editCost,
          onChanged: (_) => setState(() => _preview = null),
        ),
        AppTextField(
          density: AppDensity.compact,
          controller: _reason,
          labelKey: ProductPricingKeys.marketCostReason,
          onChanged: (_) => setState(() => _preview = null),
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
