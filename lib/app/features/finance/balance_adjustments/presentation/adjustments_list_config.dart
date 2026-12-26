import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';
import '../domain/adjustment_access.dart';
import '../domain/adjustment_query.dart';
import '../domain/balance_adjustment.dart';
import 'adjustment_editor.dart';
import 'adjustment_keys.dart';
import 'adjustment_options_cubit.dart';
import 'adjustments_cubit.dart';
import 'adjustments_filters.dart';
import 'adjustments_data_section.dart';

typedef AdjustmentSlot =
    CrudSlotContext<BalanceAdjustment, AdjustmentQuery, AdjustmentsCubit>;

CrudListConfig<
  BalanceAdjustment,
  AdjustmentQuery,
  AdjustmentsCubit,
  PagedMutationKind
>
adjustmentsListConfig(
  AdjustmentsCubit Function() createCubit,
  AdjustmentOptionsReady options,
) => CrudListConfig(
  screenId: 'finance.balanceAdjustments',
  titleKey: AdjustmentKeys.title,
  manageAccess: AdjustmentAccess.manage,
  searchHintKey: AdjustmentKeys.search,
  addLabelKey: AdjustmentKeys.add,
  createCubit: createCubit,
  rowId: (r) => r.id,
  itemLabel: (r) => r.number,
  capabilities: const CrudCapabilities(
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  addEnabled: (slot) => slot.cubit.canWrite,
  onAdd: (context) async {
    final cubit = context.read<AdjustmentsCubit>();
    final changed = await showAdjustmentEditor(
      context,
      access: cubit.access,
      repository: cubit.repository,
      lookups: cubit.lookups,
      partyId: cubit.state.query.partyId,
      currencyId: cubit.state.query.currencyId,
    );
    if (changed == true && !cubit.isClosed) await cubit.refresh();
  },
  breadcrumb: (_) => const FinanceBreadcrumb(section: AdjustmentKeys.title),
  headerExtras: (_) => [const AppText(AdjustmentKeys.nativeOnly)],
  sort: CrudSortConfig(
    options: const [
      FilterBarSortOption(key: 'date', label: AdjustmentKeys.date),
      FilterBarSortOption(key: 'number', label: AdjustmentKeys.number),
      FilterBarSortOption(
        key: 'amount',
        label: AdjustmentKeys.amountByCurrency,
      ),
      FilterBarSortOption(key: 'status', label: AdjustmentKeys.status),
    ],
    maxSorts: 1,
    current: (q) => [FilterBarSort(q.sort.name, q.ascending)],
    tableKey: (q) => q.sort.name,
    tableAscending: (q) => q.ascending,
    apply: (cubit, sorts) => cubit.setQuery(
      cubit.state.query.copyWith(
        page: 1,
        sort: sorts.isEmpty
            ? AdjustmentSort.date
            : AdjustmentSort.values.byName(sorts.first.key),
        ascending: sorts.firstOrNull?.ascending ?? false,
      ),
    ),
    applyTable: (cubit, sort) => cubit.setQuery(
      cubit.state.query.copyWith(
        page: 1,
        sort: AdjustmentSort.values.byName(sort.key),
        ascending: sort.ascending,
      ),
    ),
  ),
  statsBuilder: _stats,
  filterControls: (slot) => adjustmentFilters(slot, options),
  activeFilters: (slot) => adjustmentChips(slot, options),
  onPageSizeChanged: (cubit, size) =>
      cubit.setQuery(cubit.state.query.copyWith(page: 1, pageSize: size)),
  dataSection: adjustmentsDataSection,
);

Widget _stats(AdjustmentSlot slot) {
  final q = slot.state.query;
  return ListQueryStats<String>(
    requestKey: (
      slot.cubit,
      q.search,
      q.partyId,
      q.currencyId,
      q.side,
      q.from,
      q.through,
    ),
    refreshing: slot.state.isRefreshing,
    selected: q.status ?? 'ALL',
    onSelected: slot.cubit.setStatus,
    items: const [
      StatItem(
        labelKey: AdjustmentKeys.all,
        value: null,
        icon: AppIcons.payment,
        tone: AppBadgeTone.info,
        filter: 'ALL',
      ),
      StatItem(
        labelKey: AdjustmentKeys.draft,
        value: null,
        icon: AppIcons.payment,
        tone: AppBadgeTone.neutral,
        filter: 'DRAFT',
      ),
      StatItem(
        labelKey: AdjustmentKeys.posted,
        value: null,
        icon: AppIcons.payment,
        tone: AppBadgeTone.success,
        filter: 'POSTED',
      ),
      StatItem(
        labelKey: AdjustmentKeys.reversed,
        value: null,
        icon: AppIcons.payment,
        tone: AppBadgeTone.info,
        filter: 'REVERSED',
      ),
    ],
    loadCounts: () => slot.cubit.countRows(q),
  );
}
