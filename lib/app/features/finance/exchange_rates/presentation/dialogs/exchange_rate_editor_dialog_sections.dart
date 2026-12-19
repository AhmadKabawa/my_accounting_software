// ignore_for_file: invalid_use_of_protected_member

part of 'exchange_rate_editor_dialog.dart';

extension _ExchangeRateEditorActions on _ExchangeRateEditorDialogState {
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

extension _ExchangeRateEditorBuilder on _ExchangeRateEditorDialogState {
  Widget _buildEditor(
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
