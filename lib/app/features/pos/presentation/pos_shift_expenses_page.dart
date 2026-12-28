import 'package:dartz/dartz.dart' show Unit;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import '../data/pos_repository.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_list_query.dart';
import '../domain/pos_read_records.dart';
import 'pos_read_list_cubit.dart';
import 'routing/pos_routes.dart';

class PosShiftExpensesPage extends StatelessWidget {
  const PosShiftExpensesPage({
    super.key,
    required this.session,
    required this.repository,
    required this.messages,
  });
  final int session;
  final PosRepository repository;
  final FlashMessages messages;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child:
          CrudListScreen<
            PosShiftExpenseRecord,
            PosListQuery,
            PosReadListCubit<PosShiftExpenseRecord>,
            Unit
          >(
            config:
                CrudListConfig<
                  PosShiftExpenseRecord,
                  PosListQuery,
                  PosReadListCubit<PosShiftExpenseRecord>,
                  Unit
                >(
                  screenId: 'pos.shift.expenses',
                  titleKey: PosKeys.shiftExpenses,
                  manageAccess: const Permission('finance.expenses'),
                  searchHintKey: PosKeys.expenseSearch,
                  addLabelKey: PosKeys.shiftExpenses,
                  createCubit: () => PosReadListCubit<PosShiftExpenseRecord>(
                    query: const PosListQuery(sort: PosListSort.date),
                    messages: messages,
                    loadPage: (query) async {
                      final json = await repository
                          .rpc('pos_my_shift_expenses', {
                            'p_session': session,
                            'p_search': query.search,
                            'p_sort': query.order,
                            'p_limit': query.pageSize,
                            'p_offset': query.offset,
                          });
                      final page = posReadPage(
                        json,
                        query,
                        PosShiftExpenseRecord.fromJson,
                      );
                      return (
                        page: page,
                        counts: [
                          page.totalCount,
                          json['unreviewed_count'] as int,
                        ],
                      );
                    },
                  ),
                  rowId: (row) => row.id,
                  itemLabel: (row) => row.reference ?? row.category,
                  capabilities: const CrudCapabilities(
                    showAddAction: false,
                    showRowActions: false,
                    duplicate: false,
                    bulkSelection: false,
                  ),
                  viewModes: const [AppViewMode.table, AppViewMode.cards],
                  breadcrumb: (context) => AppBreadcrumb(
                    items: [
                      AppBreadcrumbItem(
                        label: PosKeys.backToSale,
                        onTap: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(PosRoutes.sale.path);
                          }
                        },
                      ),
                      const AppBreadcrumbItem(label: PosKeys.shiftExpenses),
                    ],
                  ),
                  statsBuilder: (slot) => ListQueryStats<PosKeys>(
                    requestKey: (
                      slot.cubit,
                      slot.state.query.copyWith(pageSize: 1),
                    ),
                    refreshing: slot.state.isRefreshing,
                    items: const [
                      StatItem(
                        labelKey: PosKeys.shiftExpenses,
                        value: null,
                        icon: AppIcons.sale,
                        tone: AppBadgeTone.neutral,
                      ),
                      StatItem(
                        labelKey: PosKeys.expensePending,
                        value: null,
                        icon: AppIcons.payment,
                        tone: AppBadgeTone.warning,
                      ),
                    ],
                    loadCounts: () => slot.cubit.counts(slot.state.query),
                  ),
                  sort: posListSort<PosShiftExpenseRecord>(const [
                    FilterBarSortOption(key: 'date', label: PosKeys.shiftDate),
                    FilterBarSortOption(
                      key: 'reference',
                      label: PosKeys.expenseReference,
                    ),
                  ], PosListSort.date),
                  filterControls: (_) => const [],
                  activeFilters: (_) => const [],
                  onPageSizeChanged: (cubit, size) =>
                      cubit.apply(cubit.state.query.copyWith(pageSize: size)),
                  dataSection: _expenses,
                ),
          ),
    ),
  );
}

Widget _expenses(
  CrudDataContext<
    PosShiftExpenseRecord,
    PosListQuery,
    PosReadListCubit<PosShiftExpenseRecord>
  >
  data,
) =>
    CrudDataSection<
      PosShiftExpenseRecord,
      PosListQuery,
      PosReadListCubit<PosShiftExpenseRecord>
    >(
      data: data,
      labels: const CrudLabels(edit: PosKeys.expenseReference),
      icon: AppIcons.payment,
      emptyTitleKey: PosKeys.noShiftExpenses,
      emptyDescriptionKey: PosKeys.noShiftExpenses,
      noResultsTitleKey: PosKeys.noMatchingExpenses,
      noResultsDescriptionKey: PosKeys.expenseSearch,
      columns: [
        DataTableColumn(
          labelKey: PosKeys.expenseReference,
          sortKey: 'reference',
          priority: DataTableColumnPriority.primary,
          cellBuilder: (_, row) => ValueOrDash(value: row.reference),
        ),
        DataTableColumn(
          labelKey: PosKeys.expenseCategory,
          cellBuilder: (_, row) => AppText.raw(row.category),
        ),
        DataTableColumn(
          labelKey: PosKeys.shiftDate,
          sortKey: 'date',
          cellBuilder: (_, row) => AppDateText(value: row.date),
        ),
        DataTableColumn(
          labelKey: PosKeys.amount,
          numeric: true,
          cellBuilder: (_, row) => _expenseAmount(row),
        ),
        DataTableColumn(
          labelKey: PosKeys.shiftStatus,
          cellBuilder: (_, row) => _expenseStatus(row),
        ),
      ],
      cardBuilder: (context, row) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: context.ui.spacing.xs,
        children: [
          ValueOrDash(value: row.reference),
          AppText.raw(row.category),
          AppDateText(value: row.date),
          _expenseAmount(row),
          _expenseStatus(row),
        ],
      ),
    );

Widget _expenseAmount(PosShiftExpenseRecord row) =>
    AppBatchedMoneyText.resolved(money: row.amount, currency: row.currency);

Widget _expenseStatus(PosShiftExpenseRecord row) => AppBadge(
  label: switch (row.status) {
    'REVIEWED' => PosKeys.expenseReviewed,
    'REVERSED' => PosKeys.expenseReversed,
    _ => PosKeys.expensePending,
  },
);
