import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import '../domain/adjustment_query.dart';
import '../domain/balance_adjustment.dart';
import 'adjustments_cubit.dart';
import 'adjustment_keys.dart';
import 'adjustment_money.dart';
import 'adjustment_editor.dart';

Widget adjustmentsDataSection(
  CrudDataContext<BalanceAdjustment, AdjustmentQuery, AdjustmentsCubit> data,
) => AppMoneyDisplayBatch(
  kind: AppMoneyBatchKind.book,
  amounts: [
    for (final r in data.rows)
      if (r.draft) r.amount,
  ],
  child: CrudDataSection<BalanceAdjustment, AdjustmentQuery, AdjustmentsCubit>(
    data: data,
    labels: const CrudLabels(edit: AdjustmentKeys.edit),
    icon: AppIcons.payment,
    emptyTitleKey: AdjustmentKeys.empty,
    emptyDescriptionKey: AdjustmentKeys.empty,
    noResultsTitleKey: AdjustmentKeys.noResults,
    noResultsDescriptionKey: AdjustmentKeys.clearFilters,
    columns: [
      DataTableColumn<BalanceAdjustment>(
        labelKey: AdjustmentKeys.number,
        sortKey: 'number',
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, r) => adjustmentText(r.number),
      ),
      DataTableColumn<BalanceAdjustment>(
        labelKey: AdjustmentKeys.party,
        cellBuilder: (_, r) => adjustmentText(r.partyName),
      ),
      DataTableColumn<BalanceAdjustment>(
        labelKey: AdjustmentKeys.currency,
        cellBuilder: (_, r) => AppText.raw(r.currency.code),
      ),
      DataTableColumn<BalanceAdjustment>(
        labelKey: AdjustmentKeys.side,
        cellBuilder: (_, r) => AppText(AdjustmentKeys.sideKey(r.side)),
      ),
      DataTableColumn<BalanceAdjustment>(
        labelKey: AdjustmentKeys.amount,
        sortKey: 'amount',
        numeric: true,
        cellBuilder: (_, r) => adjustmentAmount(r),
      ),
      DataTableColumn<BalanceAdjustment>(
        labelKey: AdjustmentKeys.reason,
        cellBuilder: (_, r) => adjustmentText(r.reason),
      ),
      DataTableColumn<BalanceAdjustment>(
        labelKey: AdjustmentKeys.status,
        sortKey: 'status',
        cellBuilder: (_, r) => adjustmentStatus(r),
      ),
      DataTableColumn<BalanceAdjustment>(
        labelKey: AdjustmentKeys.date,
        sortKey: 'date',
        cellBuilder: (_, r) => AppDateText(value: r.date, dateOnly: true),
      ),
    ],
    cardBuilder: (_, r) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        adjustmentText(r.number),
        adjustmentText(r.partyName),
        AppText.raw(r.currency.code),
        AppText(AdjustmentKeys.sideKey(r.side)),
        adjustmentAmount(r),
        adjustmentText(r.reason),
        adjustmentStatus(r),
        AppDateText(value: r.date, dateOnly: true),
      ],
    ),
    onRowTap: (r) async {
      await data.context?.push(FinanceRoutes.adjustmentPath(r.id));
      if (!data.cubit.isClosed) await data.cubit.refresh();
    },
    extraRowActions: (context, r) => [
      if (r.draft && data.cubit.canWrite)
        AppRowAction(
          icon: AppIcons.edit,
          labelKey: AdjustmentKeys.edit,
          onPressed: () async {
            final changed = await showAdjustmentEditor(
              context,
              access: data.cubit.access,
              repository: data.cubit.repository,
              lookups: data.cubit.lookups,
              original: r,
            );
            if (changed == true && !data.cubit.isClosed)
              await data.cubit.refresh();
          },
        ),
    ],
  ),
);
