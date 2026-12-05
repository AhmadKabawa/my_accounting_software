import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_status_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_bulk_config.dart';
import 'package:accounting_software/app/features/catalog/size_systems/shared/domain/size_delete_policy.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/domain/entity/gender_option.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/domain/entity/size_group.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/domain/entity/size_group_list_query.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/presentation/cubit/gender_options/gender_options_cubit.dart';
import 'package:accounting_software/app/features/catalog/size_systems/shared/presentation/size_scoped_stats_cubit.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/presentation/cubit/size_system_stats/size_system_stats_state.dart';
import 'package:accounting_software/app/features/catalog/size_systems/systems/presentation/widgets/size_system_stats_bar.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/presentation/cubit/size_groups_list/size_groups_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/presentation/cubit/size_groups_list/size_groups_list_effect.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/presentation/dialogs/size_group_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/size_systems/groups/domain/usecase/size_groups_use_cases.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/localization/size_systems_keys.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/routing/size_systems_routes.dart';
import 'package:accounting_software/app/core/routing/catalog_size_management_route.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/widgets/size_breadcrumbs.dart';
import 'package:accounting_software/app/features/catalog/size_systems/presentation/widgets/size_filter_bar.dart';

part 'size_groups_data_section.dart';

const _labels = CrudLabels(
  edit: SizeSystemsKeys.edit,
  delete: SizeSystemsKeys.delete,
  activate: SizeSystemsKeys.activate,
  deactivate: SizeSystemsKeys.deactivate,
  deleteConfirmationTitle: SizeSystemsKeys.groupDeleteTitle,
  deleteConfirmationMessage: SizeSystemsKeys.groupDeleteMessage,
  deactivateConfirmationTitle: SizeSystemsKeys.groupDeactivateTitle,
  deactivateConfirmationMessage: SizeSystemsKeys.groupDeactivateMessage,
);

Future<void> _openSizes(
  BuildContext? context,
  int systemId,
  SizeGroup group,
  SizeRouteContext? labels,
) async {
  if (context == null) return;
  final extra = SizeRouteContext(
    systemName: labels?.systemName,
    groupName: group.name,
    session: labels?.session,
  );
  if (labels?.session != null) {
    await context.push<void>(
      SizeSystemsRoutes.sizes(systemId, group.id),
      extra: extra,
    );
  } else {
    context.go(SizeSystemsRoutes.sizes(systemId, group.id), extra: extra);
  }
}

/// The groups of one system. [systemId] comes from the route path; [labels]
/// (parent names) is optional and only decorates the header.
CrudListConfig<
  SizeGroup,
  SizeGroupListQuery,
  SizeGroupsListCubit,
  SizeGroupsListEffect
>
sizeGroupsListConfig(int systemId, {SizeRouteContext? labels}) =>
    CrudListConfig(
      screenId: 'catalog.size_groups',
      titleKey: SizeSystemsKeys.groupsTitle,
      manageAccess: Permissions.masterData.manage,
      searchHintKey: SizeSystemsKeys.searchHint,
      addLabelKey: SizeSystemsKeys.addGroup,
      createCubit: () => sl<SizeGroupsListCubit>(param1: systemId),
      rowId: (group) => group.id,
      itemLabel: (group) => group.name,
      sort: CrudSortConfig<SizeGroupListQuery, SizeGroupsListCubit>(
        options: SizeFilterBar.groupSortOptions,
        current: (query) => [
          for (final criterion in query.sortCriteria.criteria)
            FilterBarSort(criterion.field.name, criterion.ascending),
        ],
        tableKey: (query) => query.sortCriteria.criteria.first.field.name,
        tableAscending: (query) => query.sortCriteria.criteria.first.ascending,
        apply: (cubit, sorts) {
          if (sorts.isEmpty) return;
          cubit.setSortCriteria(
            SortCriteria.of([
              for (final sort in sorts)
                if (SizeGroupSortField.tryParse(sort.key) case final field?)
                  SortCriterion(
                    field,
                    sort.ascending
                        ? SortDirection.ascending
                        : SortDirection.descending,
                  ),
            ]),
          );
        },
        applyTable: (cubit, sort) {
          final field = SizeGroupSortField.tryParse(sort.key);
          if (field != null) cubit.setSort(field, sort.ascending);
        },
      ),
      filterControls: (slot) => [
        SizeFilterBar.statusControl(
          slot.context,
          slot.state.query.status,
          slot.cubit.setStatus,
        ),
        BlocBuilder<GenderOptionsCubit, GenderOptionsState>(
          builder: (context, state) {
            final id = slot.state.query.genderId;
            GenderOption? selected;
            for (final gender in state.genders) {
              if (gender.id == id) selected = gender;
            }
            return SearchableDropdown<GenderOption>(
              options: state.genders,
              labelKey: SizeSystemsKeys.gender,
              optionLabel: (gender) => gender.name,
              value: selected,
              allOptionLabel: SizeSystemsKeys.allGenders,
              mode: SearchableDropdownMode.panel,
              onChanged: (gender) => slot.cubit.setGender(gender?.id),
            );
          },
        ),
      ],
      activeFilters: (slot) => SizeFilterBar.activeFilters(
        slot.context,
        search: slot.state.query.search,
        status: slot.state.query.status,
        onSearchChanged: slot.cubit.searchChanged,
        onStatusChanged: slot.cubit.setStatus,
        extra: [
          if (slot.state.query.genderId != null)
            FilterBarFilter(
              id: 'gender',
              label: SizeSystemsKeys.gender,
              value:
                  slot.context.read<GenderOptionsCubit>().state.nameOf(
                    slot.state.query.genderId,
                  ) ??
                  CommonKeys.noValue.tr(context: slot.context),
              onRemove: () => slot.cubit.setGender(null),
            ),
        ],
      ),
      breadcrumb: (context) => groupsBreadcrumb(context, labels: labels),
      viewModes: const [AppViewMode.table, AppViewMode.cards],
      capabilities: const CrudCapabilities(
        showCount: true,
        duplicate: false,
        bulkSelection: true,
      ),
      providersWrapper: (child) => MultiBlocProvider(
        providers: [
          BlocProvider<GenderOptionsCubit>(
            create: (_) => sl<GenderOptionsCubit>()..load(),
          ),
          BlocProvider<SizeScopedStatsCubit>(
            create: (_) => SizeScopedStatsCubit(
              loadStats: () => sl<GetSizeGroupStatsUseCase>()(systemId),
            )..load(),
          ),
        ],
        child: child,
      ),
      onMutated: (context) => context.read<SizeScopedStatsCubit>().refresh(),
      statsBuilder: (slot) =>
          BlocBuilder<SizeScopedStatsCubit, SizeSystemStatsState>(
            builder: (context, state) => SizeSystemStatsBar(
              state.stats,
              selected: slot.state.query.status,
              loading:
                  state.status == SizeSystemStatsStatus.initial ||
                  state.status == SizeSystemStatsStatus.loading,
              onSelected: slot.cubit.setStatus,
            ),
          ),
      isMutationEffect: (effect) => effect is SizeGroupsMutatedEffect,
      bulk: CrudBulkConfig<SizeGroup, SizeGroupsListCubit>(
        activateLabelKey: SizeSystemsKeys.bulkActivateLabel,
        deactivateLabelKey: SizeSystemsKeys.bulkDeactivateLabel,
        deleteLabelKey: SizeSystemsKeys.bulkDeleteLabel,
        deactivateTitleKey: SizeSystemsKeys.groupBulkDeactivateTitle,
        deactivateMessageKey: SizeSystemsKeys.groupBulkDeactivateMessage,
        deleteTitleKey: SizeSystemsKeys.groupBulkDeleteTitle,
        deleteMessageKey: SizeSystemsKeys.groupBulkDeleteMessage,
        activate: (cubit, items) => cubit.activateBulk(items),
        deactivate: (cubit, items) => cubit.deactivateBulk(items),
        delete: (cubit, items) => cubit.deleteBulk(items),
      ),
      flows: CrudFlowsConfig<SizeGroup, SizeGroupsListCubit>(
        showEditor: (context, {item, duplicate = false}) => showSizeGroupEditor(
          context,
          sizeSystemId: systemId,
          genders: context.read<GenderOptionsCubit>().state.genders,
          group: item,
          onCreated: item == null || duplicate
              ? (created) => labels?.session?.onResult(
                  CatalogSizeManagementResult(groupId: created.id),
                )
              : null,
        ),
        onSaved: (cubit, {required isNew}) => cubit.onSaved(isNew: isNew),
        itemLabel: (group) => group.name,
        delete: (cubit, group) => cubit.delete(group),
        activate: (cubit, group) => cubit.activate(group.id),
        deactivate: (cubit, group) => cubit.deactivate(group.id),
        labels: _labels,
        isActive: (group) => group.isActive,
        canDelete: (group) => group.canDelete,
        deleteDisabledReason: sizeGroupDeleteDisabledReason,
        deactivateMessage: (context, group) => (
          key: SizeSystemsKeys.groupDeactivateMessage,
          args: {
            'name': group.name,
            'count':
                group.sizeCount?.toString() ??
                CommonKeys.noValue.tr(context: context),
          },
        ),
      ),
      dataSection: (data) => _sizeGroupsDataSection(data, systemId, labels),
    );
