import 'package:accounting_software/app/core/localization/keys/date_picker_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_range_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_count_summary.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expense_review_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expenses_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_review.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_keys.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_review_keys.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_review_cubit.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_review_dialog.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expenses_list_config.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';

part 'sections/expense_review_filters.dart';

class ExpenseReviewPage extends StatelessWidget {
  const ExpenseReviewPage({
    super.key,
    required this.access,
    required this.repository,
    required this.expenses,
    required this.flashMessages,
  });
  final AccessCubit access;
  final ExpenseReviewRepository repository;
  final ExpensesRepository expenses;
  final FlashMessages flashMessages;
  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (context, state) {
      final branch = state.selectedBranchId;
      if (branch == null || !ExpenseReviewAccess.canRead(access, branch)) {
        return FinanceAccessPage(
          titleKey: ExpenseReviewKeys.title,
          access: access,
        );
      }
      return BlocProvider.value(
        value: access,
        child: CrudListScreen(
          key: ValueKey(state),
          config: _config(
            () => ExpenseReviewCubit(
              repository,
              expenses,
              access,
              branch,
              flashMessages,
            ),
          ),
        ),
      );
    },
  );
}

CrudListConfig<
  ExpenseReview,
  ReviewQuery,
  ExpenseReviewCubit,
  PagedMutationKind
>
_config(ExpenseReviewCubit Function() createCubit) => CrudListConfig(
  screenId: 'finance.expenses.review',
  titleKey: ExpenseReviewKeys.title,
  manageAccess: ExpenseReviewAccess.accountingManage,
  searchHintKey: ExpenseKeys.searchDocuments,
  addLabelKey: ExpenseReviewKeys.title,
  createCubit: createCubit,
  rowId: (row) => row.id,
  itemLabel: (row) => row.reference ?? row.category,
  capabilities: const CrudCapabilities(
    showAddAction: false,
    showRowActions: false,
    duplicate: false,
    bulkSelection: false,
  ),
  viewModes: const [AppViewMode.table, AppViewMode.cards],
  breadcrumb: (_) => const FinanceBreadcrumb(section: ExpenseReviewKeys.title),
  sort: _reviewSortConfig,
  statsBuilder: _reviewCounts,
  filterControls: _reviewFilters,
  activeFilters: _reviewChips,
  onPageSizeChanged: (cubit, size) => cubit.setPageSize(size),
  dataSection: (data) => AppMoneyDisplayBatch(
    amounts: const [],
    kind: AppMoneyBatchKind.book,
    child: CrudDataSection<ExpenseReview, ReviewQuery, ExpenseReviewCubit>(
      data: data,
      labels: const CrudLabels(edit: ExpenseReviewKeys.mark),
      icon: AppIcons.payment,
      emptyTitleKey: ExpenseReviewKeys.empty,
      emptyDescriptionKey: ExpenseReviewKeys.emptyDescription,
      noResultsTitleKey: ExpenseReviewKeys.empty,
      noResultsDescriptionKey: ExpenseReviewKeys.emptyDescription,
      columns: [
        DataTableColumn(
          labelKey: ExpenseReviewKeys.cashier,
          priority: DataTableColumnPriority.primary,
          cellBuilder: (_, row) => expenseText(row.cashier),
        ),
        DataTableColumn(
          labelKey: ExpenseReviewKeys.session,
          cellBuilder: (_, row) => AppDateText(value: row.sessionOpened),
        ),
        DataTableColumn(
          labelKey: ExpenseKeys.category,
          cellBuilder: (_, row) => expenseText(row.category),
        ),
        DataTableColumn(
          labelKey: ExpenseKeys.date,
          sortKey: 'date',
          cellBuilder: (_, row) => AppDateText(value: row.date, dateOnly: true),
        ),
        DataTableColumn(
          labelKey: ExpenseKeys.amount,
          sortKey: 'amount',
          numeric: true,
          cellBuilder: (_, row) => _amount(row),
        ),
        DataTableColumn(
          labelKey: ExpenseKeys.status,
          cellBuilder: (_, row) => _badge(row),
        ),
        if (data.query.reviewed) ...[
          DataTableColumn(
            labelKey: ExpenseReviewKeys.reviewer,
            cellBuilder: (_, row) => expenseText(row.reviewer),
          ),
          DataTableColumn(
            labelKey: ExpenseReviewKeys.reviewedAt,
            cellBuilder: (_, row) => AppDateText(value: row.reviewedAt),
          ),
        ],
      ],
      cardBuilder: (_, row) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          expenseText(row.cashier),
          expenseText(row.category),
          _amount(row),
          AppDateText(value: row.date, dateOnly: true),
          _badge(row),
          if (row.sessionOpened != null) AppDateText(value: row.sessionOpened),
          if (row.reviewed) ...[
            expenseText(row.reviewer),
            AppDateText(value: row.reviewedAt),
          ],
        ],
      ),
      onRowTap: (row) async {
        final context = data.context;
        if (context == null) return;
        await context.push('/finance/expenses/${row.id}');
        if (!data.cubit.isClosed) await data.cubit.refresh();
      },
      extraRowActions: (context, row) => [
        if (data.cubit.canMark(row))
          AppRowAction(
            icon: AppIcons.check,
            labelKey: ExpenseReviewKeys.mark,
            onPressed: () => showExpenseReviewDialog(context, data.cubit, row),
          ),
      ],
    ),
  ),
);
Widget _amount(ExpenseReview row) => AppBatchedMoneyText.resolved(
  money: row.money,
  currency: row.currency.display,
);
Widget _badge(ExpenseReview row) => AppBadge(
  label: row.reviewed ? ExpenseReviewKeys.reviewed : ExpenseReviewKeys.pending,
  tone: row.reviewed ? AppBadgeTone.success : AppBadgeTone.warning,
);
