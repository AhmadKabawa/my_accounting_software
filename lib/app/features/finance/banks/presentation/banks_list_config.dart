import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/domain/banks_repository.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_controls.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_cubits.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_stats_bar.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_stats_cubit.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/dialogs/bank_editor.dart';

CrudListConfig<Bank, BankQuery, BanksListCubit, PagedMutationKind>
banksListConfig(
  BanksListCubit Function() create,
  ValueChanged<Bank> openAccounts,
) => CrudListConfig(
  screenId: 'finance.banks',
  titleKey: BankKeys.banks,
  manageAccess: Permission.anyOf([
    Permissions.finance.manage,
    Permissions.masterData.manage,
  ]),
  searchHintKey: BankKeys.searchBanks,
  addLabelKey: BankKeys.newBank,
  createCubit: create,
  rowId: (row) => row.id,
  itemLabel: (row) => row.draft.name,
  sort: bankSort<Bank, BanksListCubit>(
    BankKeys.name,
    BankKeys.code,
  ),
  filterControls: (_) => const [],
  activeFilters: bankActiveFilters<Bank, BanksListCubit>,
  breadcrumb: (_) => const FinanceBreadcrumb(section: BankKeys.banks),
  capabilities: const CrudCapabilities(
    duplicate: false,
    bulkSelection: false,
    showRowActions: true,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  providersWrapper: (child) => BlocProvider(
    create: (_) => BankStatsCubit(
      sl<BanksRepository>(),
    )..load(const BankQuery()),
    child: child,
  ),
  onQueryChanged: (context, query) =>
      context.read<BankStatsCubit>().load(query),
  onMutated: (context) => context.read<BankStatsCubit>().refresh(),
  headerExtras: (slot) => [
    if (!slot.cubit.access.manageBanks)
      const AppBadge(label: BankKeys.readOnly),
  ],
  statsBuilder: (slot) => BlocBuilder<BankStatsCubit, BankStatsState>(
    builder: (context, stats) => BankStatsBar(
      query: slot.state.query,
      state: stats,
      onSelected: (key) => slot.cubit.setQuery(
        slot.state.query.copyWith(
          page: 1,
          active: key == 'active'
              ? true
              : key == 'inactive'
              ? false
              : null,
          clearActive: key == 'all',
        ),
      ),
    ),
  ),
  flows: CrudFlowsConfig<Bank, BanksListCubit>(
    showEditor: (context, {item, duplicate = false}) async =>
        await _edit(context, context.read<BanksListCubit>(), item) != null,
    onSaved: (cubit, {required isNew}) async { }, // save already reloads
    itemLabel: (row) => row.draft.name,
    labels: bankCrudLabels,
    isActive: (row) => row.active,
    confirmActivation: true,
    activate: (cubit, row) => cubit.setActive(row, true),
    deactivate: (cubit, row) => cubit.setActive(row, false),
  ),
  dataSection: (data) => CrudDataSection<Bank, BankQuery, BanksListCubit>(
    data: data,
    labels: bankCrudLabels,
    statusColumn: CrudStatusColumnConfig<Bank>(
      labelKey: BankKeys.status,
      isActive: (row) => row.active,
      badgeBuilder: (_, row) => bankStatus(row.active),
    ),
    icon: AppIcons.cash,
    emptyTitleKey: BankKeys.noBanks,
    emptyDescriptionKey: BankKeys.emptyDescription,
    noResultsTitleKey: BankKeys.noResults,
    noResultsDescriptionKey: BankKeys.emptyDescription,
    columns: [
      DataTableColumn<Bank>(
        labelKey: BankKeys.name,
        sortKey: BankSort.name.name,
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, row) => AppText.raw(row.draft.name),
      ),
      DataTableColumn<Bank>(
        labelKey: BankKeys.code,
        sortKey: BankSort.code.name,
        cellBuilder: (_, row) => bankText(row.draft.code),
      ),
    ],
    cardBuilder: (_, row) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText.raw(row.draft.name, type: AppTextType.titleMedium),
        bankText(row.draft.code),
        bankStatus(row.active),
      ],
    ),
    onRowTap: data.cubit.access.readAccounts ? openAccounts : null,
    extraRowActions: (context, row) {
      final canManage = data.cubit.access.manageBanks;
      return [
        if (data.cubit.access.readAccounts)
          AppRowAction(
            icon: AppIcons.info,
            labelKey: BankKeys.accounts,
            onPressed: () => openAccounts(row),
          ),
        if (!canManage) ...[
          AppRowAction(
            icon: AppIcons.edit,
            labelKey: BankKeys.edit,
            onPressed: null,
            disabledReasonKey: BankKeys.permissionRequired,
          ),
          AppRowAction(
            icon: row.active ? AppIcons.close : AppIcons.check,
            labelKey: row.active ? BankKeys.deactivate : BankKeys.activate,
            onPressed: null,
            disabledReasonKey: BankKeys.permissionRequired,
          ),
        ],
        AppRowAction(
          icon: AppIcons.delete,
          labelKey: BankKeys.delete,
          onPressed: null,
          destructive: true,
          disabledReasonKey: !canManage
              ? BankKeys.permissionRequired
              : BankKeys.deleteUnavailable,
        ),
      ];
    },
  ),
);

Future<Bank?> _edit(
  BuildContext context,
  BanksListCubit cubit, [
  Bank? original,
]) async {
  if (!cubit.access.manageBanks) return null;
  return showAppFormDialog<Bank>(
    context,
    (_) => BankEditor(cubit: cubit, original: original),
  );
}
