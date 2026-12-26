import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/status_filter_dropdown.dart';
import 'package:accounting_software/app/features/catalog/seasons/domain/entity/season.dart';
import 'package:accounting_software/app/features/catalog/seasons/domain/entity/season_list_query.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/cubit/seasons_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/cubit/seasons_list_effect.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/widgets/seasons_data_section.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/dialogs/seasons_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/localization/seasons_keys.dart';
import 'package:accounting_software/app/features/catalog/seasons/presentation/season_type_presentation.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_routes.dart';

CrudListConfig<
  CatalogSeason,
  SeasonListQuery,
  SeasonsListCubit,
  SeasonsListEffect
>
get seasonsListConfig => CrudListConfig(
  screenId: 'catalog.seasons',
  titleKey: SeasonsKeys.title,
  manageAccess: Permissions.masterData.manage,
  searchHintKey: SeasonsKeys.searchHint,
  addLabelKey: SeasonsKeys.add,
  createCubit: () => sl<SeasonsListCubit>(),
  rowId: (e) => e.id,
  itemLabel: (e) => e.name,
  sort: CrudSortConfig<SeasonListQuery, SeasonsListCubit>(
    options: [
      FilterBarSortOption(key: 'startDate', label: SeasonsKeys.sortByStartDate),
      FilterBarSortOption(key: 'name', label: SeasonsKeys.sortByName),
    ],
    current: (q) => [
      for (final s in q.sorts) FilterBarSort(s.field.name, s.ascending),
    ],
    tableKey: (q) => q.sortField.name,
    tableAscending: (q) => q.sortAscending,
    apply: (c, s) => c.setSorts([
      for (final item in s)
        if (SeasonSortField.tryParse(item.key) case final field?)
          SeasonSort(field, item.ascending),
    ]),
    applyTable: (c, s) {
      final field = SeasonSortField.tryParse(s.key);
      if (field != null) c.setSort(field, s.ascending);
    },
  ),
  statsBuilder: (slot) {
    final query = slot.state.query;
    return ListQueryStats<SeasonStatusFilter>(
      requestKey: (
        slot.cubit,
        query.copyWith(status: SeasonStatusFilter.all, page: 1, pageSize: 1),
      ),
      refreshing: slot.state.isRefreshing,
      selected: query.status,
      items: const [
        StatItem(
          labelKey: SeasonsKeys.active,
          value: null,
          icon: AppIcons.check,
          tone: AppBadgeTone.success,
          filter: SeasonStatusFilter.active,
        ),
        StatItem(
          labelKey: SeasonsKeys.inactive,
          value: null,
          icon: AppIcons.close,
          tone: AppBadgeTone.neutral,
          filter: SeasonStatusFilter.inactive,
        ),
      ],
      loadCounts: () => slot.cubit.countByStatus(query),
      onSelected: (status) => slot.cubit.setStatus(
        status == query.status ? SeasonStatusFilter.all : status,
      ),
    );
  },
  filterControls: (slot) => [
    StatusFilterDropdown(
      value: switch (slot.state.query.status) {
        SeasonStatusFilter.all => StatusFilterValue.all,
        SeasonStatusFilter.active => StatusFilterValue.active,
        SeasonStatusFilter.inactive => StatusFilterValue.inactive,
      },
      labelKey: SeasonsKeys.status,
      allStatusesKey: SeasonsKeys.allStatuses,
      activeKey: SeasonsKeys.active,
      inactiveKey: SeasonsKeys.inactive,
      onChanged: (v) => slot.cubit.setStatus(switch (v) {
        StatusFilterValue.all => SeasonStatusFilter.all,
        StatusFilterValue.active => SeasonStatusFilter.active,
        StatusFilterValue.inactive => SeasonStatusFilter.inactive,
      }),
    ),
    SearchableDropdown<SeasonType>(
      options: SeasonType.values,
      labelKey: SeasonsKeys.type,
      optionLabel: (v) => v.labelKey.tr(context: slot.context),
      value: slot.state.query.type,
      clearable: true,
      mode: SearchableDropdownMode.panel,
      onChanged: slot.cubit.setType,
    ),
  ],
  activeFilters: (slot) => [
    if (slot.state.query.search.isNotEmpty)
      FilterBarFilter(
        id: FilterBar.searchFilterId,
        label: SeasonsKeys.searchHint,
        value: slot.state.query.search,
        onRemove: () => slot.cubit.searchChanged(''),
      ),
    if (slot.state.query.type != null)
      FilterBarFilter(
        id: 'type',
        label: SeasonsKeys.type,
        value: slot.state.query.type!.labelKey.tr(context: slot.context),
        onRemove: () => slot.cubit.setType(null),
      ),
    if (slot.state.query.status != SeasonStatusFilter.all)
      FilterBarFilter(
        id: 'status',
        label: SeasonsKeys.status,
        value:
            (slot.state.query.status == SeasonStatusFilter.active
                    ? SeasonsKeys.active
                    : SeasonsKeys.inactive)
                .tr(context: slot.context),
        onRemove: () => slot.cubit.setStatus(SeasonStatusFilter.all),
      ),
  ],
  breadcrumb: (context) => AppBreadcrumb(
    items: [
      AppBreadcrumbItem(
        label: NavKeys.catalog,
        onTap: () => context.go(CatalogRoutes.hub.path),
      ),
      const AppBreadcrumbItem(label: SeasonsKeys.title),
    ],
  ),
  capabilities: const CrudCapabilities(duplicate: false, bulkSelection: false),
  isMutationEffect: (e) => e is SeasonsMutatedEffect,
  flows: CrudFlowsConfig<CatalogSeason, SeasonsListCubit>(
    showEditor: (context, {item, duplicate = false}) async =>
        (await showSeasonEditor(context, item: item, duplicate: duplicate)) !=
        null,
    onSaved: (c, {required isNew}) => c.onSaved(isNew: isNew),
    itemLabel: (e) => e.name,
    delete: (c, e) => c.delete(e),
    activate: (c, e) => c.activate(e.id),
    deactivate: (c, e) => c.deactivate(e.id),
    labels: seasonsCrudLabels,
    isActive: (e) => e.isActive,
    canDelete: (e) => e.canDelete,
    deleteDisabledReasonKey: SeasonsKeys.inUse,
  ),
  dataSection: buildSeasonsDataSection,
);
