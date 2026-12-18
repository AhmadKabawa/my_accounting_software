import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/foundation/validation/app_validator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_editor/crud_editor.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_draft.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_list_query.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/validation/exchange_rate_draft_validator.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/exchange_rate_form_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/currency_picker_field.dart';

class ExchangeRateEditorDialog extends StatefulWidget {
  const ExchangeRateEditorDialog({
    super.key,
    this.seed,
    this.duplicate = false,
  });
  final ExchangeRate? seed;
  final bool duplicate;
  @override
  State<ExchangeRateEditorDialog> createState() =>
      _ExchangeRateEditorDialogState();
}

class _ExchangeRateEditorDialogState extends State<ExchangeRateEditorDialog> {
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

  @override
  void initState() {
    super.initState();
    final seed = widget.seed;
    final canManual = context.read<AccessCubit>().can(
      Permissions.fxRates.manual,
    );
    _from = seed?.fromCurrencyId;
    _to = seed?.toCurrencyId;
    _date = DateTime.now();
    _source = seed == null
        ? (canManual ? ExchangeRateSource.manual : ExchangeRateSource.system)
        : ExchangeRateSource.fromCode(seed.source);
    _approved = false;
    _initialFrom = _from;
    _initialTo = _to;
    _initialDate = _date;
    _initialSource = _source;
    _initialApproved = _approved;
    _fields = CrudEditorFields(
      initialValues: {'rate': seed?.rate ?? '', 'note': seed?.note ?? ''},
    );
  }

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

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

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<CurrencyOptionsCubit, CurrencyOptionsState>(
    builder: (context, _) =>
        CrudEditorDialog<
          ExchangeRateFormCubit,
          ExchangeRateFormStatus,
          ExchangeRateFormEffect
        >(
          cubit: context.read<ExchangeRateFormCubit>(),
          fields: _fields,
          mode: widget.duplicate
              ? CrudEditorMode.duplicate
              : CrudEditorMode.add,
          labels: const CrudEditorLabels(
            addTitle: ExchangeRatesKeys.addTitle,
            editTitle: ExchangeRatesKeys.addTitle,
            duplicateTitle: ExchangeRatesKeys.similarTitle,
            subtitle: ExchangeRatesKeys.title,
            save: ExchangeRatesKeys.add,
            cancel: CommonKeys.cancel,
          ),
          isSaving: (s) => s == ExchangeRateFormStatus.saving,
          outcome: (e) => switch (e) {
            ExchangeRateSavedEffect(:final id) => CrudEditorSuccess(id),
            ExchangeRateSaveFailedEffect(
              :final messageKey,
              :final fieldErrors,
            ) =>
              CrudEditorFailure(messageKey, fieldErrors: fieldErrors),
          },
          onSave: _save,
          extraDirty: _extraDirty,
          onReset: _resetFeature,
          onClearAll: _clearFeature,
          builder: (context, scope) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CurrencyPickerField(
                  labelKey: ExchangeRatesKeys.from,
                  value: _from,
                  errorText:
                      _fromError ??
                      scope
                          .fieldErrorFor('from_currency_id')
                          ?.tr(context: context),
                  onChanged: (v) {
                    setState(() => _from = v);
                    _changed(scope);
                  },
                ),
                CurrencyPickerField(
                  labelKey: ExchangeRatesKeys.to,
                  value: _to,
                  errorText:
                      _toError ??
                      scope
                          .fieldErrorFor('to_currency_id')
                          ?.tr(context: context),
                  onChanged: (v) {
                    setState(() => _to = v);
                    _changed(scope);
                  },
                ),
                AppTextField(
                  controller: _rate,
                  labelKey: ExchangeRatesKeys.rate,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textDirection: TextDirection.ltr,
                  validator: (v) =>
                      scope.fieldErrorFor('rate')?.tr(context: context) ??
                      _rateError(v),
                  onChanged: (_) => _changed(scope),
                ),
                AppDatePickerField(
                  label: ExchangeRatesKeys.date,
                  value: _date,
                  onChanged: (v) {
                    setState(() => _date = v);
                    _changed(scope);
                  },
                  errorText:
                      _dateError ??
                      scope.fieldErrorFor('rate_date')?.tr(context: context),
                  validator: (v) => v == null
                      ? ExchangeRatesKeys.dateInvalid.tr(context: context)
                      : null,
                ),
                CoreEntityPickerField<ExchangeRateSource>(
                  label: ExchangeRatesKeys.source.tr(context: context),
                  options: _sources(context),
                  selected: [_source],
                  onChanged: (v) {
                    if (v.isNotEmpty) {
                      setState(() => _source = v.first);
                      _changed(scope);
                    }
                  },
                ),
                AppTextField(
                  controller: _note,
                  labelKey: ExchangeRatesKeys.note,
                  maxLines: 2,
                  validator: _noteError,
                  onChanged: (_) => _changed(scope),
                ),
                if (_permissionError != null) AppText.raw(_permissionError!),
                AppSwitch(
                  value: _approved,
                  labelKey: _approved
                      ? ExchangeRatesKeys.approved
                      : ExchangeRatesKeys.pending,
                  onChanged: _canManage
                      ? (v) {
                          setState(() => _approved = v);
                          _changed(scope);
                        }
                      : null,
                ),
              ],
            );
          },
        ),
  );
}
