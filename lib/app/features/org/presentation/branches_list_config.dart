import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/home/presentation/routing/home_routes.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/presentation/dialogs/branch_editor.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'package:accounting_software/app/features/org/presentation/org_list_controls.dart';
import 'package:accounting_software/app/features/org/presentation/org_list_cubits.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';

const _labels = CrudLabels(edit: OrgKeys.edit);

CrudListConfig<Branch, OrgQuery, BranchesCubit, PagedMutationKind>
branchesListConfig(
  BranchesCubit Function() create,
  ValueChanged<Branch> onCreated,
  Widget? setupOffer,
) => CrudListConfig(
  screenId: 'org.branches',
  titleKey: OrgKeys.branches,
  manageAccess: Permissions.organization.manage,
  searchHintKey: OrgKeys.search,
  addLabelKey: OrgKeys.addBranch,
  createCubit: create,
  onAdd: (context) async {
    final cubit = context.read<BranchesCubit>();
    if (!cubit.access.manage) return;
    final saved = await showBranchEditor(context, save: cubit.save);
    if (saved != null && context.mounted) onCreated(saved);
  },
  breadcrumb: (context) => AppButton(
    OrgKeys.home,
    icon: AppIcons.back,
    variant: AppButtonVariant.text,
    onPressed: () => context.goNamed(HomeRoutes.home.name),
  ),
  rowId: (row) => row.id,
  itemLabel: (row) => row.name,
  sort: orgSort<Branch, BranchesCubit>(),
  statsBuilder: (slot) {
    final q = slot.state.query;
    return ListQueryStats<bool>(
      requestKey: (slot.cubit, q.search),
      selected: q.active,
      refreshing: slot.state.isRefreshing,
      items: const [
        StatItem(
          labelKey: OrgKeys.active,
          value: null,
          icon: AppIcons.check,
          tone: AppBadgeTone.success,
          filter: true,
        ),
        StatItem(
          labelKey: OrgKeys.inactive,
          value: null,
          icon: AppIcons.close,
          tone: AppBadgeTone.neutral,
          filter: false,
        ),
      ],
      loadCounts: () => slot.cubit.countByStatus(q),
      onSelected: (active) => slot.cubit.setQuery(
        q.copyWith(page: 1, active: active, clearActive: q.active == active),
      ),
    );
  },
  filterControls: orgFilters<Branch, BranchesCubit>,
  activeFilters: orgActiveFilters<Branch, BranchesCubit>,
  onPageSizeChanged: (cubit, size) =>
      cubit.setQuery(cubit.state.query.copyWith(page: 1, pageSize: size)),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  capabilities: const CrudCapabilities(
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  headerExtras: (slot) => [
    if (slot.cubit.access.central)
      AppButton(
        OrgKeys.centralWarehouse,
        icon: AppIcons.warehouses,
        variant: AppButtonVariant.outlined,
        onPressed: () => slot.context.pushNamed(OrgRoutes.central.name),
      ),
    if (!slot.canManage) const AppText(OrgKeys.readOnly),
    if (setupOffer != null && slot.canManage) setupOffer,
  ],
  dataSection: (data) => CrudDataSection<Branch, OrgQuery, BranchesCubit>(
    data: data,
    labels: _labels,
    icon: AppIcons.warehouses,
    emptyTitleKey: OrgKeys.emptyBranches,
    emptyDescriptionKey: OrgKeys.branchesHint,
    noResultsTitleKey: OrgKeys.noResults,
    noResultsDescriptionKey: OrgKeys.clearFiltersHint,
    onRowTap: switch (data.context) {
      final context? => (row) => _open(context, row),
      null => null,
    },
    columns: [
      DataTableColumn<Branch>(
        labelKey: OrgKeys.name,
        sortKey: OrgSortField.name.name,
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, row) => AppText.raw(row.name),
      ),
      DataTableColumn<Branch>(
        labelKey: OrgKeys.code,
        sortKey: OrgSortField.code.name,
        cellBuilder: (_, row) => AppText.raw(row.code),
      ),
      DataTableColumn<Branch>(
        labelKey: OrgKeys.status,
        cellBuilder: (_, row) => orgStatus(row.isActive),
      ),
    ],
    cardBuilder: (_, row) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText.raw(row.name, type: AppTextType.titleMedium),
        AppText.raw(row.code),
        orgStatus(row.isActive),
      ],
    ),
    extraRowActions: (context, row) => [
      AppRowAction(
        icon: AppIcons.info,
        labelKey: OrgKeys.details,
        onPressed: () => _open(context, row),
      ),
      if (data.cubit.access.canWrite(row.id)) ...[
        AppRowAction(
          icon: AppIcons.edit,
          labelKey: OrgKeys.edit,
          onPressed: data.busyIds.contains(row.id)
              ? null
              : () => showBranchEditor(
                  context,
                  original: row,
                  save: (draft) => data.cubit.save(draft, original: row),
                ),
        ),
        AppRowAction(
          icon: row.isActive ? AppIcons.close : AppIcons.check,
          labelKey: row.isActive ? OrgKeys.deactivate : OrgKeys.activate,
          onPressed: data.busyIds.contains(row.id)
              ? null
              : () => showConfirmDialog(
                  context,
                  titleKey: row.isActive
                      ? OrgKeys.deactivate
                      : OrgKeys.activate,
                  messageKey: OrgKeys.confirmChange,
                  severity: ConfirmDialogSeverity.warning,
                  onConfirm: () async => (await data.cubit.toggle(
                    row,
                  )).fold((failure) => failure.messageKey, (_) => null),
                ),
        ),
      ],
    ],
  ),
);

void _open(BuildContext context, Branch branch) => context.pushNamed(
  OrgRoutes.details.name,
  pathParameters: {'id': branch.id.toString()},
);
