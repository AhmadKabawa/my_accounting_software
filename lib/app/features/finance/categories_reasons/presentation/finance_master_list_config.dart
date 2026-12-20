import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_repository.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_cubit.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_keys.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_stats_bar.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_stats_cubit.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/dialogs/finance_master_editor.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/routing/finance_master_routes.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';

CrudListConfig<
  FinanceMasterRow,
  FinanceMasterQuery,
  FinanceMasterCubit,
  PagedMutationKind
> config(
  FinanceMasterCubit Function() createCubit,
  FinanceMasterKind initialKind,
) => CrudListConfig(
  screenId: 'finance.categories-reasons',
  titleKey: FinanceMasterKeys.title,
  manageAccess: Permission.anyOf([
    Permissions.finance.view,
    Permissions.accounting.view,
    Permissions.finance.manage,
    Permissions.accounting.manage,
  ]),
  searchHintKey: FinanceMasterKeys.search,
  addLabelKey: FinanceMasterKeys.add,
  addLabelKeyForQuery: (query) => query.kind ==
          FinanceMasterKind.expenseCategory
      ? FinanceMasterKeys.addCategory
      : FinanceMasterKeys.addReason,
  searchHintKeyForQuery: (query) => query.kind ==
          FinanceMasterKind.expenseCategory
      ? FinanceMasterKeys.searchCategories
      : FinanceMasterKeys.searchReasons,
  createCubit: createCubit,
  rowId: (row) => row.id,
  itemLabel: (row) => row.name,
  sort: CrudSortConfig(
    optionsForQuery: (query) => [
      FilterBarSortOption(
        key: FinanceMasterSort.name.name,
        label: FinanceMasterKeys.name,
      ),
      FilterBarSortOption(
        key: FinanceMasterSort.code.name,
        label: FinanceMasterKeys.code,
      ),
      FilterBarSortOption(
        key: FinanceMasterSort.status.name,
        label: FinanceMasterKeys.status,
      ),
      if (query.kind == FinanceMasterKind.paymentReason)
        FilterBarSortOption(
          key: FinanceMasterSort.paymentType.name,
          label: FinanceMasterKeys.paymentType,
        ),
    ],
    current: (query) => [
      for (final sort in query.sort.criteria)
        FilterBarSort(sort.field.name, sort.ascending),
    ],
    tableKey: (query) => query.sort.criteria.first.field.name,
    tableAscending: (query) => query.sort.criteria.first.ascending,
    apply: (cubit, sorts) {
      final values = sorts.isEmpty
          ? [
              const FilterBarSort(FinanceMasterSort.name.name, true),
            ]
          : sorts;
      cubit.setQuery(cubit.state.query.copyWith(
        page: 1,
        sort: SortCriteria.of([
          for (final sort in values)
            SortCriterion(
              FinanceMasterSort.values.byName(sort.key),
              sort.ascending
                  ? SortDirection.ascending
                  : SortDirection.descending,
            ),
        ]),
      ));
    },
    applyTable: (cubit, sort) => cubit.setQuery(
      cubit.state.query.copyWith(
        page: 1,
        sort: SortCriteria.single(
          FinanceMasterSort.values.byName(sort.key),
          direction: sort.ascending
              ? SortDirection.ascending
              : SortDirection.descending,
        ),
      ),
    ),
  ),
  filterControls: (_) => const [],
  activeFilters: (slot) {
    final query = slot.state.query;
    return [
      if (query.active != null)
        FilterBarFilter(
          id: 'active',
          label: FinanceMasterKeys.status,
          value: (query.active!
                  ? FinanceMasterKeys.active
                  : FinanceMasterKeys.inactive)
              .tr(context: slot.context),
          onRemove: () => slot.cubit.setQuery(
            query.copyWith(page: 1, clearActive: true),
          ),
        ),
      if (query.appliesTo != null)
        FilterBarFilter(
          id: 'appliesTo',
          label: FinanceMasterKeys.appliesTo,
          value: financeMasterValueKey(query.appliesTo)
              .tr(context: slot.context),
          onRemove: () => slot.cubit.setQuery(
            query.copyWith(page: 1, clearAppliesTo: true),
          ),
        ),
      if (query.paymentType != null || query.paymentTypeUnset)
        FilterBarFilter(
          id: 'paymentType',
          label: FinanceMasterKeys.paymentType,
          value: financeMasterValueKey(
            query.paymentTypeUnset ? null : query.paymentType,
          ).tr(context: slot.context),
          onRemove: () => slot.cubit.setQuery(
            query.copyWith(page: 1, clearPaymentType: true),
          ),
        ),
    ];
  },
  breadcrumb: (_) => const SizedBox.shrink(),
  capabilities: const CrudCapabilities(
    showAddAction: false,
    duplicate: false,
    bulkSelection: false,
    showRowActions: true,
  ),
  viewModes: const [AppViewMode.cards, AppViewMode.table],
  providersWrapper: (child) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => FinanceMasterStatsCubit(
          sl<FinanceMasterRepository>(),
        )..load(initialKind),
      ),
    ],
    child: child,
  ),
  onMutated: (context) => context.read<FinanceMasterStatsCubit>().refresh(),
  statsBuilder: (slot) => BlocBuilder<
    FinanceMasterStatsCubit,
    FinanceMasterStatsState
  >(
    builder: (context, stats) => FinanceMasterStatsBar(
      kind: slot.state.query.kind,
      query: slot.state.query,
      state: stats,
      onSelected: (key) => slot.cubit.setQuery(
        _queryForStat(slot.state.query, key),
      ),
    ),
  ),
  extraToolbarActions: (slot) => [
    AppTabs(
      selectedIndex: slot.state.query.kind ==
              FinanceMasterKind.expenseCategory
          ? 0
          : 1,
      tabs: const [
        AppTab(
          label: FinanceMasterKeys.expenseCategories,
          child: SizedBox.shrink(),
        ),
        AppTab(
          label: FinanceMasterKeys.paymentReasons,
          child: SizedBox.shrink(),
        ),
      ],
      onChanged: (index) {
        final kind = index == 0
            ? FinanceMasterKind.expenseCategory
            : FinanceMasterKind.paymentReason;
        final query = kind == FinanceMasterKind.expenseCategory
            ? ''
            : 'payment_reason';
        slot.context.go(
          '${FinanceMasterRoutes.categoriesReasons.path}?kind=$query',
        );
      },
    ),
    if (slot.cubit.canManage)
      AppButton(
        slot.cubit.state.query.kind == FinanceMasterKind.expenseCategory
            ? FinanceMasterKeys.addCategory
            : FinanceMasterKeys.addReason,
        icon: AppIcons.add,
        onPressed: () => edit(slot.context, slot.cubit),
      ),
  ],
  dataSection: (data) => CrudDataSection<
    FinanceMasterRow,
    FinanceMasterQuery,
    FinanceMasterCubit
  >(
    data: data,
    labels: const CrudLabels(edit: FinanceMasterKeys.edit),
    icon: AppIcons.cash,
    emptyTitleKey: FinanceMasterKeys.empty,
    emptyDescriptionKey: FinanceMasterKeys.emptyDescription,
    noResultsTitleKey: FinanceMasterKeys.noResults,
    noResultsDescriptionKey: FinanceMasterKeys.emptyDescription,
    columns: [
      DataTableColumn<FinanceMasterRow>(
        labelKey: FinanceMasterKeys.name,
        sortKey: FinanceMasterSort.name.name,
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, row) => AppText.raw(row.name),
      ),
      DataTableColumn<FinanceMasterRow>(
        labelKey: FinanceMasterKeys.code,
        sortKey: FinanceMasterSort.code.name,
        cellBuilder: (_, row) => AppText.raw(
          row.code ?? FinanceMasterKeys.notSet.tr(),
        ),
      ),
      if (data.query.kind == FinanceMasterKind.paymentReason)
        DataTableColumn<FinanceMasterRow>(
          labelKey: FinanceMasterKeys.appliesTo,
          cellBuilder: (_, row) => AppText(
            financeMasterValueKey(row.appliesTo),
          ),
        ),
      if (data.query.kind == FinanceMasterKind.paymentReason)
        DataTableColumn<FinanceMasterRow>(
          labelKey: FinanceMasterKeys.paymentType,
          sortKey: FinanceMasterSort.paymentType.name,
          cellBuilder: (_, row) => AppText(
            financeMasterValueKey(row.paymentType),
          ),
        ),
      DataTableColumn<FinanceMasterRow>(
        labelKey: FinanceMasterKeys.status,
        sortKey: FinanceMasterSort.status.name,
        cellBuilder: (_, row) => AppBadge(
          label: row.active
              ? FinanceMasterKeys.active
              : FinanceMasterKeys.inactive,
          tone: row.active
              ? AppBadgeTone.success
              : AppBadgeTone.neutral,
        ),
      ),
      DataTableColumn<FinanceMasterRow>(
        labelKey: FinanceMasterKeys.glAccount,
        cellBuilder: (_, row) => AppText.raw(
          row.glCode ?? FinanceMasterKeys.notSet.tr(),
        ),
      ),
    ],
    cardBuilder: (_, row) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText.raw(row.name),
        AppText.raw(row.code ?? FinanceMasterKeys.notSet.tr()),
        if (row.appliesTo != null)
          AppText(financeMasterValueKey(row.appliesTo)),
        if (data.query.kind == FinanceMasterKind.paymentReason)
          AppText(financeMasterValueKey(row.paymentType)),
        AppText.raw(row.glCode ?? FinanceMasterKeys.notSet.tr()),
        AppBadge(
          label: row.active
              ? FinanceMasterKeys.active
              : FinanceMasterKeys.inactive,
        ),
      ],
    ),
    extraRowActions: (context, row) {
      final canManage = data.cubit.canManage;
      return [
        AppRowAction(
          icon: AppIcons.edit,
          labelKey: FinanceMasterKeys.edit,
          onPressed: canManage
              ? () => edit(context, data.cubit, row)
              : null,
          disabledReasonKey: canManage ? null : FinanceMasterKeys.readOnly,
        ),
        AppRowAction(
          icon: row.active ? AppIcons.close : AppIcons.check,
          labelKey: row.active
              ? FinanceMasterKeys.deactivate
              : FinanceMasterKeys.activate,
          onPressed: canManage
              ? () => toggle(context, data.cubit, row)
              : null,
          disabledReasonKey: canManage ? null : FinanceMasterKeys.readOnly,
        ),
        const AppRowAction(
          icon: AppIcons.delete,
          labelKey: FinanceMasterKeys.delete,
          onPressed: null,
          destructive: true,
          disabledReasonKey: FinanceMasterKeys.deleteUnavailable,
        ),
      ];
    },
  ),
);

FinanceMasterQuery _queryForStat(
  FinanceMasterQuery current,
  String key,
) {
  final base = current.copyWith(
    page: 1,
    clearActive: true,
    clearAppliesTo: true,
    clearPaymentType: true,
  );
  if (key.startsWith('status:')) {
    return base.copyWith(
      active: switch (key) {
        'status:active' => true,
        'status:inactive' => false,
        _ => null,
      },
    );
  }
  if (key.startsWith('applies:')) {
    return base.copyWith(appliesTo: key.substring('applies:'.length));
  }
  if (key == 'payment:unset') {
    return base.copyWith(paymentTypeUnset: true);
  }
  if (key.startsWith('payment:')) {
    return base.copyWith(
      paymentType: key.substring('payment:'.length),
      paymentTypeUnset: false,
    );
  }
  return base;
}

Future<void> edit(
  BuildContext context,
  FinanceMasterCubit cubit, [
  FinanceMasterRow? row,
]) async {
  if (!cubit.canManage) return;
  await showAppFormDialog<FinanceMasterRow>(
    context,
    (_) => FinanceMasterEditor(cubit: cubit, original: row),
  );
}

Future<void> toggle(
  BuildContext context,
  FinanceMasterCubit cubit,
  FinanceMasterRow row,
) async {
  await showConfirmDialog(
    context,
    titleKey: row.active
        ? FinanceMasterKeys.deactivate
        : FinanceMasterKeys.activate,
    messageKey: FinanceMasterKeys.confirmStatus,
    severity: ConfirmDialogSeverity.warning,
    onConfirm: () async => (await cubit.toggle(row)).fold(
      (failure) => failure.messageKey,
      (_) => null,
    ),
  );
}
