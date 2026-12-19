part of 'exchange_rate_editor_dialog.dart';

extension _ExchangeRateEditorDialogForm on _ExchangeRateEditorDialogState {
  Widget _buildForm(
    BuildContext context,
    void Function(VoidCallback) updateState,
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
                    updateState(() => _from = v);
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
                    updateState(() => _to = v);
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
                    updateState(() => _date = v);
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
                      updateState(() => _source = v.first);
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
                          updateState(() => _approved = v);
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
