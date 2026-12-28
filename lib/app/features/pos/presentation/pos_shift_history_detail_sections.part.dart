part of 'pos_shift_history_detail_page.dart';

String? _documentPath(PosShiftDocument document, int branch) =>
    switch (document.type) {
      'SALE' => SalesRoutes.invoice(document.id),
      'RETURN' => SalesRoutes.postedReturn(document.id),
      'EXPENSE' => FinanceRoutes.expenseInBranch(document.id, branch),
      _ => null,
    };

AppPageSection _amounts(PosKeys title, List<PosShiftAmount> amounts) =>
    AppPageSection(
      titleKey: title,
      descriptionKey: title == PosKeys.shiftRefunds
          ? PosKeys.shiftRefundScope
          : null,
      children: [
        if (amounts.isEmpty) const AppText(PosKeys.noResults),
        for (final row in amounts)
          AppDetailFields(
            fields: [
              AppDetailField(
                row.method == null ? PosKeys.amount : posMethodKey(row.method),
                _money(row.money, row.currency),
              ),
            ],
          ),
      ],
    );

Widget _reconciliation(PosShiftReconciliation row) => AppDetailFields(
  fields: [
    AppDetailField(PosKeys.shiftDate, AppDateText(value: row.date)),
    AppDetailField(
      PosKeys.shiftStatus,
      AppBadge(
        label: row.reversal
            ? PosKeys.reverse
            : row.status == 'REVERSED'
            ? PosKeys.reversedStatus
            : PosKeys.reconcileHistory,
      ),
    ),
    AppDetailField(PosKeys.shiftCounted, _money(row.counted, row.currency)),
    AppDetailField(PosKeys.expected, _money(row.expected, row.currency)),
    AppDetailField(PosKeys.difference, _money(row.difference, row.currency)),
    if (row.reason case final reason?)
      AppDetailField(PosKeys.reason, AppText.raw(reason)),
  ],
);

Widget _liveLine(PosJson row) => AppDetailFields(
  fields: [
    AppDetailField(
      PosKeys.currency,
      AppText.raw(row['currency_code'] as String),
    ),
    AppDetailField(
      PosKeys.shiftPaymentMethod,
      AppText(posMethodKey(row['payment_method'])),
    ),
    for (final (key, field) in [
      (PosKeys.opening, 'opening'),
      (PosKeys.receipts, 'receipts'),
      (PosKeys.payouts, 'payouts'),
      (PosKeys.change, 'change_given'),
      (PosKeys.expected, 'expected'),
    ])
      AppDetailField(key, _liveMoney(row, field)),
  ],
);

Widget _liveMoney(PosJson row, String field) {
  final currency = row['currency_id'] as int;
  final amount = Money.parse(row[field] as String, currency);
  return _money(
    amount,
    CurrencyDisplay(
      currencyId: currency,
      decimalPlaces: amount.amount.scale,
      label: row['currency_code'] as String,
    ),
  );
}

Widget _money(Money money, CurrencyDisplay currency) =>
    AppBatchedMoneyText.resolved(money: money, currency: currency);
