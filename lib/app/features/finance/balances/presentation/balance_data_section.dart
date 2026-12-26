import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/balances/domain/balance_models.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balance_keys.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/balances_cubit.dart';

Widget balanceDataSection(
  CrudDataContext<BalanceRow, BalanceQuery, BalancesCubit> data,
) {
  final account = data.query.tab == BalanceTab.accounts;
  final branchVisible = account || data.query.branchId != null;
  final incoming = account ? BalanceKeys.incoming : BalanceKeys.debit;
  final outgoing = account ? BalanceKeys.outgoing : BalanceKeys.credit;
  return AppMoneyDisplayBatch(
    amounts: [
      for (final row in data.rows) ...[?row.incoming, ?row.outgoing, ?row.net],
    ],
    kind: AppMoneyBatchKind.book,
    child: CrudDataSection<BalanceRow, BalanceQuery, BalancesCubit>(
      data: data,
      labels: const CrudLabels(edit: BalanceKeys.title),
      icon: AppIcons.payment,
      emptyTitleKey: BalanceKeys.empty,
      emptyDescriptionKey: BalanceKeys.emptyDescription,
      noResultsTitleKey: BalanceKeys.noResults,
      noResultsDescriptionKey: BalanceKeys.clearFilters,
      columns: [
        DataTableColumn<BalanceRow>(
          labelKey: BalanceKeys.name,
          sortKey: BalanceSort.name.name,
          priority: DataTableColumnPriority.primary,
          cellBuilder: (_, row) => _text(row.name),
        ),
        DataTableColumn<BalanceRow>(
          labelKey: BalanceKeys.type,
          cellBuilder: (_, row) => _type(row),
        ),
        DataTableColumn<BalanceRow>(
          labelKey: BalanceKeys.currency,
          sortKey: BalanceSort.currency.name,
          cellBuilder: (_, row) => _text(row.currencyCode),
        ),
        if (branchVisible)
          DataTableColumn<BalanceRow>(
            labelKey: BalanceKeys.branch,
            cellBuilder: (_, row) => _branch(data.cubit, row.branchId),
          ),
        DataTableColumn<BalanceRow>(
          labelKey: incoming,
          numeric: true,
          cellBuilder: (_, row) => _amount(row.incoming),
        ),
        DataTableColumn<BalanceRow>(
          labelKey: outgoing,
          numeric: true,
          cellBuilder: (_, row) => _amount(row.outgoing),
        ),
        DataTableColumn<BalanceRow>(
          labelKey: BalanceKeys.net,
          numeric: true,
          cellBuilder: (_, row) => _amount(row.net),
        ),
        DataTableColumn<BalanceRow>(
          labelKey: BalanceKeys.lastDate,
          cellBuilder: (_, row) =>
              AppDateText(value: row.lastDate, dateOnly: true),
        ),
        if (account)
          DataTableColumn<BalanceRow>(
            labelKey: BalanceKeys.status,
            cellBuilder: (_, row) => _status(row),
          ),
      ],
      extraRowActions: (context, row) => [
        if (!account &&
            !row.isAccount &&
            FinanceRoutes.canStatement(data.cubit.access))
          AppRowAction(
            icon: AppIcons.info,
            labelKey: FinanceRoutes.statementLabel,
            onPressed: () async {
              await context.push(
                FinanceRoutes.statementPath(row.id, currencyId: row.currencyId),
              );
              if (!data.cubit.isClosed) await data.cubit.refresh();
            },
          ),
        if (!account &&
            !row.isAccount &&
            FinanceRoutes.paymentBranch(
                  data.cubit.access,
                  branch: row.branchId,
                ) !=
                null)
          AppRowAction(
            icon: AppIcons.payment,
            labelKey: data.query.tab == BalanceTab.customers
                ? BalanceKeys.collectCustomer
                : BalanceKeys.paySupplier,
            onPressed: () async {
              await FinanceRoutes.launchPayment(
                context,
                customer: data.query.tab == BalanceTab.customers,
                branch: row.branchId,
                partyId: row.id,
              );
              if (!data.cubit.isClosed) await data.cubit.refresh();
            },
          ),
      ],
      cardBuilder: (_, row) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _text(row.name),
          _type(row),
          _field(BalanceKeys.currency, _text(row.currencyCode)),
          if (branchVisible)
            _field(BalanceKeys.branch, _branch(data.cubit, row.branchId)),
          _field(incoming, _amount(row.incoming)),
          _field(outgoing, _amount(row.outgoing)),
          _field(BalanceKeys.net, _amount(row.net)),
          _field(
            BalanceKeys.lastDate,
            AppDateText(value: row.lastDate, dateOnly: true),
          ),
          if (account) _status(row),
        ],
      ),
    ),
  );
}

Widget _field(AppKey key, Widget value) => Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Expanded(child: AppText(key, type: AppTextType.labelMedium)),
    Expanded(child: value),
  ],
);
Widget _text(String? value) => value == null || value.isEmpty
    ? const AppText(CommonKeys.noValue)
    : AppText.raw(value);
Widget _amount(Money? money) {
  if (money == null) return const AppText(CommonKeys.noValue);
  final exact = money.toPlainString();
  final point = exact.indexOf('.');
  final scale = point == -1 ? 0 : exact.length - point - 1;
  // Format at the exact source scale; never round the balance for display.
  return scale <= MoneyRounding.maxDecimalPlaces
      ? AppBatchedMoneyText(
          money: money,
          currency: CurrencyDisplay(
            currencyId: money.currencyId,
            decimalPlaces: scale,
          ),
          keepNative: true,
        )
      : AppText.raw(exact);
}

Widget _type(BalanceRow row) {
  final label = switch (row.type) {
    'PERSON' => BalanceKeys.person,
    'COMPANY' => BalanceKeys.company,
    'CASH' => BalanceKeys.cash,
    'BANK' => BalanceKeys.bank,
    _ => null,
  };
  return label == null ? _text(row.type) : AppText(label);
}

Widget _branch(BalancesCubit cubit, int? id) {
  if (id == null) return const AppText(BalanceKeys.general);
  if (id == -1) return const AppText(BalanceKeys.anomaly);
  for (final branch in cubit.scope.branches) {
    if (branch.id == id) return AppText.raw(branch.name);
  }
  return const AppText(CommonKeys.noValue);
}

Widget _status(BalanceRow row) => row.active == null
    ? const AppText(CommonKeys.noValue)
    : AppBadge(
        label: row.active! ? BalanceKeys.active : BalanceKeys.inactive,
        tone: row.active! ? AppBadgeTone.success : AppBadgeTone.neutral,
      );
