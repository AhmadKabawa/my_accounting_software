import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_account_models.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_keys.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_list_controls.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_accounts_cubit.dart';

Widget _text(String? value) => value == null || value.isEmpty
    ? const AppText(CommonKeys.noValue)
    : AppText.raw(value);
Widget _branch(FinancialSource source) => source.branchId == null
    ? const AppText(FinancialAccountKeys.global)
    : _text(source.branch?.name);
Widget _status(FinancialAccount row) => AppBadge(
  label: row.active
      ? FinancialAccountKeys.active
      : FinancialAccountKeys.inactive,
  tone: row.active ? AppBadgeTone.success : AppBadgeTone.neutral,
);

Widget _balance(FinancialAccountRow row, FinancialAccountsCubit cubit) {
  final balance = row.balance;
  if (!cubit.access.seeBalances || balance == null) {
    return const AppText(CommonKeys.noValue);
  }
  return _money(balance.balance, balance.currencyCode);
}

List<DataTableColumn<FinancialAccountRow>> financialAccountColumns(
  FinancialAccountsCubit cubit,
) => [
  DataTableColumn<FinancialAccountRow>(
    labelKey: FinancialAccountKeys.name,
    sortKey: FinancialAccountSort.name.name,
    priority: DataTableColumnPriority.primary,
    cellBuilder: (_, row) => AppText.raw(row.account.draft.name),
  ),
  DataTableColumn<FinancialAccountRow>(
    labelKey: FinancialAccountKeys.type,
    sortKey: FinancialAccountSort.type.name,
    cellBuilder: (_, row) =>
        AppText(accountTypeKey(row.account.draft.source.type)),
  ),
  DataTableColumn<FinancialAccountRow>(
    labelKey: FinancialAccountKeys.currency,
    cellBuilder: (_, row) => _text(row.account.draft.source.currency?.code),
  ),
  DataTableColumn<FinancialAccountRow>(
    labelKey: FinancialAccountKeys.branch,
    cellBuilder: (_, row) => _branch(row.account.draft.source),
  ),
  DataTableColumn<FinancialAccountRow>(
    labelKey: FinancialAccountKeys.balance,
    cellBuilder: (_, row) => _balance(row, cubit),
  ),
  DataTableColumn<FinancialAccountRow>(
    labelKey: FinancialAccountKeys.glAccount,
    cellBuilder: (_, row) => row.account.draft.glAccountId == null
        ? const AppText(FinancialAccountKeys.missingGl)
        : _text(row.account.glAccount?.code),
  ),
  DataTableColumn<FinancialAccountRow>(
    labelKey: FinancialAccountKeys.status,
    cellBuilder: (_, row) => _status(row.account),
  ),
];

Widget financialAccountCard(
  FinancialAccountRow row,
  FinancialAccountsCubit cubit,
) {
  final account = row.account;
  final source = account.draft.source;
  final balance = row.balance;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText.raw(account.draft.name, type: AppTextType.titleMedium),
      AppText(accountTypeKey(source.type)),
      _text(source.name),
      _text(source.currency?.code),
      _branch(source),
      const AppText(FinancialAccountKeys.balance),
      _balance(row, cubit),
      if (cubit.access.seeBalances && balance != null) ...[
        const AppText(FinancialAccountKeys.totalIn),
        _money(balance.totalIn, balance.currencyCode),
        const AppText(FinancialAccountKeys.totalOut),
        _money(balance.totalOut, balance.currencyCode),
      ],
      if (account.draft.glAccountId == null)
        const AppText(FinancialAccountKeys.missingGl)
      else
        _text(account.glAccount?.name),
      _status(account),
    ],
  );
}

Widget _money(Money amount, String currency) => AppBatchedMoneyText(
  money: amount,
  currency: CurrencyDisplay(
    currencyId: amount.currencyId,
    label: currency,
    decimalPlaces: amount.amount.scale.clamp(0, MoneyRounding.maxDecimalPlaces),
  ),
);
