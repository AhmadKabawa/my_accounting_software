part of 'purchase_invoice_form_cubit.dart';

mixin _PurchaseInvoiceRates on Cubit<PurchaseInvoiceFormState> {
  PurchaseInvoicesRepository get _invoices;
  AccessSnapshot? Function() get _readAccess;
  PurchaseInvoiceFormReady? get _ready;
  void change(PurchaseInvoiceForm Function(PurchaseInvoiceForm) edit);

  int _rateRequest = 0;

  Future<void> selectCurrency(PurchaseCurrencyOption currency) async {
    change(
      (form) => form.copyWith(
        currency: currency,
        exchangeRate: '',
        exchangeRateReason: '',
        rateSelection: () => null,
        rateSelectionEdited: false,
      ),
    );
    final latest = _ready;
    if (latest != null) {
      emit(
        latest.copyWith(
          manualRate: false,
          fxQuote: () => null,
          fxFailure: () => null,
          fxLoading: false,
        ),
      );
    }
    await _refreshRate();
  }

  void selectRate(FxRateSelection selection) {
    final current = _ready;
    if (current == null ||
        current.blocked ||
        current.saving ||
        current.fxLoading ||
        (current.fxQuote?.options == null && !current.missingApprovedRate))
      return;
    final manual = selection.side == FxRateSide.manual;
    if (!manual && current.fxQuote?.options == null) return;
    if (manual &&
        !PurchaseInvoiceAccess.can(
          _readAccess(),
          PurchaseInvoiceAccess.manualFxPermission,
        ))
      return;
    final amount = selection.amount;
    final reciprocal = amount != null && amount > Decimal.zero
        ? (Decimal.one / amount)
              .toDecimal(scaleOnInfinitePrecision: 18)
              .toString()
        : '';
    emit(
      current.copyWith(
        form: current.form.copyWith(
          exchangeRate: reciprocal,
          exchangeRateReason: manual ? current.form.exchangeRateReason : '',
          rateSelection: () => selection,
          rateSelectionEdited: true,
        ),
        dirty: true,
        manualRate: manual,
        messageKey: () => null,
      ),
    );
  }

  Future<void> reloadRate() =>
      _refreshRate(applyRate: !(_ready?.manualRate ?? false));

  Future<void> selectDate(DateTime date) async {
    final keepManual = _ready?.manualRate ?? false;
    change((form) {
      final terms = form.dueDate?.difference(form.invoiceDate).inDays;
      return form.copyWith(
        invoiceDate: date,
        exchangeRate: keepManual ? form.exchangeRate : '',
        exchangeRateReason: keepManual ? form.exchangeRateReason : '',
        rateSelection: () => keepManual ? form.rateSelection : null,
        rateSelectionEdited: keepManual && form.rateSelection != null,
        dueDate: () => terms == null
            ? null
            : DateTime(date.year, date.month, date.day + terms),
      );
    });
    await _refreshRate(applyRate: !keepManual);
  }

  Future<void> _refreshRate({bool applyRate = true}) async {
    final current = _ready;
    if (current == null) return;
    final request = ++_rateRequest;
    final from = current.form.currency;
    final to = current.baseCurrency;
    if (from == null || to == null) return;

    if (from.id == to.id) {
      emit(
        current.copyWith(
          form: applyRate
              ? current.form.copyWith(
                  exchangeRate: '1',
                  exchangeRateReason: '',
                  rateSelection: () => null,
                  rateSelectionEdited: false,
                )
              : current.form,
          fxQuote: () => null,
          fxFailure: () => null,
          fxLoading: false,
          manualRate: false,
          messageKey: () => null,
        ),
      );
      return;
    }

    emit(
      current.copyWith(
        form: applyRate
            ? current.form.copyWith(exchangeRate: '', exchangeRateReason: '')
            : current.form,
        fxQuote: () => null,
        fxFailure: () => null,
        fxLoading: true,
        manualRate: applyRate ? false : current.manualRate,
        messageKey: () => null,
      ),
    );
    final result = await _invoices.getLatestApprovedRate(
      fromCurrencyId: from.id,
      toCurrencyId: to.id,
      branchId: current.form.branchId,
      onDate: current.form.invoiceDate,
    );
    if (isClosed || request != _rateRequest) return;
    final latest = _ready;
    if (latest == null) return;
    result.fold(
      (failure) => emit(
        latest.copyWith(
          form: applyRate
              ? latest.form.copyWith(exchangeRate: '', exchangeRateReason: '')
              : latest.form,
          fxQuote: () => null,
          fxFailure: () => failure,
          fxLoading: false,
          manualRate: applyRate
              ? false
              : latest.manualRate ||
                    latest.form.exchangeRateReason.trim().isNotEmpty,
          messageKey: () => null,
        ),
      ),
      (quote) {
        final options = quote.options;
        if (options != null) {
          final form = latest.form;
          final existing = form.rateSelection;
          final previousRate = Decimal.tryParse(form.exchangeRate.trim());
          final selection = applyRate || previousRate == null
              ? options.approved(options.defaultSide)
              : existing != null
              ? form.rateSelectionEdited
                    ? options.typed(existing.text, existing.side)
                    : existing
              : _selectionForStoredRate(options, previousRate);
          final changed =
              applyRate || form.rateSelectionEdited || previousRate == null;
          final direct = selection.amount;
          final rate = direct != null && direct > Decimal.zero
              ? (Decimal.one / direct)
                    .toDecimal(scaleOnInfinitePrecision: 18)
                    .toString()
              : '';
          emit(
            latest.copyWith(
              form: form.copyWith(
                exchangeRate: changed ? rate : form.exchangeRate,
                exchangeRateReason:
                    changed && selection.side != FxRateSide.manual
                    ? ''
                    : form.exchangeRateReason,
                rateSelection: () => selection,
                rateSelectionEdited: changed,
              ),
              fxQuote: () => quote,
              fxLoading: false,
              manualRate: selection.side == FxRateSide.manual,
              messageKey: () => null,
            ),
          );
          return;
        }
        final savedRate = Decimal.tryParse(latest.form.exchangeRate.trim());
        final isManual =
            !applyRate &&
            (latest.form.exchangeRateReason.trim().isNotEmpty ||
                (savedRate != null && savedRate != quote.rate));
        emit(
          latest.copyWith(
            form: applyRate
                ? latest.form.copyWith(
                    exchangeRate: quote.rate.toString(),
                    exchangeRateReason: '',
                  )
                : latest.form,
            fxQuote: () => quote,
            fxLoading: false,
            manualRate: isManual,
            messageKey: () => null,
          ),
        );
      },
    );
  }

  FxRateSelection _selectionForStoredRate(FxRateOptions options, Decimal rate) {
    for (final side in [options.defaultSide, ...options.quotes.keys]) {
      final value = options.quotes[side]!;
      if ((Decimal.one / value)
              .toDecimal(scaleOnInfinitePrecision: 18)
              .round(scale: 8) ==
          rate.round(scale: 8)) {
        return options.approved(side);
      }
    }
    if (rate <= Decimal.zero) return options.approved(options.defaultSide);
    final direct = (Decimal.one / rate).toDecimal(scaleOnInfinitePrecision: 12);
    return FxRateSelection(FxRateSide.manual, formatFxRate(direct));
  }
}
