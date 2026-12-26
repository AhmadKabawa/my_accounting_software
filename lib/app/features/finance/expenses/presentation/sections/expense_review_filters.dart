part of '../expense_review_page.dart';

typedef _ReviewSlot =
    CrudSlotContext<ExpenseReview, ReviewQuery, ExpenseReviewCubit>;

final _reviewSortConfig = CrudSortConfig<ReviewQuery, ExpenseReviewCubit>(
  options: const [
    FilterBarSortOption(key: 'date', label: ExpenseKeys.date),
    FilterBarSortOption(key: 'reference', label: ExpenseKeys.reference),
    FilterBarSortOption(key: 'amount', label: ExpenseKeys.amountByCurrency),
  ],
  maxSorts: 1,
  current: (query) => [FilterBarSort(query.sort.name, query.ascending)],
  tableKey: (query) => query.sort.name,
  tableAscending: (query) => query.ascending,
  apply: (cubit, sorts) => _applyReviewSort(
    cubit,
    sorts.firstOrNull?.key,
    sorts.firstOrNull?.ascending ?? false,
  ),
  applyTable: (cubit, sort) =>
      _applyReviewSort(cubit, sort.key, sort.ascending),
);

void _applyReviewSort(ExpenseReviewCubit cubit, String? key, bool ascending) =>
    cubit.setQuery(
      cubit.state.query.copyWith(
        page: 1,
        ascending: ascending,
        sort: switch (key) {
          'amount' => ExpenseSort.amount,
          'reference' => ExpenseSort.reference,
          _ => ExpenseSort.date,
        },
      ),
    );

List<Widget> _reviewFilters(_ReviewSlot slot) {
  final query = slot.state.query;
  return [
    AppDateRangeField(
      label: ExpenseKeys.date,
      value: query.start == null
          ? null
          : DateTimeRange(start: query.start!, end: query.end ?? query.start!),
      onChanged: (range) => slot.cubit.setQuery(
        query.copyWith(
          page: 1,
          clearRange: range == null,
          start: range?.start,
          end: range?.end,
        ),
      ),
    ),
    CoreEntityPickerField<bool>(
      label: ExpenseKeys.status.tr(context: slot.context),
      selected: [slot.state.query.reviewed],
      clearable: false,
      options: [
        AppEntityOption(
          value: false,
          label: ExpenseReviewKeys.pending.tr(context: slot.context),
        ),
        AppEntityOption(
          value: true,
          label: ExpenseReviewKeys.reviewed.tr(context: slot.context),
        ),
      ],
      onChanged: (values) {
        if (values.isNotEmpty) slot.cubit.setReviewed(values.single);
      },
    ),
  ];
}

List<FilterBarFilter> _reviewChips(_ReviewSlot slot) {
  final query = slot.state.query;
  final dates = MaterialLocalizations.of(slot.context);
  return [
    if (query.start != null)
      FilterBarFilter(
        id: 'date',
        label: ExpenseKeys.date,
        value: DatePickerKeys.rangeValue.tr(
          context: slot.context,
          namedArgs: {
            'start': dates.formatCompactDate(query.start!),
            'end': dates.formatCompactDate(query.end ?? query.start!),
          },
        ),
        onRemove: () =>
            slot.cubit.setQuery(query.copyWith(clearRange: true, page: 1)),
      ),
  ];
}

Widget _reviewCounts(_ReviewSlot slot) {
  final query = slot.state.query;
  return FinanceCountSummary(
    requestKey: (
      slot.cubit.branch,
      query.search,
      query.start,
      query.end,
      query.reviewed,
    ),
    totalLabel: query.reviewed
        ? ExpenseReviewKeys.reviewed
        : ExpenseReviewKeys.pending,
    draftLabel: query.reviewed
        ? ExpenseReviewKeys.pending
        : ExpenseReviewKeys.reviewed,
    total: slot.state.result?.totalCount,
    loading: slot.state.isInitialLoading,
    refreshing: slot.state.isRefreshing,
    draftSelected: false,
    loadDraftCount: () async {
      final result = await slot.cubit.fetch(
        query.copyWith(reviewed: !query.reviewed, page: 1, pageSize: 1),
      );
      return result.fold((_) => null, (page) => page.totalCount);
    },
    toggleDraft: () => slot.cubit.setReviewed(!query.reviewed),
  );
}
