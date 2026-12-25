part of 'exchange_rate_editor_dialog.dart';

abstract class _ExchangeRateEditorDialogStateBase
    extends State<ExchangeRateEditorDialog> {
  late final CrudEditorFields _fields;
  int? _currency, _initialCurrency;
  DateTime? _date, _initialDate;
  TimeOfDay? _time, _initialTime;
  late ExchangeRateSource _source, _initialSource;
  bool _approved = false, _initialApproved = false;
  bool _bookEdited = false, _initialBookEdited = false;
  bool _defaultCurrencyApplied = false;
  String? _currencyError, _dateError, _permissionError, _quoteOrderError;

  TextEditingController get _buy => _fields['buy_quote'];
  TextEditingController get _book => _fields['book_quote'];
  TextEditingController get _sell => _fields['sell_quote'];
  TextEditingController get _note => _fields['note'];

  String _quote(TextEditingController field) =>
      FxRateInputFormatter.ungroup(field.text).trim();

  bool get _extraDirty =>
      _currency != _initialCurrency ||
      _date != _initialDate ||
      _time != _initialTime ||
      _source != _initialSource ||
      _approved != _initialApproved;

  bool get _canManage =>
      context.read<AccessCubit>().can(Permissions.fxRates.manage);
  bool get _canManual =>
      context.read<AccessCubit>().can(Permissions.fxRates.manual);
}

mixin _ExchangeRateEditorDialogLogic on _ExchangeRateEditorDialogStateBase {
  void _changed(CrudEditorScope scope) {
    setState(() {
      _currencyError = null;
      _dateError = null;
      _permissionError = null;
      _quoteOrderError = null;
    });
    scope
      ..clearFailure()
      ..changed();
  }

  /// Preselects the Syrian pound once the currencies arrive; the user's own
  /// choice (including clearing it) is never overridden afterwards.
  void _applyDefaultCurrency(CurrencyOptionsState state) {
    if (_defaultCurrencyApplied || state.options.isEmpty) return;
    _defaultCurrencyApplied = true;
    if (_currency != null) return;
    for (final option in state.options) {
      if (option.code == _defaultCurrencyCode &&
          option.isActive &&
          !option.isBase) {
        _currency = _initialCurrency = option.id;
        return;
      }
    }
  }

  /// A stored book value that differs from the midpoint was typed on purpose.
  bool _isCustomBook() {
    final book = Decimal.tryParse(_quote(_book));
    return book != null &&
        book !=
            ExchangeRateDraftValidator.bookMidpoint(
              _quote(_buy),
              _quote(_sell),
            );
  }

  void _updateBook(CrudEditorScope scope, {bool reset = false}) {
    if (reset) _bookEdited = false;
    if (!_bookEdited) {
      final midpoint = ExchangeRateDraftValidator.bookMidpoint(
        _quote(_buy),
        _quote(_sell),
      );
      _book.text = FxRateInputFormatter.group(midpoint?.toString() ?? '');
    }
    _changed(scope);
    // Say why there is no midpoint while typing, not only on save.
    final buy = Decimal.tryParse(_quote(_buy));
    final sell = Decimal.tryParse(_quote(_sell));
    // A shorter sell quote is most likely still being typed.
    final typedEnough =
        _quote(_sell).split('.').first.length >=
        _quote(_buy).split('.').first.length;
    if (buy != null && sell != null && typedEnough && buy > sell) {
      setState(
        () => _quoteOrderError = ExchangeRatesKeys.quoteOrder.tr(
          context: context,
        ),
      );
    }
  }

  String? _quoteError(String? value) {
    final required = AppValidator.validate(
      value,
      [ValidationRule.required],
      customKeys: {ValidationRule.required: ExchangeRatesKeys.required},
    );
    if (required != null) return required;
    final raw = FxRateInputFormatter.ungroup(value ?? '');
    return switch (ExchangeRateDraftValidator.rate(raw)) {
      null => null,
      ExchangeRateValidationIssue.precision =>
        ExchangeRatesKeys.ratePrecision.tr(context: context),
      ExchangeRateValidationIssue.tooLarge => ExchangeRatesKeys.rateTooLarge.tr(
        context: context,
      ),
      _ => ExchangeRatesKeys.positiveRate.tr(context: context),
    };
  }

  String? _noteError(String? value) => _source == ExchangeRateSource.manual
      ? AppValidator.validate(
          value,
          [ValidationRule.required],
          customKeys: {
            ValidationRule.required: ExchangeRatesKeys.manualNoteRequired,
          },
        )
      : null;

  List<AppEntityOption<ExchangeRateSource>> _sources(BuildContext context) => [
    if (_canManual)
      AppEntityOption(
        value: ExchangeRateSource.manual,
        label: ExchangeRatesKeys.manual.tr(context: context),
      ),
    if (_canManage) ...[
      AppEntityOption(
        value: ExchangeRateSource.system,
        label: ExchangeRatesKeys.system.tr(context: context),
      ),
      AppEntityOption(
        value: ExchangeRateSource.bank,
        label: ExchangeRatesKeys.bank.tr(context: context),
      ),
      AppEntityOption(
        value: ExchangeRateSource.market,
        label: ExchangeRatesKeys.market.tr(context: context),
      ),
    ],
  ];

  Future<void> _save() async {
    if (_currency == null) {
      setState(
        () => _currencyError = ExchangeRatesKeys.currencyRequired.tr(
          context: context,
        ),
      );
      return;
    }
    if (_date == null || _time == null) {
      setState(
        () => _dateError = ExchangeRatesKeys.dateInvalid.tr(context: context),
      );
      return;
    }
    final options = context.read<CurrencyOptionsCubit>().state;
    final baseOptions = options.options.where((item) => item.isBase).toList();
    final base = baseOptions.isEmpty ? null : baseOptions.first;
    final currency = options.byId(_currency);
    if (base == null ||
        currency == null ||
        !currency.isActive ||
        currency.isBase) {
      setState(
        () => _currencyError = ExchangeRatesKeys.activeCurrencies.tr(
          context: context,
        ),
      );
      return;
    }
    final canCreate = _source == ExchangeRateSource.manual
        ? _canManual
        : _canManage;
    if (!canCreate || (_approved && !_canManage)) {
      setState(
        () => _permissionError =
            (_source == ExchangeRateSource.manual
                    ? ExchangeRatesKeys.manualPermission
                    : ExchangeRatesKeys.managePermission)
                .tr(context: context),
      );
      return;
    }
    final buyIssue = ExchangeRateDraftValidator.rate(_quote(_buy));
    final bookIssue = ExchangeRateDraftValidator.rate(_quote(_book));
    final sellIssue = ExchangeRateDraftValidator.rate(_quote(_sell));
    if (buyIssue != null || bookIssue != null || sellIssue != null) return;
    final orderIssue = ExchangeRateDraftValidator.quoteOrder(
      buy: _quote(_buy),
      book: _quote(_book),
      sell: _quote(_sell),
    );
    if (orderIssue == ExchangeRateValidationIssue.quoteOrder) {
      setState(
        () => _quoteOrderError = ExchangeRatesKeys.quoteOrder.tr(
          context: context,
        ),
      );
      return;
    }
    if (ExchangeRateDraftValidator.note(
          source: _source.code,
          note: _note.text,
        ) !=
        null) {
      return;
    }

    final localAt = DateTime(
      _date!.year,
      _date!.month,
      _date!.day,
      _time!.hour,
      _time!.minute,
    );
    final timestamp = localAt.toUtc().toIso8601String();
    await context.read<ExchangeRateFormCubit>().save(
      ExchangeRateDraft(
        fromCurrencyId: base.id,
        toCurrencyId: currency.id,
        rate: _quote(_book),
        buyQuote: _quote(_buy),
        bookQuote: _quote(_book),
        sellQuote: _quote(_sell),
        rateDate: timestamp,
        source: _source.code,
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
        isApproved: _approved,
      ),
    );
  }

  void _resetFeature() {
    setState(() {
      _bookEdited = _initialBookEdited;
      _currency = _initialCurrency;
      _date = _initialDate;
      _time = _initialTime;
      _source = _initialSource;
      _approved = _initialApproved;
      _currencyError = null;
      _dateError = null;
      _permissionError = null;
      _quoteOrderError = null;
    });
  }

  VoidCallback? _clearFeature() {
    final oldBookEdited = _bookEdited;
    final oldCurrency = _currency;
    final oldDate = _date;
    final oldTime = _time;
    final oldSource = _source;
    final oldApproved = _approved;
    setState(() {
      _bookEdited = false;
      _currency = null;
      _date = null;
      _time = null;
      _source = _canManual
          ? ExchangeRateSource.manual
          : ExchangeRateSource.system;
      _approved = false;
      _currencyError = null;
      _dateError = null;
      _permissionError = null;
      _quoteOrderError = null;
    });
    return () => setState(() {
      _bookEdited = oldBookEdited;
      _currency = oldCurrency;
      _date = oldDate;
      _time = oldTime;
      _source = oldSource;
      _approved = oldApproved;
    });
  }
}
