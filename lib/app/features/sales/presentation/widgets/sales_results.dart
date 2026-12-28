import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/domain/sales_query.dart';
import 'package:accounting_software/app/features/sales/presentation/cubit/sales_list_cubit.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';
import 'sales_values.dart';

class SalesResults extends StatelessWidget {
  const SalesResults({
    super.key,
    required this.data,
    required this.returns,
    this.findingReturn = false,
  });

  final CrudDataContext<SalesHistoryRow, SalesQuery, SalesListCubit> data;
  final bool returns;
  final bool findingReturn;

  String _path(SalesHistoryRow row) {
    if (findingReturn) return SalesRoutes.createReturn(row.id);
    return returns
        ? SalesRoutes.postedReturn(row.id)
        : SalesRoutes.invoice(row.id);
  }

  List<AppRowAction> _actions(BuildContext context, SalesHistoryRow row) {
    final access = context.read<AccessCubit>();
    return [
      AppRowAction(
        icon: AppIcons.visibility,
        labelKey: findingReturn ? SalesKeys.newReturn : SalesKeys.open,
        onPressed: () => SalesRoutes.push(context, _path(row)),
      ),
      if (!findingReturn)
        AppRowAction(
          icon: AppIcons.copy,
          labelKey: SalesKeys.reprint,
          onPressed: () => SalesRoutes.push(context, '${_path(row)}?print=1'),
        ),
      if (!findingReturn &&
          !returns &&
          access.can(SalesRoutes.operate) &&
          (access.state.snapshot?.branches.any(
                (branch) => branch.id == row.branchId && branch.canOperate,
              ) ??
              false))
        AppRowAction(
          icon: AppIcons.undo,
          labelKey: SalesKeys.newReturn,
          onPressed: () async {
            await SalesRoutes.push(context, SalesRoutes.createReturn(row.id));
            if (!data.cubit.isClosed) await data.cubit.refresh();
          },
        ),
    ];
  }

  Widget _badges(BuildContext context, SalesHistoryRow row) => Wrap(
    spacing: context.ui.spacing.sm,
    runSpacing: context.ui.spacing.xs,
    children: [
      saleBadge(row),
      if (!returns && row.hasReturn) const AppBadge(label: SalesKeys.hasReturn),
    ],
  );

  @override
  Widget build(BuildContext context) =>
      CrudDataSection<SalesHistoryRow, SalesQuery, SalesListCubit>(
        data: data,
        labels: const CrudLabels(edit: SalesKeys.open),
        icon: AppIcons.sale,
        emptyTitleKey: SalesKeys.noDocuments,
        emptyDescriptionKey: SalesKeys.noDocumentsHelp,
        noResultsTitleKey: SalesKeys.noMatches,
        noResultsDescriptionKey: SalesKeys.noDocumentsHelp,
        onRowTap: (row) => SalesRoutes.push(context, _path(row)),
        extraRowActions: _actions,
        columns: [
          DataTableColumn(
            labelKey: SalesKeys.number,
            priority: DataTableColumnPriority.primary,
            cellBuilder: (_, row) => saleNumber(row.number),
          ),
          DataTableColumn(
            labelKey: SalesKeys.date,
            sortKey: SalesSort.date.name,
            cellBuilder: (context, row) => salesDate(context, row.date),
          ),
          DataTableColumn(
            labelKey: SalesKeys.customer,
            cellBuilder: (_, row) => ValueOrDash(value: row.customer),
          ),
          DataTableColumn(
            labelKey: SalesKeys.cashier,
            cellBuilder: (_, row) => ValueOrDash(value: row.cashier),
          ),
          DataTableColumn(
            labelKey: SalesKeys.amount,
            sortKey: SalesSort.amount.name,
            numeric: true,
            cellBuilder: (_, row) => saleAmount(row),
          ),
          DataTableColumn(
            labelKey: returns
                ? SalesKeys.refundMethod
                : SalesKeys.paymentStatus,
            cellBuilder: _badges,
          ),
        ],
        cardBuilder: (context, row) => AppCard(
          onTap: () => SalesRoutes.push(context, _path(row)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: context.ui.spacing.sm,
            children: [
              Row(
                spacing: context.ui.spacing.sm,
                children: [
                  Expanded(
                    child: AppText.raw(row.number, type: AppTextType.docCode),
                  ),
                  Flexible(child: saleAmount(row)),
                ],
              ),
              Wrap(
                spacing: context.ui.spacing.sm,
                children: [
                  ValueOrDash(value: row.customer),
                  salesDate(context, row.date),
                ],
              ),
              _badges(context, row),
              AppRowActions(primary: _actions(context, row)),
            ],
          ),
        ),
      );
}
