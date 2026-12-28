import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/money_transfer_keys.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_list_cubit.dart';

AppKey transferStatusKey(TransferStatus status) => switch (status) {
  TransferStatus.draft => MoneyTransferKeys.draft,
  TransferStatus.posted => MoneyTransferKeys.posted,
  TransferStatus.reversed => MoneyTransferKeys.reversed,
  TransferStatus.cancelled => MoneyTransferKeys.cancelled,
};

Widget transferText(String? value) => value == null || value.isEmpty
    ? const AppText(MoneyTransferKeys.unavailable) : AppText.raw(value);

Widget transferAmount(TransferLeg leg) {
  final account = leg.account;
  final money = leg.money;
  if (account == null || money == null) return Column(children: [
    AppText.raw(leg.amount.toString()), const AppText(MoneyTransferKeys.unavailable),
  ]);
  return AppBatchedMoneyText.resolved(money: money, currency: transferCurrency(account), keepNative: true);
}

CurrencyDisplay transferCurrency(TransferAccount account) => CurrencyDisplay(
  currencyId: account.currencyId, decimalPlaces: account.decimalPlaces, label: account.currencyCode,
);

Widget transferStatus(MoneyTransfer row) => AppBadge(label: transferStatusKey(row.status),
    tone: row.status == TransferStatus.posted ? AppBadgeTone.success : AppBadgeTone.neutral);

Widget transferRows(CrudDataContext<MoneyTransfer, TransferQuery, TransferListCubit> data) =>
    CrudDataSection<MoneyTransfer, TransferQuery, TransferListCubit>(
      data: data, labels: const CrudLabels(edit: MoneyTransferKeys.detail), icon: AppIcons.stockTransfers,
      emptyTitleKey: MoneyTransferKeys.empty, emptyDescriptionKey: MoneyTransferKeys.description,
      noResultsTitleKey: MoneyTransferKeys.noResults, noResultsDescriptionKey: MoneyTransferKeys.noResultsDescription,
      columns: [
        DataTableColumn(labelKey: MoneyTransferKeys.date, sortKey: TransferSort.date.name,
          priority: DataTableColumnPriority.primary, cellBuilder: (context, row) => AppText.raw(DateOnly.format(context, row.date))),
        DataTableColumn(labelKey: MoneyTransferKeys.from, cellBuilder: (_, row) => transferText(row.from.account?.name)),
        DataTableColumn(labelKey: MoneyTransferKeys.to, cellBuilder: (_, row) => transferText(row.to.account?.name)),
        DataTableColumn(labelKey: MoneyTransferKeys.sent, sortKey: TransferSort.sent.name, cellBuilder: (_, row) => transferAmount(row.from)),
        DataTableColumn(labelKey: MoneyTransferKeys.received, cellBuilder: (_, row) => transferAmount(row.to)),
        DataTableColumn(labelKey: MoneyTransferKeys.status, cellBuilder: (_, row) => transferStatus(row)),
      ],
      cardBuilder: (context, row) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AppText.raw(DateOnly.format(context, row.date)), transferStatus(row),
        const AppText(MoneyTransferKeys.from), transferText(row.from.account?.name), transferAmount(row.from),
        const AppText(MoneyTransferKeys.to), transferText(row.to.account?.name), transferAmount(row.to),
      ]),
      onRowTap: (row) {
        if (data.context case final context?) openTransfer(context, data.cubit, row);
      },
      extraRowActions: (context, row) => [
        AppRowAction(icon: AppIcons.info, labelKey: MoneyTransferKeys.detail,
          onPressed: () => openTransfer(context, data.cubit, row)),
      ],
    );

Future<void> openTransfer(BuildContext context, TransferListCubit cubit, MoneyTransfer row) async {
  await context.pushNamed(FinanceRoutes.transferDetail.name, pathParameters: {'id': row.id.toString()});
  if (!cubit.isClosed) await cubit.refresh();
}

class TransferBreadcrumb extends StatelessWidget {
  const TransferBreadcrumb({super.key, this.id});
  final int? id;
  @override
  Widget build(BuildContext context) => AppBreadcrumb(items: [
    AppBreadcrumbItem(label: NavKeys.finance, onTap: () => context.go(FinanceRoutes.overview.path)),
    AppBreadcrumbItem(label: MoneyTransferKeys.title,
      onTap: id == null ? null : () => context.go(FinanceRoutes.transfers.path)),
    if (id != null) AppBreadcrumbItem.text(label: id.toString()),
  ]);
}
