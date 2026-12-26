import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import '../domain/party_statement.dart';
import '../domain/statement_query.dart';
import 'statement_keys.dart';
import 'statement_list_cubit.dart';
import 'statement_totals.dart';
import 'statement_related.dart';

Widget statementDataSection(
  CrudDataContext<StatementMovement, StatementQuery, StatementListCubit> data,
) {
  final c = data.cubit.currency;
  final running = data.query.showRunning;
  return AppMoneyDisplayBatch(
    amounts: const [],
    kind: AppMoneyBatchKind.book,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CrudDataSection<StatementMovement, StatementQuery, StatementListCubit>(
          data: data,
          labels: const CrudLabels(edit: StatementKeys.title),
          icon: AppIcons.payment,
          emptyTitleKey: StatementKeys.empty,
          emptyDescriptionKey: StatementKeys.empty,
          noResultsTitleKey: StatementKeys.noResults,
          noResultsDescriptionKey: StatementKeys.clearFilters,
          columns: [
            DataTableColumn<StatementMovement>(
              labelKey: StatementKeys.date,
              sortKey: 'date',
              priority: DataTableColumnPriority.primary,
              cellBuilder: (_, r) =>
                  AppDateText(value: r.entry.date, dateOnly: true),
            ),
            DataTableColumn<StatementMovement>(
              labelKey: StatementKeys.type,
              cellBuilder: (_, r) =>
                  AppText(StatementKeys.entryType(r.entry.type)),
            ),
            DataTableColumn<StatementMovement>(
              labelKey: StatementKeys.document,
              cellBuilder: (_, r) => _document(r),
            ),
            DataTableColumn<StatementMovement>(
              labelKey: StatementKeys.debit,
              numeric: true,
              sortKey: 'amount',
              cellBuilder: (_, r) => statementAmount(r.entry.debit, c),
            ),
            DataTableColumn<StatementMovement>(
              labelKey: StatementKeys.credit,
              numeric: true,
              cellBuilder: (_, r) => statementAmount(r.entry.credit, c),
            ),
            if (running)
              DataTableColumn<StatementMovement>(
                labelKey: StatementKeys.running,
                numeric: true,
                cellBuilder: (_, r) =>
                    statementAmount(r.running, c, balance: true),
              ),
          ],
          onRowTap: (r) {
            final path = FinanceRoutes.statementSourcePath(
              data.cubit.access,
              r.entry.sourceType,
              r.entry.sourceId,
              r.entry.documentNumber,
            );
            if (path != null) data.context?.push(path);
          },
          cardBuilder: (_, r) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppDateText(value: r.entry.date, dateOnly: true),
              AppText(StatementKeys.entryType(r.entry.type)),
              _document(r),
              statementField(
                StatementKeys.debit,
                statementAmount(r.entry.debit, c),
              ),
              statementField(
                StatementKeys.credit,
                statementAmount(r.entry.credit, c),
              ),
              if (running)
                statementField(
                  StatementKeys.running,
                  statementAmount(r.running, c, balance: true),
                ),
            ],
          ),
        ),
        if (data.cubit.hasCurrentData) StatementRelated(cubit: data.cubit),
      ],
    ),
  );
}

Widget _document(StatementMovement row) => row.entry.documentNumber == null
    ? const AppText(CommonKeys.noValue)
    : AppText.raw(row.entry.documentNumber!);

Widget statementField(AppKey label, Widget value) => Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Expanded(child: AppText(label)),
    Expanded(child: value),
  ],
);
