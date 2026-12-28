import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/reports/domain/report_query.dart';
import 'package:accounting_software/app/features/reports/domain/report_row.dart';
import 'package:accounting_software/app/features/reports/presentation/localization/report_keys.dart';
import 'package:accounting_software/app/features/reports/presentation/reports_cubit.dart';

Widget reportDataSection(CrudDataContext<ReportRow, ReportQuery, ReportsCubit> data) {
  final valuation = data.query.isValuation;
  final profit = data.query.type == ReportType.profit;
  final columns = <DataTableColumn<ReportRow>>[
    DataTableColumn(
      labelKey: valuation ? ReportKeys.warehouse : ReportKeys.branch,
      sortKey: 'dimension', priority: DataTableColumnPriority.primary,
      cellBuilder: (_, row) => _text(row.dimension),
    ),
    if (valuation)
      DataTableColumn(labelKey: ReportKeys.branch, cellBuilder: (_, row) =>
        row.branchId == null ? const AppText(ReportKeys.central) : _text(row.branchName))
    else ...[
      DataTableColumn(labelKey: ReportKeys.day, cellBuilder: (_, row) =>
        _text(row.day?.toIso8601String().split('T').first)),
      DataTableColumn(labelKey: ReportKeys.cashier, cellBuilder: (_, row) => _cashier(row)),
    ],
    DataTableColumn(labelKey: ReportKeys.currency, sortKey: 'currency',
      cellBuilder: (_, row) => _text(row.currencyCode)),
    if (valuation)
      _amountColumn(ReportKeys.amount, (row) => row.valuation)
    else ...[
      _amountColumn(ReportKeys.gross, (row) => row.gross),
      _amountColumn(ReportKeys.refunds, (row) => row.refunds),
      _amountColumn(ReportKeys.net, (row) => row.net),
      if (profit) ...[
        _amountColumn(ReportKeys.cost, (row) => row.cost),
        _amountColumn(ReportKeys.profit, (row) => row.profit),
      ],
    ],
    DataTableColumn(labelKey: ReportKeys.missing, numeric: true,
      cellBuilder: (_, row) => AppText.raw(row.incomplete.toString())),
  ];
  return CrudDataSection<ReportRow, ReportQuery, ReportsCubit>(
    data: data, columns: columns,
    labels: const CrudLabels(edit: ReportKeys.title),
    icon: AppIcons.reports,
    emptyTitleKey: ReportKeys.empty, emptyDescriptionKey: ReportKeys.emptyDetail,
    noResultsTitleKey: ReportKeys.empty, noResultsDescriptionKey: ReportKeys.emptyDetail,
    cardBuilder: (context, row) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final column in columns)
          _field(column.labelKey, column.cellBuilder(context, row)),
      ],
    ),
  );
}

DataTableColumn<ReportRow> _amountColumn(AppKey label, Money? Function(ReportRow) value) =>
    DataTableColumn(labelKey: label, numeric: true, cellBuilder: (_, row) => _money(value(row), row.currencyCode));

Widget _cashier(ReportRow row) => row.cashierId == null
    ? const AppText(ReportKeys.unassigned)
    : _text(row.cashierName ?? row.cashierId);

Widget _text(String? value) => value == null || value.isEmpty
    ? const AppText(ReportKeys.unknown) : AppText.raw(value);

Widget _field(AppKey key, Widget value) => Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Expanded(child: AppText(key, type: AppTextType.labelMedium)),
    Expanded(child: value),
  ],
);

Widget _money(Money? money, String? currencyCode) {
  if (money == null) return const AppText(ReportKeys.unknown);
  final exact = money.toPlainString();
  final point = exact.indexOf('.');
  final scale = point < 0 ? 0 : exact.length - point - 1;
  final code = currencyCode ?? money.currencyId.toString();
  return AppText.raw(scale <= MoneyRounding.maxDecimalPlaces
    ? AmountFormatter.format(
        money,
        currency: CurrencyDisplay(
          currencyId: money.currencyId,
          decimalPlaces: scale,
          label: code,
        ),
      )
    : '$exact $code');
}
