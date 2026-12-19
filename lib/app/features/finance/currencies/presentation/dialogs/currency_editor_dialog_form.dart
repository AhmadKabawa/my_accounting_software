part of 'currency_editor_dialog.dart';

extension _CurrencyEditorDialogForm on _CurrencyEditorDialogState {
  Widget _buildForm(
    BuildContext context,
    void Function(VoidCallback) updateState,
  ) =>
      CrudEditorDialog<
        CurrencyFormCubit,
        CurrencyFormStatus,
        CurrencyFormEffect
      >(
        cubit: context.read<CurrencyFormCubit>(),
        fields: _fields,
        mode: widget.currency == null
            ? CrudEditorMode.add
            : CrudEditorMode.edit,
        labels: const CrudEditorLabels(
          addTitle: CurrenciesKeys.addTitle,
          editTitle: CurrenciesKeys.edit,
          duplicateTitle: CurrenciesKeys.addTitle,
          subtitle: CurrenciesKeys.title,
          save: CommonKeys.save,
          cancel: CommonKeys.cancel,
        ),
        isSaving: (s) => s == CurrencyFormStatus.saving,
        outcome: (e) => switch (e) {
          CurrencySavedEffect(:final id) => CrudEditorSuccess(id),
          CurrencySaveFailedEffect(:final messageKey, :final fieldErrors) =>
            CrudEditorFailure(messageKey, fieldErrors: fieldErrors),
        },
        onSave: _save,
        extraDirty: _extraDirty,
        onReset: () {
          updateState(() {
            _countryId = _initialCountry;
            _active = _initialActive;
            _method = _initialMethod;
          });
          if (_initialCountry != null)
            context.read<CountryPickerCubit>().loadById(_initialCountry!);
        },
        onClearAll: () {
          updateState(() {
            _countryId = null;
            _active = true;
            _method = MoneyRoundingMethod.halfUp;
          });
          return null;
        },
        builder: (context, scope) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: _code,
              labelKey: CurrenciesKeys.code,
              readOnly: widget.currency != null,
              textDirection: TextDirection.ltr,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                LengthLimitingTextInputFormatter(10),
                TextInputFormatter.withFunction(
                  (a, b) => b.copyWith(
                    text: b.text.toUpperCase(),
                    selection: b.selection,
                  ),
                ),
              ],
              validator: (v) {
                final standard = AppValidator.validate(
                  v,
                  [ValidationRule.required, ValidationRule.maxLength],
                  params: {ValidationRule.maxLength: 10},
                  customKeys: {
                    ValidationRule.required: CurrenciesKeys.required,
                    ValidationRule.maxLength: CurrenciesKeys.codeTooLong,
                  },
                );
                if (standard != null) return standard;
                if (CurrencyDraftValidator.codeCase(v) ==
                    CurrencyValidationIssue.invalidCodeCase)
                  return CurrenciesKeys.codeUppercase.tr(context: context);
                return scope.fieldErrorFor('code')?.tr(context: context);
              },
              onChanged: (_) => _changed(scope),
            ),
            AppTextField(
              controller: _name,
              labelKey: CurrenciesKeys.name,
              validator: (v) => AppValidator.validate(
                v,
                [ValidationRule.required, ValidationRule.maxLength],
                params: {ValidationRule.maxLength: 100},
                customKeys: {
                  ValidationRule.required: CurrenciesKeys.required,
                  ValidationRule.maxLength: CurrenciesKeys.nameTooLong,
                },
              ),
              onChanged: (_) => _changed(scope),
            ),
            AppTextField(
              controller: _symbol,
              labelKey: CurrenciesKeys.symbol,
              validator: (v) => AppValidator.validate(
                v,
                [ValidationRule.maxLength],
                params: {ValidationRule.maxLength: 10},
                customKeys: {
                  ValidationRule.maxLength: CurrenciesKeys.symbolTooLong,
                },
              ),
              onChanged: (_) => _changed(scope),
            ),
            CurrencyCountryPickerField(
              value: _countryId,
              errorText: scope
                  .fieldErrorFor('country_id')
                  ?.tr(context: context),
              onChanged: (v) => updateState(() => _countryId = v),
              onDirty: () => _changed(scope),
            ),
            AppTextField(
              controller: _places,
              labelKey: CurrenciesKeys.decimalPlaces,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(1),
              ],
              validator: _placesError,
              onChanged: (_) => _changed(scope),
            ),
            AppTextField(
              controller: _increment,
              labelKey: CurrenciesKeys.roundingIncrement,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textDirection: TextDirection.ltr,
              validator: _incrementError,
              onChanged: (_) => _changed(scope),
            ),
            AppText(CurrenciesKeys.roundingIncrementHelp),
            CoreEntityPickerField<MoneyRoundingMethod>(
              label: CurrenciesKeys.roundingMethod.tr(context: context),
              options: [
                AppEntityOption(
                  value: MoneyRoundingMethod.halfUp,
                  label: CurrenciesKeys.halfUp.tr(context: context),
                ),
                AppEntityOption(
                  value: MoneyRoundingMethod.up,
                  label: CurrenciesKeys.up.tr(context: context),
                ),
                AppEntityOption(
                  value: MoneyRoundingMethod.down,
                  label: CurrenciesKeys.down.tr(context: context),
                ),
              ],
              selected: [_method],
              onChanged: (v) {
                updateState(() => _method = v.first);
                _changed(scope);
              },
            ),
            if (widget.currency?.isBase == true) AppText(CurrenciesKeys.base),
            AppSwitch(
              value: _active,
              labelKey: _active
                  ? CurrenciesKeys.active
                  : CurrenciesKeys.inactive,
              onChanged: widget.currency?.isBase == true
                  ? null
                  : (v) {
                      updateState(() => _active = v);
                      _changed(scope);
                    },
            ),
            _preview(),
          ],
        ),
      );
  Widget _preview() {
    try {
      final p = int.parse(_places.text);
      final i = Decimal.parse(_increment.text);
      final r = MoneyRounding(
        decimalPlaces: p,
        roundingIncrement: i,
        method: _method,
      );
      final rounded = Money.parse(
        '123.456789',
        widget.currency?.id ?? 0,
      ).rounded(r).toPlainString();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(CurrenciesKeys.preview),
          AppText.raw(
            '${CurrenciesKeys.previewAmount.tr(context: context)} → $rounded ${widget.currency?.symbol ?? _code.text.toUpperCase()}',
          ),
        ],
      );
    } catch (_) {
      return AppText(CurrenciesKeys.roundingPreviewUnavailable);
    }
  }
}
