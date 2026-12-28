part of '../expense_editor.dart';

extension _ExpenseEditorFields on _ExpenseEditorState {
  Widget _buildFields(
    BuildContext context,
    ExpenseSubmissionState state, {
    required bool authorized,
    required bool locking,
    required ExpenseKeys? reason,
  }) => FormSection(
    children: [
      if (reason != null) AppText(reason),
      FormFieldRow(
        children: [
          AppTextField(
            controller: _amount,
            labelKey: ExpenseKeys.amount,
            autofocus: widget.original == null && !locking,
            fieldWidth: AppFieldWidth.medium,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            enabled: !locking && !state.posted,
            textDirection: TextDirection.ltr,
            onChanged: (_) => _changed(),
            validator: (_) => _money == null
                ? ExpenseKeys.invalidAmount.tr(context: context)
                : null,
          ),
          if (submission.shift case final shift?)
            AppText.raw(
              ExpenseKeys.fixedAccount.tr(
                context: context,
                namedArgs: {'account': shift.account.name},
              ),
            )
          else
            _picker(
              ExpenseKeys.account,
              lookups.accounts.where((a) => a.active),
              _account,
              !locking && !state.posted,
              (id) {
                _updateFields(() {
                  _account = id;
                  _dirty = true;
                });
                _loadQuote();
              },
              subtitle: (a) => lookups.currency(a.currencyId)?.code,
              filters: [
                AppEntityFilter(
                  id: 'currency',
                  label: ExpenseKeys.currency.tr(context: context),
                  values: [
                    for (final currency in lookups.currencies)
                      if (lookups.accounts.any(
                        (a) => a.active && a.currencyId == currency.id,
                      ))
                        AppEntityFilterValue(
                          id: currency.id.toString(),
                          label: currency.code,
                          matches: (option) =>
                              (option.data as ExpenseOption).currencyId ==
                              currency.id,
                        ),
                  ],
                ),
              ],
            ),
        ],
      ),
      AppText.raw(
        '${ExpenseKeys.branch.tr(context: context)}: ${submission.shift?.branchName ?? submission.access.state.snapshot?.viewableBranches.where((b) => b.id == submission.branch).firstOrNull?.name ?? CommonKeys.noValue.tr(context: context)}',
      ),
      if (currency != null)
        AppText.raw(
          submission.shift?.currency.code ??
              lookups.currency(currency)?.code ??
              '',
        ),
      if (_quote != null && currency != _quote!.baseCurrencyId)
        AppFxRateField(
          baseLabel: lookups.currency(_quote!.baseCurrencyId)?.code ?? '',
          options: null,
          selection: null,
          reason: '',
          onChanged: (_) {},
          onReasonChanged: (_) {},
          canManual: false,
          enabled: false,
          legacyRate: FxRateSelection(FxRateSide.book, _quote!.quote),
        ),
      if (_loading) const AppText(ExpenseKeys.rate),
      if (_rateError)
        AppButton(
          CommonKeys.retry,
          variant: AppButtonVariant.outlined,
          onPressed: locking ? null : _loadQuote,
        ),
      if (_rateError) const AppText(ExpenseKeys.rateUnavailable),
      FormFieldRow(
        children: [
          _picker(
            ExpenseKeys.category,
            lookups.categories.where((a) => a.active),
            _category,
            !locking && !state.posted,
            _selectCategory,
          ),
          AppDatePickerField(
            label: ExpenseKeys.date,
            value: _date,
            fieldWidth: AppFieldWidth.medium,
            enabled: !locking && !state.posted,
            onChanged: (value) {
              if (value == null) return;
              _updateFields(() {
                _date = value;
                _dirty = true;
              });
              _loadQuote();
            },
          ),
        ],
      ),
      FormFieldRow(
        children: [
          if (_payee != null ||
              (_payeeKind != ExpensePayeeKind.none &&
                  (_payeeKind != null || _showLegacyPayee)))
            _picker(
              ExpenseKeys.payee,
              _eligiblePayees,
              _payee,
              !locking && !state.posted && _payeeKind != ExpensePayeeKind.none,
              (id) => _updateFields(() {
                _payee = id;
                _dirty = true;
              }),
            )
          else if (_payeeKind == null &&
              !state.posted &&
              _eligiblePayees.isNotEmpty)
            AppButton(
              ExpenseKeys.addOptionalPayee,
              variant: AppButtonVariant.outlined,
              onPressed: !locking
                  ? () => _updateFields(() => _showLegacyPayee = true)
                  : null,
            ),
          AppTextField(
            controller: _reference,
            labelKey: ExpenseKeys.reference,
            helperKey: ExpenseKeys.referenceHelp,
            fieldWidth: AppFieldWidth.medium,
            enabled: !locking && !state.posted,
            onChanged: (_) => _changed(),
            validator: (value) => (value?.length ?? 0) > 100
                ? ExpenseKeys.tooLong.tr(context: context)
                : null,
          ),
        ],
      ),
      FormFieldRow(
        children: [
          AppTextField(
            controller: _notes,
            labelKey: ExpenseKeys.notes,
            maxLines: 3,
            fieldWidth: AppFieldWidth.full,
            enabled: !locking && !state.posted,
            onChanged: (_) => _changed(),
          ),
        ],
      ),
      if (!state.busy && authorized)
        ExpenseReceiptField(
          receipts: widget.receipts,
          branch: submission.branch,
          value: _receiptUrl,
          onChanged: (path, url) {
            _updateFields(() {
              _receiptPath = path;
              _receiptUrl = url;
              _dirty = true;
            });
          },
          onBusy: (busy) {
            if (mounted) _updateFields(() => _imageBusy = busy);
          },
        ),
      if (state.failure != null) AppText(state.failure!),
      if (_receiptPath != null && !state.posted)
        const AppText(ExpenseKeys.attachAfterPost),
    ],
  );
  Widget _picker(
    ExpenseKeys label,
    Iterable<ExpenseOption> options,
    int? selected,
    bool enabled,
    ValueChanged<int?> onChanged, {
    String? Function(ExpenseOption)? subtitle,
    List<AppEntityFilter<int>>? filters,
  }) => CoreEntityPickerField<int>(
    label: label.tr(context: context),
    selected: selected == null ? const [] : [selected],
    enabled: enabled,
    fieldWidth: AppFieldWidth.medium,
    filters: filters,
    sorts: [
      AppEntitySort(
        id: 'name',
        label: label.tr(context: context),
        compare: (a, b) {
          final name = a.label.toLowerCase().compareTo(b.label.toLowerCase());
          return name == 0 ? a.value.compareTo(b.value) : name;
        },
      ),
    ],
    initialLocalSortId: 'name',
    options: [
      for (final item in options)
        AppEntityOption(
          value: item.id,
          label: item.name,
          subtitle: subtitle?.call(item),
          data: item,
        ),
    ],
    onChanged: (values) => onChanged(values.firstOrNull),
  );
}
