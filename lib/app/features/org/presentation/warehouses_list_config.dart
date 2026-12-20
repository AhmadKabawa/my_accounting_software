import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/presentation/dialogs/org_editor_helpers.dart';
import 'package:accounting_software/app/features/org/presentation/dialogs/warehouse_editor.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'package:accounting_software/app/features/org/presentation/org_list_controls.dart';
import 'package:accounting_software/app/features/org/presentation/org_list_cubits.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';
import 'package:accounting_software/app/features/org/presentation/warehouse_counts_cubit.dart';

const _labels = CrudLabels(edit: OrgKeys.edit);

CrudListConfig<Warehouse, OrgQuery, WarehouseListCubit, PagedMutationKind>
warehousesListConfig(
  WarehouseListCubit Function() create, {
  Branch? branch,
  bool suggestDamaged = false,
  bool canAdd = true,
}) => CrudListConfig(
  screenId: branch == null ? 'org.central' : 'org.warehouses',
  titleKey: branch == null ? OrgKeys.centralWarehouse : OrgKeys.warehouses,
  manageAccess: Permissions.organization.manage,
  searchHintKey: OrgKeys.search,
  addLabelKey: OrgKeys.addWarehouse,
  createCubit: create,
  onAdd: (context) =>
      _edit(context, context.read<WarehouseListCubit>(), branch),
  breadcrumb: (context) => AppButton(
    branch == null ? OrgKeys.back : OrgKeys.branchOverview,
    icon: AppIcons.back,
    variant: AppButtonVariant.text,
    onPressed: () {
      if (context.canPop()) {
        context.pop();
      } else if (branch == null) {
        context.goNamed(OrgRoutes.management.name);
      } else {
        context.goNamed(
          OrgRoutes.details.name,
          pathParameters: {'id': branch.id.toString()},
        );
      }
    },
  ),
  rowId: (row) => row.id,
  itemLabel: (row) => row.name,
  sort: orgSort<Warehouse, WarehouseListCubit>(),
  filterControls: (slot) => orgFilters(slot, type: branch != null),
  activeFilters: orgActiveFilters<Warehouse, WarehouseListCubit>,
  onPageSizeChanged: (cubit, size) =>
      cubit.setQuery(cubit.state.query.copyWith(page: 1, pageSize: size)),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  capabilities: CrudCapabilities(
    showAddAction: canAdd,
    showCount: false,
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  onMutated: (context) => context.read<WarehouseListCubit>().counts.load(),
  headerExtras: (slot) => [
    if (branch != null) AppText.raw(branch.name, type: AppTextType.titleMedium),
    if (!slot.cubit.canWrite) const AppText(OrgKeys.readOnly),
    if (suggestDamaged && slot.cubit.canWrite)
      AppButton(
        OrgKeys.createDamagedTitle,
        icon: AppIcons.add,
        onPressed: () =>
            _edit(slot.context, slot.cubit, branch, suggestDamaged: true),
      ),
  ],
  statsBuilder: (slot) => _WarehouseStats(cubit: slot.cubit.counts),
  dataSection: (data) =>
      CrudDataSection<Warehouse, OrgQuery, WarehouseListCubit>(
        data: data,
        labels: _labels,
        icon: AppIcons.warehouses,
        emptyTitleKey: OrgKeys.emptyWarehouses,
        emptyDescriptionKey: OrgKeys.warehousesHint,
        noResultsTitleKey: OrgKeys.noResults,
        noResultsDescriptionKey: OrgKeys.clearFiltersHint,
        columns: [
          DataTableColumn<Warehouse>(
            labelKey: OrgKeys.name,
            sortKey: OrgSortField.name.name,
            priority: DataTableColumnPriority.primary,
            cellBuilder: (_, row) => AppText.raw(row.name),
          ),
          DataTableColumn<Warehouse>(
            labelKey: OrgKeys.code,
            sortKey: OrgSortField.code.name,
            cellBuilder: (_, row) => AppText.raw(row.code),
          ),
          DataTableColumn<Warehouse>(
            labelKey: OrgKeys.type,
            cellBuilder: (_, row) => AppText(warehouseTypeLabel(row.type)),
          ),
          DataTableColumn<Warehouse>(
            labelKey: OrgKeys.status,
            cellBuilder: (_, row) => orgStatus(row.isActive),
          ),
          DataTableColumn<Warehouse>(
            labelKey: OrgKeys.warehouseUsage,
            cellBuilder: (_, row) => _WarehouseUsage(row: row),
          ),
          DataTableColumn<Warehouse>(
            labelKey: OrgKeys.address,
            priority: DataTableColumnPriority.hiddenOnMobile,
            cellBuilder: (_, row) => orgText(row.address),
          ),
        ],
        cardBuilder: (_, row) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText.raw(row.name, type: AppTextType.titleMedium),
            AppText.raw(row.code),
            AppText(warehouseTypeLabel(row.type)),
            orgStatus(row.isActive),
            _WarehouseUsage(row: row),
            if (row.address?.isNotEmpty == true) orgText(row.address),
          ],
        ),
        extraRowActions: (context, row) => [
          if (data.cubit.canWrite) ...[
            AppRowAction(
              icon: AppIcons.edit,
              labelKey: OrgKeys.edit,
              onPressed: data.busyIds.contains(row.id)
                  ? null
                  : () => _edit(context, data.cubit, branch, original: row),
            ),
            AppRowAction(
              icon: row.isActive ? AppIcons.close : AppIcons.check,
              labelKey: row.isActive ? OrgKeys.deactivate : OrgKeys.activate,
              onPressed: data.busyIds.contains(row.id)
                  ? null
                  : () => _toggle(context, data.cubit, row),
            ),
          ],
        ],
      ),
);

Future<void> _edit(
  BuildContext context,
  WarehouseListCubit cubit,
  Branch? branch, {
  Warehouse? original,
  bool suggestDamaged = false,
}) async {
  if (!cubit.canWrite) return;
  final saved = await showWarehouseEditor(
    context,
    cubit,
    branch: branch,
    original: original,
    suggestDamaged: suggestDamaged,
  );
  if (saved != null && branch != null && suggestDamaged && context.mounted) {
    context.replaceNamed(
      OrgRoutes.warehouses.name,
      pathParameters: {'id': branch.id.toString()},
    );
  }
}

Future<void> _toggle(
  BuildContext context,
  WarehouseListCubit cubit,
  Warehouse row,
) => cubit.confirmStatus(row, (risk) async {
  if (!context.mounted) return;
  await showConfirmDialog(
    context,
    titleKey: row.isActive ? OrgKeys.deactivate : OrgKeys.activate,
    messageKey: risk ? OrgKeys.lastDamaged : OrgKeys.confirmChange,
    severity: ConfirmDialogSeverity.warning,
    onConfirm: () async => (await cubit.toggle(
      row,
    )).fold((failure) => failure.messageKey, (_) => null),
  );
});

class _WarehouseUsage extends StatelessWidget {
  const _WarehouseUsage({required this.row});
  final Warehouse row;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AppText(row.isSellable ? OrgKeys.sellable : OrgKeys.notSellable),
      if (row.isOnlineFulfillment) const AppText(OrgKeys.online),
    ],
  );
}

class _WarehouseStats extends StatelessWidget {
  const _WarehouseStats({required this.cubit});
  final WarehouseCountsCubit cubit;
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<WarehouseCountsCubit, Map<WarehouseCountFilter, int?>?>(
        bloc: cubit,
        builder: (context, counts) => ListStatsBar<WarehouseCountFilter>(
          items: [
            for (final filter in cubit.filters)
              StatItem(
                labelKey: filter.type != null
                    ? warehouseTypeLabel(filter.type!)
                    : filter.active == true
                    ? OrgKeys.active
                    : OrgKeys.inactive,
                value:
                    counts?[filter]?.toString() ??
                    OrgKeys.countsUnavailable.tr(context: context),
                icon: AppIcons.warehouses,
                tone: AppBadgeTone.neutral,
              ),
          ],
          selected: null,
          onSelected: null,
          loading: counts == null,
        ),
      );
}
