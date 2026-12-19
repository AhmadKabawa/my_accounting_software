part of 'exchange_rate_editor_dialog.dart';

abstract class _ExchangeRateEditorDialogStateBase
    extends State<ExchangeRateEditorDialog> {
  late final CrudEditorFields _fields;
  int? _from, _to, _initialFrom, _initialTo;
  DateTime? _date, _initialDate;
  late ExchangeRateSource _source, _initialSource;
  bool _approved = false, _initialApproved = false;
  String? _fromError, _toError, _dateError, _permissionError;

  TextEditingController get _rate => _fields['rate'];
  TextEditingController get _note => _fields['note'];

  bool get _extraDirty =>
      _from != _initialFrom ||
      _to != _initialTo ||
      _date != _initialDate ||
      _source != _initialSource ||
      _approved != _initialApproved;

  bool get _canManage =>
      context.read<AccessCubit>().can(Permissions.fxRates.manage);
  bool get _canManual =>
      context.read<AccessCubit>().can(Permissions.fxRates.manual);
}

mixin _ExchangeRateEditorDialogLogic
    on _ExchangeRateEditorDialogStateBase {
  void _changed(CrudEditorScope scope) {
    setState(() {
      _fromError = null;
      _toError = null;
      _dateError = null;
      _permissionError = null;
    });
    scope
      ..clearFailure()
      ..changed();
  }

  String? _rateError(String? value) {
    final required = AppValidator.validate(
      value,
      [ValidationRule.required],
      customKeys: {ValidationRule.required: ExchangeRatesKeys.required},
    );
    if (required != null) return required;
    return switch (ExchangeRateDraftValidator.rate(value)) {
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

  String? _pairError(ExchangeRateValidationIssue? issue) => switch (issue) {
    ExchangeRateValidationIssue.fromRequired =>
      ExchangeRatesKeys.fromRequired.tr(context: context),
    ExchangeRateValidationIssue.toRequired => ExchangeRatesKeys.toRequired.tr(
      context: context,
    ),
    ExchangeRateValidationIssue.sameCurrencies =>
      ExchangeRatesKeys.differentCurrencies.tr(context: context),
    _ => null,
  };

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
    final pairIssue = ExchangeRateDraftValidator.pair(_from, _to);
    if (pairIssue != null) {
      final message = _pairError(pairIssue);
      setState(() {
        _fromError =
            pairIssue == ExchangeRateValidationIssue.fromRequired ||
                pairIssue == ExchangeRateValidationIssue.sameCurrencies
            ? message
            : null;
        _toError =
            pairIssue == ExchangeRateValidationIssue.toRequired ||
                pairIssue == ExchangeRateValidationIssue.sameCurrencies
            ? message
            : null;
      });
      return;
    }
    if (_date == null) {
      setState(
        () => _dateError = ExchangeRatesKeys.dateInvalid.tr(context: context),
      );
      return;
    }
    final options = context.read<CurrencyOptionsCubit>().state;
    final from = options.byId(_from), to = options.byId(_to);
    if (from == null || to == null || !from.isActive || !to.isActive) {
      setState(() {
        _fromError = ExchangeRatesKeys.activeCurrencies.tr(context: context);
        _toError = ExchangeRatesKeys.activeCurrencies.tr(context: context);
      });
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
    final rateIssue = ExchangeRateDraftValidator.rate(_rate.text);
    final noteIssue = ExchangeRateDraftValidator.note(
      source: _source.code,
      note: _note.text,
    );
    if (rateIssue != null || noteIssue != null) return;
    final rate = Decimal.parse(_rate.text.trim());
    final date = DateTime.utc(
      _date!.year,
      _date!.month,
      _date!.day,
    ).toIso8601String();
    await context.read<ExchangeRateFormCubit>().save(
      ExchangeRateDraft(
        fromCurrencyId: _from!,
        toCurrencyId: _to!,
        rate: rate.toString(),
        rateDate: date,
        source: _source.code,
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
        isApproved: _approved,
      ),
    );
  }

  void _resetFeature() {
    setState(() {
      _from = _initialFrom;
      _to = _initialTo;
      _date = _initialDate;
      _source = _initialSource;
      _approved = _initialApproved;
      _fromError = null;
      _toError = null;
      _dateError = null;
      _permissionError = null;
    });
  }

  VoidCallback? _clearFeature() {
    final oldFrom = _from,
        oldTo = _to,
        oldDate = _date,
        oldSource = _source,
        oldApproved = _approved;
    setState(() {
      _from = null;
      _to = null;
      _date = null;
      _source = _canManual
          ? ExchangeRateSource.manual
          : ExchangeRateSource.system;
      _approved = false;
      _fromError = null;
      _toError = null;
      _dateError = null;
      _permissionError = null;
    });
    return () => setState(() {
      _from = oldFrom;
      _to = oldTo;
      _date = oldDate;
      _source = oldSource;
      _approved = oldApproved;
    });
  }
}
