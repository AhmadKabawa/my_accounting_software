import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_stats_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';

import '../domain/deferred_expense.dart';
import '../domain/deferred_expense_query.dart';
import 'deferred_expense_cubit.dart';
import 'deferred_expense_form.dart';
import 'deferred_expense_keys.dart';
import 'deferred_expense_list_cubit.dart';
import 'deferred_expense_page.dart';

part 'deferred_expense_data_section.dart';

typedef _K = DeferredExpenseKeys;
typedef _Slot =
    CrudSlotContext<
      DeferredExpense,
      DeferredExpenseQuery,
      DeferredExpenseListCubit
    >;

CrudListConfig<
  DeferredExpense,
  DeferredExpenseQuery,
  DeferredExpenseListCubit,
  PagedMutationKind
>
deferredExpenseListConfig(DeferredExpenseListCubit Function() create) =>
    CrudListConfig(
      screenId: 'finance.deferredExpenses',
      titleKey: _K.title,
      searchHintKey: _K.search,
      manageAccess: DeferredExpensePage.accrue,
      addLabelKey: _K.newAccrual,
      createCubit: create,
      rowId: (row) => row.id,
      itemLabel: (row) => row.name,
      capabilities: const CrudCapabilities(
        showRowActions: false,
        duplicate: false,
        bulkSelection: false,
      ),
      viewModes: const [AppViewMode.table, AppViewMode.cards],
      breadcrumb: (_) => const FinanceBreadcrumb(section: _K.title),
      filterControls: (_) => const [],
      activeFilters: (_) => const [],
      addEnabled: (slot) =>
          slot.cubit.batch != null &&
          slot.context.watch<AccessCubit>().canOperate(
            DeferredExpensePage.accrue,
          ),
      onAdd: (context) =>
          _edit(context, context.read<DeferredExpenseListCubit>()),
      statsBuilder: _stats,
      onPageSizeChanged: (cubit, size) =>
          cubit.change(cubit.state.query.copyWith(page: 1, pageSize: size)),
      sort: CrudSortConfig(
        options: const [
          FilterBarSortOption(key: 'date', label: _K.date),
          FilterBarSortOption(key: 'document', label: _K.document),
          FilterBarSortOption(key: 'status', label: _K.status),
        ],
        maxSorts: 1,
        tableKey: (q) => q.sort.name,
        tableAscending: (q) => q.ascending,
        current: (q) => [FilterBarSort(q.sort.name, q.ascending)],
        apply: (c, sorts) =>
            _sort(c, sorts.firstOrNull?.key, sorts.firstOrNull?.ascending),
        applyTable: (c, sort) => _sort(c, sort.key, sort.ascending),
      ),
      dataSection: _data,
    );

void _sort(DeferredExpenseListCubit c, String? key, bool? ascending) =>
    c.change(
      c.state.query.copyWith(
        page: 1,
        sort: DeferredExpenseSort.values.byName(key ?? 'date'),
        ascending: ascending ?? false,
      ),
    );

Widget _stats(_Slot slot) {
  final q = slot.state.query;
  return ListStatsBar<DeferredExpenseFilter>.standard(
    loading: slot.state.status == PagedListStatus.loading,
    selected: q.filter,
    onSelected: (filter) => slot.cubit.change(
      q.copyWith(page: 1, filter: filter, clearFilter: filter == q.filter),
    ),
    items: [
      StatItem(
        labelKey: _K.outstanding,
        value: slot.cubit.batch?.openCount?.toString(),
        icon: AppIcons.payment,
        tone: AppBadgeTone.warning,
        filter: DeferredExpenseFilter.open,
      ),
      StatItem(
        labelKey: _K.settled,
        value: slot.cubit.batch?.settledCount?.toString(),
        icon: AppIcons.check,
        tone: AppBadgeTone.success,
        filter: DeferredExpenseFilter.settled,
      ),
    ],
  );
}
