import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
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
import 'package:accounting_software/app/features/parties/presentation/widgets/party_breadcrumb.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_stats_bar.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_lookup_field.dart';
import 'package:accounting_software/app/features/parties/presentation/party_lookup_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';

CrudListConfig<PartyListRow, PartyQuery, PartyListCubit, PagedMutationKind>
partyListConfig(PartyKind kind, PartyListCubit Function() createCubit) {
  final supplier = kind == PartyKind.supplier;
  return CrudListConfig<
    PartyListRow, PartyQuery, PartyListCubit, PagedMutationKind
  >(
    screenId: supplier ? 'parties.suppliers' : 'parties.customers',
    titleKey: supplier ? PartyKeys.suppliers : PartyKeys.customers,
    manageAccess: supplier ? Permission.anyOf([
      Permissions.parties.manage, Permissions.purchasing.create,
    ]) : Permissions.parties.manage,
    searchHintKey: supplier ? PartyKeys.supplierSearch : PartyKeys.phoneSearch,
    addLabelKey: supplier ? PartyKeys.newSupplier : PartyKeys.newCustomer,
    createCubit: createCubit,
    onAdd: (context) => _new(context, context.read<PartyListCubit>()),
    rowId: (row) => row.role.id,
    itemLabel: (row) => row.role.party?.draft.name ?? '',
    sort: CrudSortConfig<PartyQuery, PartyListCubit>(
      options: [
        FilterBarSortOption(
          key: PartySort.partyName.name, label: PartyKeys.partyName,
        ),
        FilterBarSortOption(
          key: PartySort.roleCode.name, label: PartyKeys.code,
        ),
      ],
      current: (query) => [
        for (final criterion in query.sort.criteria)
          FilterBarSort(criterion.field.name, criterion.ascending),
      ],
      tableKey: (q) => q.sort.criteria.first.field.name,
      tableAscending: (q) => q.sort.criteria.first.ascending,
      apply: (cubit, sorts) {
        if (sorts.isEmpty) return;
        cubit.setQuery(cubit.state.query.copyWith(
          page: 1,
          sort: SortCriteria.of([
            for (final sort in sorts) SortCriterion(
              PartySort.values.byName(sort.key),
              sort.ascending
                  ? SortDirection.ascending : SortDirection.descending,
            ),
          ]),
        ));
      },
      applyTable: (cubit, sort) => cubit.setQuery(cubit.state.query.copyWith(
        page: 1,
        sort: SortCriteria.single(
          PartySort.values.byName(sort.key),
          direction: sort.ascending
              ? SortDirection.ascending : SortDirection.descending,
        ),
      )),
    ),
    filterControls: (slot) => [
      PartyLookupField(
        label: PartyKeys.chooseParty,
        selected: slot.state.query.partyFilter,
        fieldWidth: AppFieldWidth.medium,
        enabled: slot.cubit.access.read(kind),
        createCubit: () => PartyLookupCubit(
          slot.cubit.repository, slot.cubit.access, PartyLookupArgs(filterRoleKind: kind),
        ),
        onChanged: (party) => slot.cubit.setQuery(slot.cubit.state.query.copyWith(
          page: 1, partyFilter: party, clearParty: party == null,
        )),
      ),
    ],
    statsBuilder: (slot) => PartyStatsBar(cubit: slot.cubit),
    activeFilters: (slot) => [
      if (slot.state.query.partyFilter case final party?)
        FilterBarFilter(
          id: 'party', label: PartyKeys.chooseParty, value: party.label,
          onRemove: () => slot.cubit.setQuery(slot.cubit.state.query.copyWith(
            page: 1, clearParty: true,
          )),
        ),
      if (slot.state.query.active != null)
        FilterBarFilter(
          id: 'active',
          label: PartyKeys.active,
          value: (slot.state.query.active! ? PartyKeys.active :
              PartyKeys.inactive).tr(context: slot.context),
          onRemove: () => slot.cubit.setQuery(
            slot.cubit.state.query.copyWith(page: 1, clearActive: true),
          ),
        ),
    ],
    breadcrumb: (_) => PartyBreadcrumb(kind: kind),
    capabilities: const CrudCapabilities(
      duplicate: false, bulkSelection: false, showRowActions: false,
    ),
    viewModes: const [AppViewMode.table, AppViewMode.cards],
    onPageSizeChanged: (cubit, size) => cubit.setQuery(
      cubit.state.query.copyWith(page: 1, pageSize: size),
    ),
    headerExtras: (slot) => [
      if (!slot.canManage) const AppBadge(label: PartyKeys.readOnly),
      if (slot.cubit.access.balancesRead)
        const AppText(PartyKeys.balanceUnavailable),
      if (slot.state.result?.items.isNotEmpty == true &&
          slot.state.result?.items.first.balanceFailure != null)
        InlineBanner(
          messageKey: slot.state.result!.items.first.balanceFailure!.messageKey,
          variant: InlineBannerVariant.warning,
        ),
    ],
    dataSection: (data) =>
        CrudDataSection<PartyListRow, PartyQuery, PartyListCubit>(
      data: data,
      labels: const CrudLabels(edit: PartyKeys.details),
      icon: AppIcons.customers,
      emptyTitleKey: supplier ? PartyKeys.emptySuppliers : PartyKeys.emptyCustomers,
      emptyDescriptionKey: PartyKeys.emptyDescription,
      noResultsTitleKey: PartyKeys.noResults,
      noResultsDescriptionKey: PartyKeys.emptyDescription,
      columns: _columns(data.cubit),
      cardBuilder: (_, row) => _card(data.cubit, row),
      onRowTap: (row) {
        final context = data.context;
        if (context != null) _detail(context, data.cubit, row.role.id);
      },
      extraRowActions: (context, row) => [
        AppRowAction(icon: AppIcons.info, labelKey: PartyKeys.details,
          onPressed: () => _detail(context, data.cubit, row.role.id)),
      ],
    ),
  );
}

List<DataTableColumn<PartyListRow>> _columns(PartyListCubit cubit) => [
  DataTableColumn<PartyListRow>(
    labelKey: PartyKeys.partyName, sortKey: PartySort.partyName.name,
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
    labelKey: PartyKeys.code, sortKey: PartySort.roleCode.name,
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
  DataTableColumn<PartyListRow>(
    labelKey: PartyKeys.active, cellBuilder: (_, row) => _status(row.role),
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
    ? const AppText(CommonKeys.noValue) : AppText.raw(text);
Widget _credit(PartyRole row) => _text(row.draft.creditLimit == null
    ? null : '${row.draft.creditLimit!.toPlainString()} '
        '${row.currency?.code ?? ''}');
Widget _status(PartyRole row) => AppBadge(
  label: row.active ? PartyKeys.active : PartyKeys.inactive,
  tone: row.active ? AppBadgeTone.success : AppBadgeTone.neutral,
);
Widget _balance(PartyListCubit cubit, PartyListRow row) => PartyBalanceView(
  rows: row.balances, allowed: cubit.access.balancesRead,
);

Future<void> _detail(
  BuildContext context, PartyListCubit cubit, int id,
) async {
  await context.pushNamed(
    cubit.kind == PartyKind.supplier
        ? PartiesRoutes.supplierDetails.name : PartiesRoutes.customerDetails.name,
    pathParameters: {'id': id.toString()},
  );
  if (!cubit.isClosed) await cubit.refresh();
}

Future<void> _new(BuildContext context, PartyListCubit cubit) async {
  if (!cubit.access.write(cubit.kind)) return;
  final id = await context.pushNamed<int>(
    cubit.kind == PartyKind.supplier
        ? PartiesRoutes.newSupplier.name : PartiesRoutes.newCustomer.name,
  );
  if (cubit.isClosed || !context.mounted) return;
  if (id == null) {
    await cubit.refresh();
    return;
  }
  await _detail(context, cubit, id);
}
