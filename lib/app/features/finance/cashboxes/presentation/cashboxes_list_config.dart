import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_list_controls.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_list_cubits.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_stats_cubit.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/dialogs/cashbox_editor.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';

CrudListConfig<Cashbox, CashboxQuery, CashboxesListCubit, PagedMutationKind>
cashboxesListConfig(
  CashboxesListCubit Function() create,
  ValueChanged<Cashbox> openAccounts, {
  required bool canCreate,
}) => CrudListConfig(
  screenId: 'finance.cashboxes',
  titleKey: CashboxKeys.cashboxes,
  manageAccess: Permission.anyOf([
    Permissions.finance.manage, Permissions.pos.manage,
  ]),
  searchHintKey: CashboxKeys.searchCashboxes,
  addLabelKey: CashboxKeys.newCashbox,
  createCubit: create,
  onAdd: (context) => _edit(context, context.read<CashboxesListCubit>()),
  rowId: (row) => row.id,
  itemLabel: (row) => row.draft.name,
  sort: cashboxSort<Cashbox, CashboxesListCubit>(CashboxKeys.name, CashboxKeys.branch),
  filterControls: cashboxFilters,
  activeFilters: cashboxActiveFilters<Cashbox, CashboxesListCubit>,
  providersWrapper: (child) => MultiBlocProvider(
    providers: [
      BlocProvider<CashboxStatsCubit>(
        create: (_) => sl<CashboxStatsCubit>()..load(const CashboxQuery()),
      ),
      BlocProvider<CurrencyOptionsCubit>(
        create: (_) => sl<CurrencyOptionsCubit>()..load(),
      ),
    ],
    child: child,
  ),
  onQueryChanged: (context, query) =>
      context.read<CashboxStatsCubit>().load(query),
  onMutated: (context) => context.read<CashboxStatsCubit>().load(
    context.read<CashboxesListCubit>().state.query,
  ),
  statsBuilder: (slot) => BlocBuilder<CashboxStatsCubit, CashboxStatsState>(
    builder: (context, stats) => ListStatsBar<CashboxStatsFilter>(
      items: [
        StatItem(
          labelKey: CashboxKeys.all,
          value: stats.total?.toString(),
          icon: AppIcons.cash,
          tone: AppBadgeTone.info,
          filter: CashboxStatsFilter.all,
        ),
        StatItem(
          labelKey: CashboxKeys.active,
          value: stats.active?.toString(),
          icon: AppIcons.success,
          tone: AppBadgeTone.success,
          filter: CashboxStatsFilter.active,
        ),
        StatItem(
          labelKey: CashboxKeys.inactive,
          value: stats.inactive?.toString(),
          icon: AppIcons.block,
          tone: AppBadgeTone.neutral,
          filter: CashboxStatsFilter.inactive,
        ),
      ],
      selected: slot.state.query.active == null
          ? CashboxStatsFilter.all
          : slot.state.query.active! ? CashboxStatsFilter.active
              : CashboxStatsFilter.inactive,
      loading: stats.loading,
      onSelected: (filter) => slot.cubit.setQuery(
        slot.state.query.copyWith(
          page: 1,
          active: filter == CashboxStatsFilter.all
              ? null : filter == CashboxStatsFilter.active,
          clearActive: filter == CashboxStatsFilter.all,
        ),
      ),
    ),
  ),
  breadcrumb: (_) => const FinanceBreadcrumb(section: CashboxKeys.cashboxes),
  capabilities: CrudCapabilities(
    showAddAction: canCreate,
    duplicate: false, bulkSelection: false, showRowActions: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  onPageSizeChanged: (cubit, size) => cubit.setQuery(
    cubit.state.query.copyWith(page: 1, pageSize: size),
  ),
  headerExtras: (slot) => [
    if (!slot.canManage) const AppBadge(label: CashboxKeys.readOnly),
  ],
  dataSection: (data) => CrudDataSection<Cashbox, CashboxQuery, CashboxesListCubit>(
    data: data,
    labels: const CrudLabels(edit: CashboxKeys.edit),
    icon: AppIcons.cash,
    emptyTitleKey: CashboxKeys.noCashboxes,
    emptyDescriptionKey: CashboxKeys.emptyDescription,
    noResultsTitleKey: CashboxKeys.noResults,
    noResultsDescriptionKey: CashboxKeys.emptyDescription,
    columns: [
      DataTableColumn<Cashbox>(
        labelKey: CashboxKeys.name, sortKey: CashboxSort.name.name,
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, row) => AppText.raw(row.draft.name),
      ),
      DataTableColumn<Cashbox>(
        labelKey: CashboxKeys.code,
        cellBuilder: (_, row) => cashboxText(row.draft.code),
      ),
      DataTableColumn<Cashbox>(
        labelKey: CashboxKeys.branch,
        cellBuilder: (_, row) => cashboxText(row.branch?.name),
      ),
      DataTableColumn<Cashbox>(
        labelKey: CashboxKeys.status,
        cellBuilder: (_, row) => cashboxStatus(row.active),
      ),
    ],
    cardBuilder: (_, row) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText.raw(row.draft.name, type: AppTextType.titleMedium),
        cashboxText(row.draft.code),
        cashboxText(row.branch?.name),
        cashboxStatus(row.active),
      ],
    ),
    onRowTap: openAccounts,
    extraRowActions: (context, row) => [
      if (data.cubit.access.canReadBranch(row.draft.branchId))
        AppRowAction(icon: AppIcons.info, labelKey: CashboxKeys.currencies,
          onPressed: () => openAccounts(row)),
      if (data.cubit.access.canWriteBranch(row.draft.branchId)) ...[
        AppRowAction(icon: AppIcons.edit, labelKey: CashboxKeys.edit,
          onPressed: data.busyIds.contains(row.id)
              ? null : () => _edit(context, data.cubit, row)),
        AppRowAction(
          icon: row.active ? AppIcons.close : AppIcons.check,
          labelKey: row.active ? CashboxKeys.deactivate : CashboxKeys.activate,
          onPressed: data.busyIds.contains(row.id)
              ? null : () => _toggle(context, data.cubit, row),
        ),
      ],
    ],
  ),
);

Future<void> _edit(
  BuildContext context, CashboxesListCubit cubit, [Cashbox? original]
) async {
  if (!cubit.access.canManage || original != null &&
      !cubit.access.canWriteBranch(original.draft.branchId)) return;
  await showAppFormDialog<Cashbox>(
    context, (_) => CashboxEditor(cubit: cubit, original: original),
  );
}

Future<void> _toggle(
  BuildContext context, CashboxesListCubit cubit, Cashbox row,
) async {
  await showConfirmDialog(
    context,
    titleKey: row.active ? CashboxKeys.deactivate : CashboxKeys.activate,
    messageKey: CashboxKeys.confirmStatus,
    severity: ConfirmDialogSeverity.warning,
    onConfirm: () async => (await cubit.toggle(row)).fold(
      (failure) => failure.messageKey, (_) => null,
    ),
  );
}


