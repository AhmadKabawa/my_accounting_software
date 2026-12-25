part of 'purchase_form_header.dart';

class _PurchaseExchangeSection extends StatefulWidget {
  const _PurchaseExchangeSection({
    required this.state,
    required this.cubit,
    required this.access,
    required this.references,
    required this.onCurrency,
    required this.discount,
  });

  final PurchaseInvoiceFormReady state;
  final PurchaseInvoiceFormCubit cubit;
  final PurchaseInvoiceReferenceRepository references;
  final AccessSnapshot access;
  final ValueChanged<PurchaseCurrencyOption> onCurrency;
  final TextEditingController discount;

  @override
  State<_PurchaseExchangeSection> createState() => _PurchaseExchangeState();
}

class _PurchaseExchangeState extends State<_PurchaseExchangeSection> {
  late final _rate = TextEditingController(
    text: widget.state.form.exchangeRate,
  );
  late final _rateReason = TextEditingController(
    text: widget.state.form.exchangeRateReason,
  );

  @override
  void didUpdateWidget(_PurchaseExchangeSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The cubit refreshes the quote and clears its reason; other fields belong to the user.
    final rate = widget.state.form.exchangeRate;
    if (rate != oldWidget.state.form.exchangeRate && rate != _rate.text) {
      _rate.text = rate;
    }
    final reason = widget.state.form.exchangeRateReason;
    if (reason != oldWidget.state.form.exchangeRateReason &&
        reason != _rateReason.text) {
      _rateReason.text = reason;
    }
  }

  @override
  void dispose() {
    _rate.dispose();
    _rateReason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final form = widget.state.form;
    final cubit = widget.cubit;
    final enabled = !widget.state.saving && !widget.state.blocked;
    final canManualFx = PurchaseInvoiceAccess.can(
      widget.access,
      PurchaseInvoiceAccess.manualFxPermission,
    );
    final quote = widget.state.fxQuote;
    final enteredRate = Decimal.tryParse(form.exchangeRate.trim());
    final manualOverride = quote != null &&
        enteredRate != null &&
        enteredRate != quote.rate ||
        quote == null && form.exchangeRateReason.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.md,
      children: [
        FormFieldRow(
          children: [
            PurchaseRemotePicker(
              labelKey: PurchasingInvoiceKeys.currency,
              // Line costs are typed in this currency.
              enabled: enabled,
              selectedId: form.currency?.id,
              selectedName: form.currency?.code,
              load: (search, page, _) =>
                  widget.references.currencies(search: search, page: page),
              idOf: (item) => item.id,
              nameOf: (item) => item.code,
              onSelected: widget.onCurrency,
            ),
            AppTextField(
              controller: _rate,
              labelKey: PurchasingInvoiceKeys.exchangeRate,
              enabled:
                  enabled &&
                  canManualFx &&
                  widget.state.manualRate &&
                  !widget.state.fxLoading &&
                  quote != null &&
                  form.currency?.id != widget.state.baseCurrency?.id,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (value) =>
                  cubit.change((f) => f.copyWith(exchangeRate: value)),
            ),
            AppTextField(
              controller: widget.discount,
              labelKey: PurchaseEntryKeys.invoiceDiscount,
              enabled: enabled,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (value) =>
                  cubit.change((f) => f.copyWith(discount: value)),
            ),
          ],
        ),
        if (canManualFx &&
            quote != null &&
            form.currency?.id != widget.state.baseCurrency?.id)
          PurchaseRateMode(state: widget.state, cubit: cubit),
        if (quote?.isStale == true)
          const AppText(PurchaseEntryKeys.rateIsStale),
        if (manualOverride &&
            !canManualFx &&
            form.exchangeRateReason.trim().isEmpty)
          const AppText(PurchaseEntryKeys.savedRateNeedsReview),
        if (canManualFx &&
            (manualOverride || form.exchangeRateReason.trim().isNotEmpty))
          AppTextField(
            controller: _rateReason,
            labelKey: PurchaseEntryKeys.exchangeRateReason,
            enabled: enabled && quote != null && !widget.state.fxLoading,
            maxLines: 2,
            onChanged: (value) => cubit.change(
              (f) => f.copyWith(exchangeRateReason: value),
            ),
          ),
      ],
    );
  }
}
