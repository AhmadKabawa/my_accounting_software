part of 'purchase_invoice_form_cubit.dart';

mixin _PurchaseInvoiceRates on Cubit<PurchaseInvoiceFormState> {
  PurchaseInvoicesRepository get _invoices;
  AccessSnapshot? Function() get _readAccess;
  PurchaseInvoiceFormReady? get _ready;
  void change(PurchaseInvoiceForm Function(PurchaseInvoiceForm) edit);

  int _rateRequest = 0;

  Future<void> selectCurrency(PurchaseCurrencyOption currency) async {
    change((form) => form.copyWith(
      currency: currency,
      exchangeRate: '',
      exchangeRateReason: '',
    ));
    final latest = _ready;
    if (latest != null) {
      emit(latest.copyWith(
        manualRate: false,
        fxQuote: () => null,
        fxLoading: false,
      ));
    }
    await _refreshRate();
  }

  /// Enables a controlled override against the current approved quote.
  Future<void> setManualRate(bool manual) async {
    final current = _ready;
    if (current == null ||
        current.blocked ||
        current.fxQuote == null ||
        current.isBaseCurrency ||
        !PurchaseInvoiceAccess.can(
          _readAccess(),
          PurchaseInvoiceAccess.manualFxPermission,
        )) {
      return;
    }
    emit(current.copyWith(manualRate: manual, messageKey: () => null));
    if (!manual) {
      final quote = current.fxQuote!;
      change((form) => form.copyWith(
        exchangeRate: quote.rate.toString(),
        exchangeRateReason: '',
      ));
    }
  }

  Future<void> selectDate(DateTime date) async {
    final keepManual = _ready?.manualRate ?? false;
    change((form) {
      final terms = form.dueDate?.difference(form.invoiceDate).inDays;
      return form.copyWith(
        invoiceDate: date,
        exchangeRate: keepManual ? form.exchangeRate : '',
        exchangeRateReason: keepManual ? form.exchangeRateReason : '',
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
                )
              : current.form,
          fxQuote: () => null,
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
            ? current.form.copyWith(
                exchangeRate: '',
                exchangeRateReason: '',
              )
            : current.form,
        fxQuote: () => null,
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
      (_) => emit(
        latest.copyWith(
          form: applyRate
              ? latest.form.copyWith(
                  exchangeRate: '',
                  exchangeRateReason: '',
                )
              : latest.form,
          fxQuote: () => null,
          fxLoading: false,
          manualRate: applyRate
              ? false
              : latest.form.exchangeRateReason.trim().isNotEmpty,
          messageKey: () => PurchaseEntryKeys.noRate,
        ),
      ),
      (quote) {
        final savedRate = Decimal.tryParse(latest.form.exchangeRate.trim());
        final isManual = !applyRate &&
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
}
