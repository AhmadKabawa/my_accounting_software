import 'package:accounting_software/app/core/foundation/formatters/fx_rate_input_formatter.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/foundation/validation/app_validator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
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

part 'exchange_rate_editor_dialog_logic.dart';

const _defaultCurrencyCode = 'SYP';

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

class _ExchangeRateEditorDialogState extends _ExchangeRateEditorDialogStateBase
    with _ExchangeRateEditorDialogLogic {
  bool _initialized = false;

  // Not initState: the default note is localized and needs the context.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final seed = widget.seed;
    final now = DateTime.now();
    final canManual = context.read<AccessCubit>().can(
      Permissions.fxRates.manual,
    );
    _currency = seed?.toCurrencyId;
    _defaultCurrencyApplied = seed != null;
    _date = DateTime(now.year, now.month, now.day);
    _time = TimeOfDay.fromDateTime(now);
    _source = seed == null
        ? (canManual ? ExchangeRateSource.manual : ExchangeRateSource.system)
        : ExchangeRateSource.fromCode(seed.source);
    if (_source == ExchangeRateSource.manual && !canManual) {
      _source = ExchangeRateSource.system;
    }
    _approved = false;
    _initialCurrency = _currency;
    _initialDate = _date;
    _initialTime = _time;
    _initialSource = _source;
    _initialApproved = _approved;
    final defaultNote = seed == null && _source == ExchangeRateSource.manual
        ? ExchangeRatesKeys.defaultNote.tr(context: context)
        : '';
    _fields = CrudEditorFields(
      initialValues: {
        'buy_quote': FxRateInputFormatter.group(seed?.buyQuote ?? ''),
        'sell_quote': FxRateInputFormatter.group(seed?.sellQuote ?? ''),
        'book_quote': FxRateInputFormatter.group(
          seed?.bookQuote ?? seed?.rate ?? '',
        ),
        'note': seed?.note ?? defaultNote,
      },
    );
    _initialBookEdited = _bookEdited = _isCustomBook();
  }

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

  Future<void> _pickTime(CrudEditorScope scope) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay.now(),
    );
    if (!mounted || selected == null) return;
    setState(() => _time = selected);
    _changed(scope);
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<CurrencyOptionsCubit, CurrencyOptionsState>(
    builder: (context, currencies) {
      _applyDefaultCurrency(currencies);
      return CrudEditorDialog<
        ExchangeRateFormCubit,
        ExchangeRateFormStatus,
        ExchangeRateFormEffect
      >(
        cubit: context.read<ExchangeRateFormCubit>(),
        fields: _fields,
        mode: widget.duplicate ? CrudEditorMode.duplicate : CrudEditorMode.add,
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
          ExchangeRateSaveFailedEffect(:final messageKey, :final fieldErrors) =>
            CrudEditorFailure(messageKey, fieldErrors: fieldErrors),
        },
        onSave: _save,
        extraDirty: _extraDirty,
        onReset: _resetFeature,
        onClearAll: _clearFeature,
        builder: (context, scope) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText(ExchangeRatesKeys.baseEquation),
            CurrencyPickerField(
              labelKey: ExchangeRatesKeys.currency,
              value: _currency,
              excludeBase: true,
              errorText:
                  _currencyError ??
                  scope.fieldErrorFor('to_currency_id')?.tr(context: context),
              onChanged: (value) {
                setState(() => _currency = value);
                _changed(scope);
              },
            ),
            AppTextField(
              controller: _buy,
              inputFormatters: const [FxRateInputFormatter()],
              labelKey: ExchangeRatesKeys.buyQuote,
              helperKey: ExchangeRatesKeys.buyQuoteHint,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) =>
                  scope.fieldErrorFor('buy_quote')?.tr(context: context) ??
                  _quoteError(value),
              onChanged: (_) => _updateBook(scope),
            ),
            AppTextField(
              controller: _sell,
              inputFormatters: const [FxRateInputFormatter()],
              labelKey: ExchangeRatesKeys.sellQuote,
              helperKey: ExchangeRatesKeys.sellQuoteHint,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) =>
                  scope.fieldErrorFor('sell_quote')?.tr(context: context) ??
                  _quoteError(value),
              onChanged: (_) => _updateBook(scope),
            ),
            AppTextField(
              controller: _book,
              inputFormatters: const [FxRateInputFormatter()],
              labelKey: ExchangeRatesKeys.bookQuote,
              helperKey: _bookEdited
                  ? null
                  : ExchangeRatesKeys.bookMidpointHint,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) =>
                  scope.fieldErrorFor('book_quote')?.tr(context: context) ??
                  _quoteError(value),
              onChanged: (value) {
                // Deleting the value hands the field back to the midpoint.
                setState(() => _bookEdited = value.isNotEmpty);
                _changed(scope);
              },
            ),
            if (_bookEdited)
              AppButton(
                ExchangeRatesKeys.resetBookMidpoint,
                variant: AppButtonVariant.text,
                onPressed: () => _updateBook(scope, reset: true),
              ),
            if (_quoteOrderError != null) AppText.raw(_quoteOrderError!),
            AppDatePickerField(
              label: ExchangeRatesKeys.date,
              value: _date,
              onChanged: (value) {
                setState(() => _date = value);
                _changed(scope);
              },
              errorText:
                  _dateError ??
                  scope.fieldErrorFor('rate_date')?.tr(context: context),
              validator: (value) => value == null
                  ? ExchangeRatesKeys.dateInvalid.tr(context: context)
                  : null,
            ),
            Row(
              children: [
                AppButton(
                  ExchangeRatesKeys.time,
                  onPressed: () => _pickTime(scope),
                ),
                context.ui.spacing.gap(AppSpacing.md, axis: Axis.horizontal),
                AppText.raw(_time?.format(context) ?? '--:--'),
              ],
            ),
            CoreEntityPickerField<ExchangeRateSource>(
              label: ExchangeRatesKeys.source.tr(context: context),
              options: _sources(context),
              selected: _canManage || _canManual ? [_source] : const [],
              enabled: _canManage || _canManual,
              clearable: false,
              onChanged: (values) {
                if (values.isNotEmpty) {
                  setState(() => _source = values.first);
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
                  ? (value) {
                      setState(() => _approved = value);
                      _changed(scope);
                    }
                  : null,
            ),
          ],
        ),
      );
    },
  );
}
