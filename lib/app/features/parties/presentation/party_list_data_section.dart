import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/party_list_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/routing/parties_routes.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_balance_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';

const partyCrudLabels = CrudLabels(
  edit: PartyKeys.edit,
  activate: PartyKeys.activate,
  deactivate: PartyKeys.deactivate,
  deactivateConfirmationTitle: PartyKeys.deactivate,
  deactivateConfirmationMessage: PartyKeys.confirmActive,
);

Widget partyListDataSection(
  CrudDataContext<PartyListRow, PartyQuery, PartyListCubit> data,
) => AppMoneyDisplayBatch(
  kind: AppMoneyBatchKind.book,
  amounts: [
    if (data.cubit.kind == PartyKind.customer && data.cubit.access.manage)
      for (final row in data.rows)
        if (row.role.draft.creditLimit case final limit?) limit,
  ],
  child: CrudDataSection<PartyListRow, PartyQuery, PartyListCubit>(
    data: data,
    labels: partyCrudLabels,
    statusColumn: CrudStatusColumnConfig<PartyListRow>(
      labelKey: PartyKeys.active,
      isActive: (row) => row.role.active,
      badgeBuilder: (_, row) => _status(row.role),
    ),
    icon: AppIcons.customers,
    emptyTitleKey: data.cubit.kind == PartyKind.supplier
        ? PartyKeys.emptySuppliers
        : PartyKeys.emptyCustomers,
    emptyDescriptionKey: PartyKeys.emptyDescription,
    noResultsTitleKey: PartyKeys.noResults,
    noResultsDescriptionKey: PartyKeys.emptyDescription,
    columns: _columns(data.cubit),
    cardBuilder: (_, row) => _card(data.cubit, row),
    onRowTap: (row) {
      final context = data.context;
      if (context != null) showPartyDetails(context, data.cubit, row.role.id);
    },
    extraRowActions: (context, row) => [
      if (row.role.party != null &&
          FinanceRoutes.canStatement(context.read<AccessCubit?>()))
        AppRowAction(
          icon: AppIcons.info,
          labelKey: FinanceRoutes.statementLabel,
          onPressed: () async {
            await context.push(FinanceRoutes.statementPath(row.role.partyId));
            if (!data.cubit.isClosed) await data.cubit.refresh();
          },
        ),
      if (row.role.active &&
          row.role.party?.active == true &&
          FinanceRoutes.paymentBranch(context.read<AccessCubit?>()) != null)
        AppRowAction(
          icon: AppIcons.payment,
          labelKey: data.cubit.kind == PartyKind.customer
              ? PartyKeys.collectCustomer
              : PartyKeys.paySupplier,
          onPressed: () async {
            await FinanceRoutes.launchPayment(
              context,
              customer: data.cubit.kind == PartyKind.customer,
              partyId: row.role.partyId,
            );
            if (!data.cubit.isClosed) await data.cubit.refresh();
          },
        ),
      AppRowAction(
        icon: AppIcons.info,
        labelKey: PartyKeys.details,
        onPressed: () => showPartyDetails(context, data.cubit, row.role.id),
      ),
    ],
  ),
);

List<DataTableColumn<PartyListRow>> _columns(PartyListCubit cubit) => [
  DataTableColumn<PartyListRow>(
    labelKey: PartyKeys.partyName,
    sortKey: PartySort.partyName.name,
    priority: DataTableColumnPriority.primary,
    cellBuilder: (_, row) => _name(row.role),
  ),
  if (cubit.kind == PartyKind.supplier)
    DataTableColumn<PartyListRow>(
      labelKey: PartyKeys.company,
      cellBuilder: (_, row) => _text(row.role.draft.company),
    ),
  DataTableColumn<PartyListRow>(
    labelKey: PartyKeys.phone,
    cellBuilder: (_, row) => _text(row.role.party?.draft.phone),
  ),
  DataTableColumn<PartyListRow>(
    labelKey: PartyKeys.code,
    sortKey: PartySort.roleCode.name,
    cellBuilder: (_, row) => _text(row.role.draft.code),
  ),
  DataTableColumn<PartyListRow>(
    labelKey: PartyKeys.balance,
    cellBuilder: (_, row) => _balance(cubit, row),
  ),
  if (cubit.kind == PartyKind.customer && cubit.access.manage)
    DataTableColumn<PartyListRow>(
      labelKey: PartyKeys.credit,
      cellBuilder: (_, row) => _credit(row.role),
    ),
];

Widget _card(PartyListCubit cubit, PartyListRow row) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    _name(row.role),
    if (row.role.draft.company != null) _text(row.role.draft.company),
    _text(row.role.party?.draft.phone),
    if (cubit.kind == PartyKind.customer && cubit.access.manage)
      _credit(row.role),
    _balance(cubit, row),
    _status(row.role),
  ],
);

Widget _name(PartyRole row) => row.party == null
    ? const AppText(PartyKeys.unavailableParty)
    : AppText.raw(row.party!.draft.name, type: AppTextType.titleMedium);

Widget _text(String? text) => text == null || text.isEmpty
    ? const AppText(CommonKeys.noValue)
    : AppText.raw(text);
Widget _credit(PartyRole row) {
  final limit = row.draft.creditLimit;
  return limit == null
      ? const AppText(CommonKeys.noValue)
      : AppBatchedMoneyText(
          money: limit,
          currency: partyMoneyCurrency(limit, row.currency?.code),
        );
}

Widget _status(PartyRole row) => AppBadge(
  label: row.active ? PartyKeys.active : PartyKeys.inactive,
  tone: row.active ? AppBadgeTone.success : AppBadgeTone.neutral,
);
Widget _balance(PartyListCubit cubit, PartyListRow row) =>
    PartyBalanceView(rows: row.balances, allowed: cubit.access.balancesRead);

Future<void> showPartyDetails(
  BuildContext context,
  PartyListCubit cubit,
  int id,
) async {
  await context.pushNamed(
    cubit.kind == PartyKind.supplier
        ? PartiesRoutes.supplierDetails.name
        : PartiesRoutes.customerDetails.name,
    pathParameters: {'id': id.toString()},
  );
  if (!cubit.isClosed) await cubit.refresh();
}
