import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/features/catalog/collections/domain/entity/collection.dart';
import 'package:accounting_software/app/features/catalog/collections/domain/entity/collection_list_query.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/cubit/collections_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/cubit/collections_list_effect.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/widgets/collections_data_section.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/dialogs/collections_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/localization/collections_keys.dart';
import 'package:accounting_software/app/features/catalog/collections/presentation/collection_schedule_presentation.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_routes.dart';

CrudListConfig<
  CatalogCollection,
  CollectionListQuery,
  CollectionsListCubit,
  CollectionsListEffect
>
get collectionsListConfig => CrudListConfig(
  screenId: 'catalog.collections',
  titleKey: CollectionsKeys.title,
  manageAccess: Permissions.masterData.manage,
  searchHintKey: CollectionsKeys.searchHint,
  addLabelKey: CollectionsKeys.add,
  createCubit: () => sl<CollectionsListCubit>(),
  rowId: (e) => e.id,
  itemLabel: (e) => e.name,
  sort: CrudSortConfig<CollectionListQuery, CollectionsListCubit>(
    options: [
      FilterBarSortOption(key: 'name', label: CollectionsKeys.sortByName),
      FilterBarSortOption(
        key: 'startDate',
        label: CollectionsKeys.sortByStartDate,
      ),
      FilterBarSortOption(key: 'endDate', label: CollectionsKeys.sortByEndDate),
    ],
    current: (q) => [
      for (final s in q.sorts) FilterBarSort(s.field.name, s.ascending),
    ],
    tableKey: (q) => q.sortField.name,
    tableAscending: (q) => q.sortAscending,
    apply: (c, s) => c.setSorts([
      for (final item in s)
        if (CollectionSortField.tryParse(item.key) case final field?)
          CollectionSort(field, item.ascending),
    ]),
    applyTable: (c, s) {
      final field = CollectionSortField.tryParse(s.key);
      if (field != null) c.setSort(field, s.ascending);
    },
  ),
  statsBuilder: (slot) {
    final q = slot.state.query;
    return ListQueryStats<CollectionScheduleFilter>(
      requestKey: (slot.cubit, q.search),
      selected: q.schedule,
      refreshing: slot.state.isRefreshing,
      items: const [
        StatItem(
          labelKey: CollectionsKeys.upcoming,
          value: null,
          icon: AppIcons.calendar,
          tone: AppBadgeTone.info,
          filter: CollectionScheduleFilter.upcoming,
        ),
        StatItem(
          labelKey: CollectionsKeys.ongoing,
          value: null,
          icon: AppIcons.check,
          tone: AppBadgeTone.success,
          filter: CollectionScheduleFilter.ongoing,
        ),
        StatItem(
          labelKey: CollectionsKeys.ended,
          value: null,
          icon: AppIcons.close,
          tone: AppBadgeTone.neutral,
          filter: CollectionScheduleFilter.ended,
        ),
      ],
      loadCounts: () => slot.cubit.countBySchedule(q),
      onSelected: (value) => slot.cubit.setSchedule(
        q.schedule == value ? CollectionScheduleFilter.all : value,
      ),
    );
  },
  filterControls: (slot) => [
    SearchableDropdown<CollectionScheduleFilter>(
      options: const [
        CollectionScheduleFilter.upcoming,
        CollectionScheduleFilter.ongoing,
        CollectionScheduleFilter.ended,
      ],
      labelKey: CollectionsKeys.status,
      allOptionLabel: CollectionsKeys.allStatuses,
      optionLabel: (v) => v.labelKey.tr(context: slot.context),
      value: slot.state.query.schedule == CollectionScheduleFilter.all
          ? null
          : slot.state.query.schedule,
      clearable: false,
      mode: SearchableDropdownMode.panel,
      onChanged: (v) =>
          slot.cubit.setSchedule(v ?? CollectionScheduleFilter.all),
    ),
  ],
  activeFilters: (slot) => [
    if (slot.state.query.search.isNotEmpty)
      FilterBarFilter(
        id: FilterBar.searchFilterId,
        label: CollectionsKeys.searchHint,
        value: slot.state.query.search,
        onRemove: () => slot.cubit.searchChanged(''),
      ),
    if (slot.state.query.schedule != CollectionScheduleFilter.all)
      FilterBarFilter(
        id: 'schedule',
        label: CollectionsKeys.status,
        value: slot.state.query.schedule.labelKey.tr(context: slot.context),
        onRemove: () => slot.cubit.setSchedule(CollectionScheduleFilter.all),
      ),
  ],
  breadcrumb: (context) => AppBreadcrumb(
    items: [
      AppBreadcrumbItem(
        label: NavKeys.catalog,
        onTap: () => context.go(CatalogRoutes.hub.path),
      ),
      const AppBreadcrumbItem(label: CollectionsKeys.title),
    ],
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards, AppViewMode.grid],
  capabilities: const CrudCapabilities(
    showCount: true,
    duplicate: false,
    bulkSelection: false,
  ),
  isMutationEffect: (e) => e is CollectionsMutatedEffect,
  flows: CrudFlowsConfig<CatalogCollection, CollectionsListCubit>(
    showEditor: (context, {item, duplicate = false}) async =>
        (await showCollectionEditor(
          context,
          item: item,
          duplicate: duplicate,
        )) !=
        null,
    onSaved: (c, {required isNew}) => c.onSaved(isNew: isNew),
    itemLabel: (e) => e.name,
    delete: (c, e) => c.delete(e),
    activate: (c, e) => c.activate(e.id),
    deactivate: (c, e) => c.deactivate(e.id),
    labels: collectionsCrudLabels,
    isActive: (e) => e.isActive,
    canDelete: (e) => e.canDelete,
    deleteDisabledReasonKey: CollectionsKeys.inUse,
  ),
  dataSection: buildCollectionsDataSection,
);
