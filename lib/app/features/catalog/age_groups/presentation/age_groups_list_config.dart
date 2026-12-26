import 'widgets/age_group_counts.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_status_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/status_filter_dropdown.dart';
import 'package:accounting_software/app/features/catalog/age_groups/domain/entity/age_group.dart';
import 'package:accounting_software/app/features/catalog/age_groups/domain/entity/age_group_list_query.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/age_group_range.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/cubit/age_groups_list/age_groups_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/cubit/age_groups_list/age_groups_list_effect.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/dialogs/age_group_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/age_groups/presentation/localization/age_groups_keys.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_routes.dart';

const _labels = CrudLabels(
  edit: AgeGroupsKeys.edit,
  delete: AgeGroupsKeys.delete,
  activate: AgeGroupsKeys.activate,
  deactivate: AgeGroupsKeys.deactivate,
  deleteConfirmationTitle: AgeGroupsKeys.deleteTitle,
  deleteConfirmationMessage: AgeGroupsKeys.deleteMessage,
  deactivateConfirmationTitle: AgeGroupsKeys.deactivateTitle,
  deactivateConfirmationMessage: AgeGroupsKeys.deactivateMessage,
);

CrudListConfig<
  AgeGroup,
  AgeGroupListQuery,
  AgeGroupsListCubit,
  AgeGroupsListEffect
>
get ageGroupsListConfig => CrudListConfig(
  screenId: 'catalog.ageGroups',
  titleKey: AgeGroupsKeys.title,
  manageAccess: Permissions.masterData.manage,
  searchHintKey: AgeGroupsKeys.searchHint,
  addLabelKey: AgeGroupsKeys.add,
  createCubit: () => sl<AgeGroupsListCubit>(),
  rowId: (x) => x.id,
  itemLabel: (x) => x.name,
  sort: CrudSortConfig<AgeGroupListQuery, AgeGroupsListCubit>(
    options: const [
      FilterBarSortOption(key: 'order', label: AgeGroupsKeys.sortOrder),
      FilterBarSortOption(key: 'name', label: AgeGroupsKeys.name),
    ],
    current: (q) => [
      for (final criterion in q.sortCriteria.criteria)
        FilterBarSort(criterion.field.name, criterion.ascending),
    ],
    tableKey: (q) => q.sortCriteria.criteria.first.field.name,
    tableAscending: (q) => q.sortCriteria.criteria.first.ascending,
    apply: (c, s) {
      if (s.isEmpty) return;
      c.setSortCriteria(
        SortCriteria.of([
          for (final sort in s)
            if (AgeGroupSortField.tryParse(sort.key) case final field?)
              SortCriterion(
                field,
                sort.ascending
                    ? SortDirection.ascending
                    : SortDirection.descending,
              ),
        ]),
      );
    },
    applyTable: (c, s) {
      final f = AgeGroupSortField.tryParse(s.key);
      if (f != null) c.setSort(f, s.ascending);
    },
  ),
  statsBuilder: ageGroupCounts,
  filterControls: (slot) => [
    StatusFilterDropdown(
      value: switch (slot.state.query.status) {
        AgeGroupStatusFilter.all => StatusFilterValue.all,
        AgeGroupStatusFilter.active => StatusFilterValue.active,
        AgeGroupStatusFilter.inactive => StatusFilterValue.inactive,
      },
      labelKey: AgeGroupsKeys.status,
      allStatusesKey: AgeGroupsKeys.allStatuses,
      activeKey: AgeGroupsKeys.active,
      inactiveKey: AgeGroupsKeys.inactive,
      onChanged: (v) => slot.cubit.setStatus(switch (v) {
        StatusFilterValue.all => AgeGroupStatusFilter.all,
        StatusFilterValue.active => AgeGroupStatusFilter.active,
        StatusFilterValue.inactive => AgeGroupStatusFilter.inactive,
      }),
    ),
  ],
  activeFilters: (slot) => [
    if (slot.state.query.search.isNotEmpty)
      FilterBarFilter(
        id: FilterBar.searchFilterId,
        label: AgeGroupsKeys.searchHint,
        value: slot.state.query.search,
        onRemove: () => slot.cubit.searchChanged(''),
      ),
    if (slot.state.query.status != AgeGroupStatusFilter.all)
      FilterBarFilter(
        id: 'status',
        label: AgeGroupsKeys.status,
        value:
            (slot.state.query.status == AgeGroupStatusFilter.active
                    ? AgeGroupsKeys.active
                    : AgeGroupsKeys.inactive)
                .tr(context: slot.context),
        onRemove: () => slot.cubit.setStatus(AgeGroupStatusFilter.all),
      ),
  ],
  breadcrumb: (context) => AppBreadcrumb(
    items: [
      AppBreadcrumbItem(
        label: NavKeys.catalog,
        onTap: () => context.go(CatalogRoutes.hub.path),
      ),
      const AppBreadcrumbItem(label: AgeGroupsKeys.title),
    ],
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards, AppViewMode.grid],
  capabilities: const CrudCapabilities(
    showCount: true,
    duplicate: false,
    bulkSelection: false,
  ),
  flows: CrudFlowsConfig<AgeGroup, AgeGroupsListCubit>(
    showEditor: (context, {item, duplicate = false}) async =>
        (await showAgeGroupEditor(
          context,
          ageGroup: item,
          existingGroups:
              context.read<AgeGroupsListCubit>().state.result?.items ??
              const <AgeGroup>[],
        )) !=
        null,
    onSaved: (c, {required isNew}) => c.onAgeGroupSaved(isNew: isNew),
    itemLabel: (x) => x.name,
    delete: (c, x) => c.delete(x),
    activate: (c, x) => c.activate(x.id),
    deactivate: (c, x) => c.deactivate(x.id),
    labels: _labels,
    isActive: (x) => x.isActive,
    canDelete: (x) => x.canDelete,
    deleteDisabledReasonKey: AgeGroupsKeys.inUse,
  ),
  dataSection: (data) =>
      CrudDataSection<AgeGroup, AgeGroupListQuery, AgeGroupsListCubit>(
        data: data,
        columns: [
          DataTableColumn(
            labelKey: AgeGroupsKeys.name,
            sortKey: 'name',
            priority: DataTableColumnPriority.primary,
            flex: 3,
            cellBuilder: (_, x) => AppText.raw(x.name),
          ),
          DataTableColumn(
            labelKey: AgeGroupsKeys.ageRange,
            priority: DataTableColumnPriority.secondary,
            cellBuilder: (context, x) =>
                AppText.raw(ageGroupRangeLabel(context, x)),
          ),
          DataTableColumn(
            labelKey: AgeGroupsKeys.sortOrder,
            sortKey: 'order',
            numeric: true,
            priority: DataTableColumnPriority.secondary,
            cellBuilder: (_, x) => ValueOrDash(value: x.sortOrder.toString()),
          ),
        ],
        labels: _labels,
        statusColumn: CrudStatusColumnConfig<AgeGroup>(
          labelKey: AgeGroupsKeys.status,
          isActive: (x) => x.isActive,
          badgeBuilder: (_, x) => AppStatusBadge(
            isActive: x.isActive,
            activeLabel: AgeGroupsKeys.active,
            inactiveLabel: AgeGroupsKeys.inactive,
          ),
        ),
        cardBuilder: (context, x) => CrudCard(
          title: x.name,
          info: [
            CrudCardInfo(
              label: AgeGroupsKeys.ageRange,
              value: ageGroupRangeLabel(context, x),
            ),
            CrudCardInfo(
              label: AgeGroupsKeys.sortOrder,
              value: x.sortOrder.toString(),
            ),
          ],
          status: AppStatusBadge(
            isActive: x.isActive,
            activeLabel: AgeGroupsKeys.active,
            inactiveLabel: AgeGroupsKeys.inactive,
          ),
        ),
        gridBuilder: (context, x) => CrudCard(
          title: x.name,
          info: [
            CrudCardInfo(
              label: AgeGroupsKeys.ageRange,
              value: ageGroupRangeLabel(context, x),
            ),
            CrudCardInfo(
              label: AgeGroupsKeys.sortOrder,
              value: x.sortOrder.toString(),
            ),
          ],
          status: AppStatusBadge(
            isActive: x.isActive,
            activeLabel: AgeGroupsKeys.active,
            inactiveLabel: AgeGroupsKeys.inactive,
          ),
        ),
        icon: AppIcons.ageGroups,
        emptyTitleKey: AgeGroupsKeys.empty,
        emptyDescriptionKey: AgeGroupsKeys.emptyDescription,
        noResultsTitleKey: AgeGroupsKeys.noResults,
        noResultsDescriptionKey: AgeGroupsKeys.noResultsDescription,
      ),
);
