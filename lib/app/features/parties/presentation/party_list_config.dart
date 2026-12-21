import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_role_editor.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_bulk_config.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/presentation/party_list_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/party_list_data_section.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_breadcrumb.dart';
import 'package:accounting_software/app/features/parties/presentation/widgets/party_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';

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
      CoreEntityPickerField<PartyStatusFilter>(
        label: PartyKeys.status.tr(context: slot.context),
        clearable: false,
        options: [
          for (final value in PartyStatusFilter.values)
            AppEntityOption(value: value, label: _statusLabel(value).tr(context: slot.context)),
        ],
        selected: [
          switch (slot.state.query.active) {
            true => PartyStatusFilter.active,
            false => PartyStatusFilter.inactive,
            null => PartyStatusFilter.all,
          },
        ],
        onChanged: (values) {
          if (values.isEmpty) return;
          final value = values.first;
          slot.cubit.setQuery(slot.state.query.copyWith(
            page: 1, active: value == PartyStatusFilter.active,
            clearActive: value == PartyStatusFilter.all,
          ));
        },
      ),
      if (slot.cubit.access.balancesRead)
        CoreEntityPickerField<PartyBalanceFilter>(
          label: PartyKeys.balanceFilter.tr(context: slot.context),
          clearable: false,
          options: [
            for (final value in PartyBalanceFilter.values)
              AppEntityOption(value: value, label: _balanceLabel(value).tr(context: slot.context)),
          ],
          selected: [slot.state.query.balanceFilter],
          onChanged: (values) {
            if (values.isNotEmpty) slot.cubit.setQuery(slot.state.query.copyWith(
              page: 1, balanceFilter: values.first,
            ));
          },
        ),
    ],
    statsBuilder: (slot) => PartyStatsBar(cubit: slot.cubit),
    activeFilters: (slot) => [
      if (slot.state.query.balanceFilter != PartyBalanceFilter.all)
        FilterBarFilter(
          id: 'balance', label: PartyKeys.balanceFilter,
          value: _balanceLabel(slot.state.query.balanceFilter).tr(context: slot.context),
          onRemove: () => slot.cubit.setQuery(slot.state.query.copyWith(
            page: 1, balanceFilter: PartyBalanceFilter.all,
          )),
        ),
      if (slot.state.query.active != null)
        FilterBarFilter(
          id: 'active', label: PartyKeys.status,
          value: (slot.state.query.active! ? PartyKeys.active :
              PartyKeys.inactive).tr(context: slot.context),
          onRemove: () => slot.cubit.setQuery(
            slot.cubit.state.query.copyWith(page: 1, clearActive: true),
          ),
        ),
    ],
    breadcrumb: (_) => PartyBreadcrumb(kind: kind),
    capabilities: const CrudCapabilities(
      duplicate: false,
    ),
    viewModes: const [AppViewMode.table, AppViewMode.cards],
    onPageSizeChanged: (cubit, size) => cubit.setQuery(
      cubit.state.query.copyWith(page: 1, pageSize: size),
    ),
    headerExtras: (slot) => [
      if (!slot.canManage) const AppBadge(label: PartyKeys.readOnly),
      if (slot.cubit.access.balancesRead)
        const AppText(PartyKeys.balanceFilterScope),
      if (slot.state.result?.items.isNotEmpty == true &&
          slot.state.result?.items.first.balanceFailure != null)
        InlineBanner(
          messageKey: slot.state.result!.items.first.balanceFailure!.messageKey,
          variant: InlineBannerVariant.warning,
        ),
    ],
    flows: CrudFlowsConfig<PartyListRow, PartyListCubit>(
      showEditor: (context, {item, duplicate = false}) =>
          _showEditor(context, context.read<PartyListCubit>(), kind, item?.role),
      onSaved: (cubit, {required isNew}) => cubit.refresh(),
      itemLabel: (row) => row.role.party?.draft.name ?? '',
      labels: partyCrudLabels,
      isActive: (row) => row.role.active,
      activate: (cubit, row) => cubit.setActive(row, true),
      deactivate: (cubit, row) => cubit.setActive(row, false),
    ),
    bulk: CrudBulkConfig<PartyListRow, PartyListCubit>(
      activateLabelKey: PartyKeys.bulkActivate,
      deactivateLabelKey: PartyKeys.bulkDeactivate,
      deactivateTitleKey: PartyKeys.bulkDeactivateTitle,
      deactivateMessageKey: PartyKeys.bulkDeactivateMessage,
      activate: (cubit, rows) => cubit.bulkStatus(rows, true),
      deactivate: (cubit, rows) => cubit.bulkStatus(rows, false),
    ),
    dataSection: partyListDataSection,
  );
}

Future<bool> _showEditor(BuildContext context, PartyListCubit cubit,
    PartyKind kind, PartyRole? role) async {
  if (cubit.kind != kind || (role != null && role.draft.kind != kind) ||
      !cubit.access.write(kind)) return false;
  final editor = PartyDetailCubit(cubit.repository, cubit.access, cubit.kind,
      roleId: role?.id);
  try {
    final saved = await showAppFormDialog<PartyRole>(
      context, (_) => PartyRoleEditor(cubit: editor, original: role),
    );
    // Refresh even after an uncertain result/cancel: a commit may have occurred.
    if (!cubit.isClosed && saved == null) await cubit.refresh();
    return saved != null;
  } finally {
    await editor.close();
  }
}

AppKey _statusLabel(PartyStatusFilter value) => switch (value) {
  PartyStatusFilter.all => PartyKeys.all,
  PartyStatusFilter.active => PartyKeys.active,
  PartyStatusFilter.inactive => PartyKeys.inactive,
};

AppKey _balanceLabel(PartyBalanceFilter value) => switch (value) {
  PartyBalanceFilter.all => PartyKeys.all,
  PartyBalanceFilter.owes => PartyKeys.owes,
  PartyBalanceFilter.owed => PartyKeys.owed,
};
