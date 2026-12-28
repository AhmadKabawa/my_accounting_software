import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_keys.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_editor.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_keys.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_list_cubit.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_list_rows.dart';

CrudListConfig<Owner, OwnerQuery, OwnerListCubit, PagedMutationKind>
ownerListConfig(OwnerListCubit Function() createCubit) => CrudListConfig(
  screenId: 'parties.owners',
  titleKey: OwnerKeys.title,
  manageAccess: Permissions.owner.transactions,
  searchHintKey: OwnerKeys.search,
  addLabelKey: OwnerKeys.create,
  createCubit: createCubit,
  rowId: (row) => row.id,
  itemLabel: (row) => row.party?.draft.name ?? '',
  addEnabled: (slot) => slot.cubit.access.can(Permissions.parties.view),
  capabilities: const CrudCapabilities(duplicate: false, bulkSelection: false),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  sort: CrudSortConfig(
    maxSorts: 1,
    options: const [
      FilterBarSortOption(key: 'name', label: PartyKeys.partyName),
      FilterBarSortOption(key: 'percentage', label: OwnerKeys.percentage),
    ],
    current: (query) => [FilterBarSort(query.sort.name, query.ascending)],
    tableKey: (query) => query.sort.name,
    tableAscending: (query) => query.ascending,
    apply: (cubit, sorts) {
      if (sorts.isNotEmpty) cubit.setQuery(cubit.state.query.copyWith(
        page: 1, sort: OwnerSort.values.byName(sorts.first.key), ascending: sorts.first.ascending));
    },
    applyTable: (cubit, sort) => cubit.setQuery(cubit.state.query.copyWith(
      page: 1, sort: OwnerSort.values.byName(sort.key), ascending: sort.ascending)),
  ),
  filterControls: (slot) => [
    CoreEntityPickerField<PartyStatusFilter>(
      label: PartyKeys.status.tr(context: slot.context), clearable: false,
      options: [for (final value in PartyStatusFilter.values)
        AppEntityOption(value: value, label: _label(value).tr(context: slot.context))],
      selected: [_filter(slot.state.query)],
      onChanged: (values) {
        if (values.isNotEmpty) _select(slot.cubit, values.first);
      },
    ),
  ],
  activeFilters: (slot) => [
    if (slot.state.query.active != null)
      FilterBarFilter(id: 'active', label: PartyKeys.status,
        value: _label(_filter(slot.state.query)).tr(context: slot.context),
        onRemove: () => _select(slot.cubit, PartyStatusFilter.all)),
  ],
  statsBuilder: (slot) {
    final query = slot.state.query.copyWith(clearActive: true, page: 1);
    return ListQueryStats<PartyStatusFilter>(
      requestKey: (query.search, slot.cubit.access.state.snapshot?.userId),
      refreshing: slot.state.isRefreshing,
      selected: _filter(slot.state.query),
      onSelected: (filter) => _select(slot.cubit, filter),
      loadCounts: () => Future.wait([
        slot.cubit.count(query),
        slot.cubit.count(query.copyWith(active: true)),
        slot.cubit.count(query.copyWith(active: false)),
        Future<int?>.value(),
      ]),
      items: const [
        StatItem(labelKey: PartyKeys.all, value: null, icon: AppIcons.customers,
          tone: AppBadgeTone.neutral, filter: PartyStatusFilter.all),
        StatItem(labelKey: PartyKeys.active, value: null, icon: AppIcons.check,
          tone: AppBadgeTone.success, filter: PartyStatusFilter.active),
        StatItem(labelKey: PartyKeys.inactive, value: null, icon: AppIcons.info,
          tone: AppBadgeTone.neutral, filter: PartyStatusFilter.inactive),
        StatItem(labelKey: OwnerKeys.totalShare, value: null, icon: AppIcons.info,
          tone: AppBadgeTone.neutral),
      ],
    );
  },
  headerExtras: (slot) => [
    if (!slot.canManage) const AppBadge(label: PartyKeys.readOnly),
    const AppText(OwnerKeys.shareUnavailable),
  ],
  breadcrumb: (context) => const OwnerBreadcrumb(),
  onPageSizeChanged: (cubit, size) => cubit.setQuery(cubit.state.query.copyWith(page: 1, pageSize: size)),
  flows: CrudFlowsConfig(
    showEditor: (context, {item, duplicate = false}) async {
      final cubit = context.read<OwnerListCubit>();
      final result = await showOwnerEditor(context, cubit.repository, cubit.access, original: item);
      if (!cubit.isClosed && result == null) await cubit.refresh();
      return result != null;
    },
    onSaved: (cubit, {required isNew}) => cubit.refresh(),
    itemLabel: (row) => row.party?.draft.name ?? '',
    labels: ownerCrudLabels,
    isActive: (row) => row.draft.active,
    activate: (cubit, row) => cubit.setActive(row, true),
    deactivate: (cubit, row) => cubit.setActive(row, false),
  ),
  dataSection: ownerListRows,
);

PartyStatusFilter _filter(OwnerQuery query) => switch (query.active) {
  true => PartyStatusFilter.active,
  false => PartyStatusFilter.inactive,
  null => PartyStatusFilter.all,
};

AppKey _label(PartyStatusFilter filter) => switch (filter) {
  PartyStatusFilter.active => PartyKeys.active,
  PartyStatusFilter.inactive => PartyKeys.inactive,
  PartyStatusFilter.all => PartyKeys.all,
};

void _select(OwnerListCubit cubit, PartyStatusFilter filter) => cubit.setQuery(
  cubit.state.query.copyWith(page: 1, active: filter == PartyStatusFilter.active,
    clearActive: filter == PartyStatusFilter.all),
);
