part of '../expenses_list_config.dart';

List<Widget> _filters(_Slot slot, ExpenseLookups lookups) {
  final q = slot.state.query;
  return [
    AppDateRangeField(
      label: ExpenseKeys.date,
      value: q.date == null
          ? null
          : DateTimeRange(start: q.date!, end: q.dateThrough ?? q.date!),
      onChanged: (range) => slot.cubit.setQuery(
        range == null
            ? q.copyWith(page: 1, clearDate: true)
            : q.copyWith(page: 1, date: range.start, dateThrough: range.end),
      ),
    ),
    _optionFilter(
      slot,
      ExpenseKeys.category,
      lookups.categories,
      q.categoryId,
      (id) => slot.cubit.setQuery(
        q.copyWith(page: 1, categoryId: id, clearCategory: id == null),
      ),
    ),
    _optionFilter(
      slot,
      ExpenseKeys.account,
      lookups.accounts,
      q.accountId,
      (id) => slot.cubit.setQuery(
        q.copyWith(page: 1, accountId: id, clearAccount: id == null),
      ),
    ),
    CoreEntityPickerField<String>(
      label: ExpenseKeys.status.tr(context: slot.context),
      selected: q.status == null ? const [] : [q.status!],
      options: [
        for (final status in ['DRAFT', 'POSTED', 'REVERSED'])
          AppEntityOption(
            value: status,
            label: ExpenseKeys.statusKey(status).tr(context: slot.context),
          ),
      ],
      onChanged: (values) => slot.cubit.setQuery(
        q.copyWith(
          page: 1,
          status: values.firstOrNull,
          clearStatus: values.isEmpty,
          unreviewed: false,
        ),
      ),
    ),
  ];
}

Widget _optionFilter(
  _Slot slot,
  ExpenseKeys key,
  List<ExpenseOption> options,
  int? id,
  ValueChanged<int?> onChanged,
) => CoreEntityPickerField<int>(
  label: key.tr(context: slot.context),
  selected: id == null ? const [] : [id],
  options: [
    for (final option in options)
      AppEntityOption(value: option.id, label: option.name),
  ],
  onChanged: (values) => onChanged(values.firstOrNull),
);

List<FilterBarFilter> _chips(_Slot slot, ExpenseLookups lookups) {
  final q = slot.state.query;
  String label(List<ExpenseOption> options, int? id) =>
      options.where((o) => o.id == id).firstOrNull?.name ??
      CommonKeys.noValue.tr(context: slot.context);
  return [
    if (q.categoryId != null)
      FilterBarFilter(
        id: 'category',
        label: ExpenseKeys.category,
        value: label(lookups.categories, q.categoryId),
        onRemove: () =>
            slot.cubit.setQuery(q.copyWith(page: 1, clearCategory: true)),
      ),
    if (q.accountId != null)
      FilterBarFilter(
        id: 'account',
        label: ExpenseKeys.account,
        value: label(lookups.accounts, q.accountId),
        onRemove: () =>
            slot.cubit.setQuery(q.copyWith(page: 1, clearAccount: true)),
      ),
    if (q.status != null)
      FilterBarFilter(
        id: 'status',
        label: ExpenseKeys.status,
        value: ExpenseKeys.statusKey(q.status!).tr(context: slot.context),
        onRemove: () =>
            slot.cubit.setQuery(q.copyWith(page: 1, clearStatus: true)),
      ),
    if (q.unreviewed)
      FilterBarFilter(
        id: 'unreviewed',
        label: ExpenseKeys.unreviewed,
        value: ExpenseKeys.posted.tr(context: slot.context),
        onRemove: () =>
            slot.cubit.setQuery(q.copyWith(page: 1, unreviewed: false)),
      ),
    if (q.date != null)
      FilterBarFilter(
        id: 'date',
        label: ExpenseKeys.date,
        value: _expenseDateLabel(slot.context, q.date!, q.dateThrough),
        onRemove: () =>
            slot.cubit.setQuery(q.copyWith(page: 1, clearDate: true)),
      ),
  ];
}

enum _ExpenseCount { draft, posted, unreviewed }

Widget _expenseCounts(_Slot slot) {
  final query = slot.state.query;
  final selected = query.unreviewed
      ? _ExpenseCount.unreviewed
      : switch (query.status) {
          'DRAFT' => _ExpenseCount.draft,
          'POSTED' => _ExpenseCount.posted,
          _ => null,
        };
  return ListQueryStats<_ExpenseCount>(
    requestKey: (
      slot.cubit,
      query.search,
      query.categoryId,
      query.accountId,
      query.date,
      query.dateThrough,
    ),
    refreshing: slot.state.isRefreshing,
    selected: selected,
    items: const [
      StatItem(
        labelKey: ExpenseKeys.draft,
        value: null,
        icon: AppIcons.edit,
        tone: AppBadgeTone.warning,
        filter: _ExpenseCount.draft,
      ),
      StatItem(
        labelKey: ExpenseKeys.posted,
        value: null,
        icon: AppIcons.check,
        tone: AppBadgeTone.success,
        filter: _ExpenseCount.posted,
      ),
      StatItem(
        labelKey: ExpenseKeys.unreviewed,
        value: null,
        icon: AppIcons.checklist,
        tone: AppBadgeTone.info,
        filter: _ExpenseCount.unreviewed,
      ),
    ],
    loadCounts: () => slot.cubit.counts(query),
    onSelected: (filter) => slot.cubit.setQuery(
      query.copyWith(
        page: 1,
        status: filter == _ExpenseCount.draft ? 'DRAFT' : 'POSTED',
        clearStatus: filter == selected || filter == _ExpenseCount.unreviewed,
        unreviewed: filter != selected && filter == _ExpenseCount.unreviewed,
      ),
    ),
  );
}

String _expenseDateLabel(BuildContext context, DateTime start, DateTime? end) {
  final dates = MaterialLocalizations.of(context);
  final from = dates.formatCompactDate(start);
  return end == null || start == end
      ? from
      : DatePickerKeys.rangeValue.tr(
          context: context,
          namedArgs: {'start': from, 'end': dates.formatCompactDate(end)},
        );
}
