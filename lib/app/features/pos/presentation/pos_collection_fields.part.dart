part of 'pos_collection_dialog.dart';

extension _CollectionFields on _CollectionState {
  Widget _debtSummary() => Wrap(
    spacing: context.ui.spacing.sm, runSpacing: context.ui.spacing.xs,
    children: [
      const AppText(_K.eligible),
      AppMoneyText(money: selected!.debt, currency: CurrencyDisplay(
        currencyId: selected!.id, decimalPlaces: selected!.decimals, label: selected!.code)),
    ],
  );

  Widget _fields() {
    final available = debt?.currencies ?? const <CollectionCurrency>[];
    final options = <int, String>{
      if (debt != null) debt!.customer.id: debt!.customer.name,
      for (final row in customers) row.id: row.name,
    };
    return FormSection(children: [
      const AppText(_K.explanation),
      CoreEntityPickerField<int>.fromSource(
        label: _K.customer.tr(context: context),
        isRequired: true,
        enabled: !busy,
        source: EntityPickerSource(
          options: [for (final row in options.entries) AppEntityOption(value: row.key, label: row.value)],
          canQuickAdd: false,
          isLoading: searchBusy,
          loadError: searchFailed ? PosKeys.customersLoadFailed.tr(context: context) : null,
          onRetry: () => _search(search),
          hasMore: more,
          onLoadMore: () => _search(search, append: true),
          onSearchChanged: (value) => _search(value),
        ),
        selected: [if (customer != null) customer!],
        onChanged: (values) => _choose(values.firstOrNull),
      ),
      if (contextBusy) const AppText(_K.check),
      if (contextFailed) AppButton(PosKeys.retry, onPressed: () => _choose(customer)),
      if (debt != null && available.isEmpty) const AppText(_K.noDebt),
      if (available.isNotEmpty) FormFieldRow(children: [
        CoreEntityPickerField<int>.fromSource(
          label: PosKeys.currency.tr(context: context), isRequired: true, enabled: !busy,
          source: EntityPickerSource(options: [
            for (final choice in available) AppEntityOption(value: choice.id, label: choice.code),
          ], canQuickAdd: false),
          selected: [if (currency != null) currency!],
          onChanged: (values) => _updateUi(() => _selectCurrency(values.firstOrNull)),
        ),
        if (selected != null) CoreEntityPickerField<int>.fromSource(
          label: PosKeys.account.tr(context: context), isRequired: true, enabled: !busy,
          source: EntityPickerSource(options: [
            for (final choice in selected!.accounts) AppEntityOption(value: choice.id, label: choice.name),
          ], canQuickAdd: false),
          selected: [if (account != null) account!],
          onChanged: (values) => _updateUi(() => account = values.firstOrNull),
        ),
      ]),
      if (selected != null && selected!.accounts.isEmpty) const AppText(_K.noAccount),
      if (selected != null && selected!.accounts.isNotEmpty) AppMoneyInput.amount(
        controller: amount, amountLabel: PosKeys.amount,
        enabled: !busy, onAmountChanged: (_) => _updateUi(() {}),
        validator: (_) => entered == null ? _K.invalidAmount.tr(context: context) : null,
      ),
      if (selected != null && amount.text.isNotEmpty && entered == null) const AppText(_K.invalidAmount),
    ]);
  }
}
