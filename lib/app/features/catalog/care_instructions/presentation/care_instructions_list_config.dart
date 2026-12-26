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
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/status_filter_dropdown.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/domain/entity/care_instruction.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/domain/entity/care_instruction_list_query.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/cubit/care_instructions_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/cubit/care_instructions_list_effect.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/dialogs/care_instruction_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/localization/care_instructions_keys.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/care_type_presentation.dart';
import 'package:accounting_software/app/features/catalog/care_instructions/presentation/widgets/care_instructions_data_section.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_routes.dart';

CrudListConfig<
  CareInstruction,
  CareInstructionListQuery,
  CareInstructionsListCubit,
  CareInstructionsListEffect
>
get careInstructionsListConfig => CrudListConfig(
  screenId: 'catalog.careInstructions',
  titleKey: CareInstructionsKeys.title,
  manageAccess: Permissions.masterData.manage,
  searchHintKey: CareInstructionsKeys.searchHint,
  addLabelKey: CareInstructionsKeys.add,
  createCubit: () => sl<CareInstructionsListCubit>(),
  rowId: (item) => item.id,
  itemLabel: (item) => item.name,
  sort: CrudSortConfig<CareInstructionListQuery, CareInstructionsListCubit>(
    options: [
      FilterBarSortOption(key: 'name', label: CareInstructionsKeys.name),
      FilterBarSortOption(key: 'type', label: CareInstructionsKeys.careType),
      FilterBarSortOption(key: 'status', label: CareInstructionsKeys.status),
    ],
    current: (q) => [
      for (final s in q.sorts) FilterBarSort(s.field.name, s.ascending),
    ],
    tableKey: (q) => q.sortField.name,
    tableAscending: (q) => q.sortAscending,
    apply: (c, sorts) => c.setSorts([
      for (final s in sorts)
        if (CareInstructionSortField.tryParse(s.key) case final field?)
          CareInstructionSort(field, s.ascending),
    ]),
    applyTable: (c, s) {
      final field = CareInstructionSortField.tryParse(s.key);
      if (field != null) c.setSort(field, s.ascending);
    },
  ),
  statsBuilder: (slot) {
    final query = slot.state.query;
    return ListQueryStats<CareInstructionStatusFilter>(
      requestKey: (
        slot.cubit,
        query.copyWith(
          status: CareInstructionStatusFilter.all,
          page: 1,
          pageSize: 1,
        ),
      ),
      refreshing: slot.state.isRefreshing,
      selected: query.status,
      items: const [
        StatItem(
          labelKey: CareInstructionsKeys.active,
          value: null,
          icon: AppIcons.check,
          tone: AppBadgeTone.success,
          filter: CareInstructionStatusFilter.active,
        ),
        StatItem(
          labelKey: CareInstructionsKeys.inactive,
          value: null,
          icon: AppIcons.close,
          tone: AppBadgeTone.neutral,
          filter: CareInstructionStatusFilter.inactive,
        ),
      ],
      loadCounts: () => slot.cubit.countByStatus(query),
      onSelected: (status) => slot.cubit.setStatus(
        status == query.status ? CareInstructionStatusFilter.all : status,
      ),
    );
  },
  filterControls: (slot) => [
    StatusFilterDropdown(
      value: switch (slot.state.query.status) {
        CareInstructionStatusFilter.all => StatusFilterValue.all,
        CareInstructionStatusFilter.active => StatusFilterValue.active,
        CareInstructionStatusFilter.inactive => StatusFilterValue.inactive,
      },
      labelKey: CareInstructionsKeys.status,
      allStatusesKey: CareInstructionsKeys.allStatuses,
      activeKey: CareInstructionsKeys.active,
      inactiveKey: CareInstructionsKeys.inactive,
      onChanged: (v) => slot.cubit.setStatus(switch (v) {
        StatusFilterValue.all => CareInstructionStatusFilter.all,
        StatusFilterValue.active => CareInstructionStatusFilter.active,
        StatusFilterValue.inactive => CareInstructionStatusFilter.inactive,
      }),
    ),
    SearchableDropdown<CareType>(
      options: CareType.values,
      labelKey: CareInstructionsKeys.careType,
      optionLabel: (v) => careTypeLabel(v).tr(context: slot.context),
      value: slot.state.query.careType,
      clearable: true,
      mode: SearchableDropdownMode.panel,
      onChanged: slot.cubit.setCareType,
    ),
  ],
  activeFilters: (slot) => [
    if (slot.state.query.search.isNotEmpty)
      FilterBarFilter(
        id: FilterBar.searchFilterId,
        label: CareInstructionsKeys.searchHint,
        value: slot.state.query.search,
        onRemove: () => slot.cubit.searchChanged(''),
      ),
    if (slot.state.query.careType != null)
      FilterBarFilter(
        id: 'careType',
        label: CareInstructionsKeys.careType,
        value: careTypeLabel(
          slot.state.query.careType!,
        ).tr(context: slot.context),
        onRemove: () => slot.cubit.setCareType(null),
      ),
    if (slot.state.query.status != CareInstructionStatusFilter.all)
      FilterBarFilter(
        id: 'status',
        label: CareInstructionsKeys.status,
        value:
            (slot.state.query.status == CareInstructionStatusFilter.active
                    ? CareInstructionsKeys.active
                    : CareInstructionsKeys.inactive)
                .tr(context: slot.context),
        onRemove: () => slot.cubit.setStatus(CareInstructionStatusFilter.all),
      ),
  ],
  breadcrumb: (context) => AppBreadcrumb(
    items: [
      AppBreadcrumbItem(
        label: NavKeys.catalog,
        onTap: () => context.go(CatalogRoutes.hub.path),
      ),
      const AppBreadcrumbItem(label: CareInstructionsKeys.breadcrumbTitle),
    ],
  ),
  capabilities: const CrudCapabilities(duplicate: false, bulkSelection: false),
  isMutationEffect: (effect) => effect is CareInstructionsMutatedEffect,
  flows: CrudFlowsConfig<CareInstruction, CareInstructionsListCubit>(
    showEditor: (context, {item, duplicate = false}) async =>
        (await showCareInstructionEditor(context, item: item)) != null,
    onSaved: (cubit, {required isNew}) => cubit.onSaved(isNew: isNew),
    itemLabel: (item) => item.name,
    delete: (cubit, item) => cubit.delete(item),
    activate: (cubit, item) => cubit.activate(item.id),
    deactivate: (cubit, item) => cubit.deactivate(item.id),
    labels: careInstructionsCrudLabels,
    isActive: (item) => item.isActive,
    canDelete: (item) => !item.isUsed,
    deleteDisabledReasonKey: CareInstructionsKeys.inUse,
  ),
  dataSection: buildCareInstructionsDataSection,
);
