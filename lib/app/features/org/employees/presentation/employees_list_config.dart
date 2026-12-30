import 'package:accounting_software/app/features/admin/presentation/routing/admin_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/features/org/employees/domain/employee.dart';
import 'package:accounting_software/app/features/org/employees/domain/employee_access.dart';
import 'package:accounting_software/app/features/org/employees/presentation/employee_editor.dart';
import 'package:accounting_software/app/features/org/employees/presentation/employee_keys.dart';
import 'package:accounting_software/app/features/org/employees/presentation/employees_cubit.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';

CrudListConfig<Employee, EmployeeQuery, EmployeesCubit, PagedMutationKind>
employeesListConfig(
  EmployeesCubit Function() createCubit, {
  required bool canAdd,
}) => CrudListConfig(
  screenId: 'org.employees',
  titleKey: EmployeeKeys.title,
  manageAccess: EmployeeAccess.hrManage,
  searchHintKey: EmployeeKeys.search,
  addLabelKey: EmployeeKeys.add,
  createCubit: createCubit,
  rowId: (row) => row.id,
  itemLabel: (row) => row.party?.name ?? '',
  capabilities: CrudCapabilities(
    showAddAction: canAdd,
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  onAdd: (context) => _edit(context, context.read<EmployeesCubit>()),
  headerExtras: (slot) => [
    if (!EmployeeAccess.canManage(slot.cubit.access))
      const AppText(EmployeeKeys.missingPermissions)
    else if (!slot.cubit.canAdd)
      const AppText(EmployeeKeys.noBranch),
  ],
  breadcrumb: (context) => AppBreadcrumb(
    items: [
      AppBreadcrumbItem(
        label: NavKeys.organization,
        onTap: () => context.go(OrgRoutes.overview.path),
      ),
      const AppBreadcrumbItem(label: EmployeeKeys.title),
    ],
  ),
  sort: CrudSortConfig(
    options: const [
      FilterBarSortOption(key: 'code', label: EmployeeKeys.code),
      FilterBarSortOption(key: 'name', label: EmployeeKeys.name),
    ],
    maxSorts: 1,
    current: (q) => [FilterBarSort(q.sort.name, q.ascending)],
    tableKey: (q) => q.sort.name,
    tableAscending: (q) => q.ascending,
    apply: (cubit, sorts) {
      final sort = sorts.firstOrNull;
      cubit.setSort(sort?.key, sort?.ascending ?? true);
    },
    applyTable: (cubit, sort) => cubit.setSort(sort.key, sort.ascending),
  ),
  statsBuilder: (slot) {
    final query = slot.state.query;
    return ListQueryStats<bool>(
      requestKey: (slot.cubit, query.search),
      items: const [
        StatItem(
          labelKey: EmployeeKeys.active,
          value: null,
          icon: AppIcons.check,
          tone: AppBadgeTone.success,
          filter: true,
        ),
        StatItem(
          labelKey: EmployeeKeys.inactive,
          value: null,
          icon: AppIcons.close,
          tone: AppBadgeTone.neutral,
          filter: false,
        ),
      ],
      loadCounts: () => slot.cubit.countByStatus(query),
      selected: query.active,
      refreshing: slot.state.isRefreshing,
      onSelected: (value) =>
          slot.cubit.setActive(query.active == value ? null : value),
    );
  },
  filterControls: (slot) => [
    CoreEntityPickerField<bool>(
      label: EmployeeKeys.status.tr(context: slot.context),
      selected: slot.state.query.active == null
          ? const []
          : [slot.state.query.active!],
      options: [
        AppEntityOption(
          value: true,
          label: EmployeeKeys.active.tr(context: slot.context),
        ),
        AppEntityOption(
          value: false,
          label: EmployeeKeys.inactive.tr(context: slot.context),
        ),
      ],
      onChanged: (values) => slot.cubit.setActive(values.firstOrNull),
    ),
  ],
  activeFilters: (_) => const [],
  onPageSizeChanged: (cubit, size) =>
      cubit.setQuery(cubit.state.query.copyWith(pageSize: size, page: 1)),
  dataSection: (data) =>
      CrudDataSection<Employee, EmployeeQuery, EmployeesCubit>(
        data: data,
        labels: const CrudLabels(edit: EmployeeKeys.edit),
        icon: AppIcons.person,
        emptyTitleKey: EmployeeKeys.empty,
        emptyDescriptionKey: EmployeeKeys.emptyDescription,
        noResultsTitleKey: EmployeeKeys.noResults,
        noResultsDescriptionKey: EmployeeKeys.clearFilters,
        columns: [
          DataTableColumn(
            labelKey: EmployeeKeys.name,
            sortKey: 'name',
            priority: DataTableColumnPriority.primary,
            cellBuilder: (_, row) => _value(row.party?.name),
          ),
          DataTableColumn(
            labelKey: EmployeeKeys.code,
            sortKey: 'code',
            cellBuilder: (_, row) => _value(row.code),
          ),
          DataTableColumn(
            labelKey: EmployeeKeys.job,
            cellBuilder: (_, row) => _value(row.job),
          ),
          DataTableColumn(
            labelKey: EmployeeKeys.branch,
            cellBuilder: (_, row) => _value(row.branchName),
          ),
          DataTableColumn(
            labelKey: EmployeeKeys.status,
            cellBuilder: (_, row) => _status(row),
          ),
        ],
        cardBuilder: (_, row) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _value(row.party?.name),
            _value(row.code),
            _value(row.job),
            _value(row.branchName),
            _status(row),
          ],
        ),
        extraRowActions: (context, row) => [
          if (row.active && data.cubit.access.can(AdminRoutes.permission))
            AppRowAction(
              icon: AppIcons.person,
              labelKey: AdminRoutes.grantLabel,
              onPressed: () =>
                  context.push(AdminRoutes.grant(row.partyId, owner: false)),
            ),
          if (data.cubit.canEdit(row))
            AppRowAction(
              icon: AppIcons.edit,
              labelKey: EmployeeKeys.edit,
              onPressed: () => _edit(context, data.cubit, row),
            ),
        ],
      ),
);
Future<void> _edit(
  BuildContext context,
  EmployeesCubit cubit, [
  Employee? employee,
]) async {
  if (employee == null ? !cubit.canAdd : !cubit.canEdit(employee)) return;
  await showEmployeeEditor(context, cubit.repository, cubit.access, employee);
  if (!cubit.isClosed) await cubit.refresh();
}

Widget _value(String? value) => (value == null || value.isEmpty)
    ? const AppText(CommonKeys.noValue)
    : AppText.raw(value);
Widget _status(Employee row) => AppBadge(
  label: row.active ? EmployeeKeys.active : EmployeeKeys.inactive,
  tone: row.active ? AppBadgeTone.success : AppBadgeTone.neutral,
);
