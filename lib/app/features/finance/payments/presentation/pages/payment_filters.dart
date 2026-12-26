part of 'payment_vouchers_screen.dart';

List<Widget> _filters(CrudSlotContext<V, Q, C> s) {
  final c = s.cubit, q = s.state.query;
  final branches = s.context
      .watch<AccessCubit>()
      .state
      .snapshot!
      .viewableBranches;
  Widget choose<T extends Enum>(
    K key,
    List<T> values,
    T current,
    ValueChanged<T> update,
  ) => SearchableDropdown<T>(
    labelKey: key,
    options: values.skip(1).toList(),
    optionLabel: (v) => _label(v).tr(context: s.context),
    value: current == values.first ? null : current,
    onChanged: (v) => update(v ?? values.first),
    mode: SearchableDropdownMode.panel,
    searchable: false,
  );
  return [
    choose(K.type, PaymentVoucherTypeFilter.values, q.type, c.setType),
    choose(K.status, PaymentVoucherStatusFilter.values, q.status, c.setStatus),
    _LookupFilter(c, q.partyId, K.party, c.setParty),
    paymentPicker(
      s.context,
      K.branch,
      {for (final b in branches) b.id: b.name},
      q.branchId,
      c.setBranch,
    ),
    _LookupFilter(c, q.financialAccountId, K.account, c.setFinancialAccount),
    AppDatePickerField(
      label: K.from,
      clearable: true,
      value: q.dateFrom,
      lastDate: q.dateTo,
      onChanged: (v) => c.setDates(from: v, to: q.dateTo),
    ),
    AppDatePickerField(
      label: K.to,
      clearable: true,
      value: q.dateTo,
      firstDate: q.dateFrom,
      onChanged: (v) => c.setDates(from: q.dateFrom, to: v),
    ),
  ];
}

Widget paymentPicker(
  BuildContext context,
  K key,
  Map<int, String> names,
  int? value,
  ValueChanged<int?> change, {
  bool enabled = true,
  K? error,
}) => CoreEntityPickerField<int>(
  label: key.tr(context: context),
  enabled: enabled,
  errorText: error?.tr(context: context),
  options: [
    for (final e in names.entries)
      AppEntityOption(value: e.key, label: e.value),
  ],
  selected: [if (value != null) value],
  onChanged: (v) => change(v.firstOrNull),
);

class _LookupFilter extends StatelessWidget {
  const _LookupFilter(this.c, this.value, this.label, this.change);
  final C c;
  final int? value;
  final K label;
  final ValueChanged<int?> change;
  @override
  Widget build(BuildContext context) => FutureBuilder<PaymentLookups>(
    future: c.lookups,
    builder: (context, s) {
      if (s.hasError) return const AppText(ErrorKeys.server);
      final data = s.data;
      return paymentPicker(
        context,
        label,
        (label == K.party ? data?.parties : data?.accounts) ?? {},
        value,
        change,
        enabled: data != null,
      );
    },
  );
}

List<FilterBarFilter> _active(CrudSlotContext<V, Q, C> slot) {
  final q = slot.state.query, c = slot.cubit;
  FilterBarFilter chip(K key, String value, VoidCallback remove) =>
      FilterBarFilter(id: key.name, label: key, value: value, onRemove: remove);
  return [
    if (q.type != PaymentVoucherTypeFilter.all)
      chip(
        K.type,
        _label(q.type).tr(context: slot.context),
        () => c.setType(PaymentVoucherTypeFilter.all),
      ),
    if (q.status != PaymentVoucherStatusFilter.all)
      chip(
        K.status,
        _label(q.status).tr(context: slot.context),
        () => c.setStatus(PaymentVoucherStatusFilter.all),
      ),
    if (q.dateFrom case final date?)
      chip(
        K.from,
        date.toIso8601String().split('T').first,
        () => c.setDates(to: q.dateTo),
      ),
    if (q.dateTo case final date?)
      chip(
        K.to,
        date.toIso8601String().split('T').first,
        () => c.setDates(from: q.dateFrom),
      ),
    if (q.branchId != null)
      chip(
        K.branch,
        slot.context
                .read<AccessCubit>()
                .state
                .snapshot!
                .viewableBranches
                .where((b) => b.id == q.branchId)
                .firstOrNull
                ?.name ??
            '',
        () => c.setBranch(null),
      ),
    if (q.partyId != null)
      chip(
        K.party,
        c.filterNames?.parties[q.partyId] ?? '',
        () => c.setParty(null),
      ),
    if (q.financialAccountId != null)
      chip(
        K.account,
        c.filterNames?.accounts[q.financialAccountId] ?? '',
        () => c.setFinancialAccount(null),
      ),
  ];
}

Widget _voucherCounts(CrudSlotContext<V, Q, C> slot) {
  final query = slot.state.query;
  final draft = query.status == PaymentVoucherStatusFilter.draft;
  return FinanceCountSummary(
    requestKey: (
      query.branchId,
      query.search,
      query.partyId,
      query.financialAccountId,
      query.type,
      query.dateFrom,
      query.dateTo,
    ),
    totalLabel: K.title,
    draftLabel: K.draft,
    total: slot.state.result?.totalCount,
    loading: slot.state.isInitialLoading,
    refreshing: slot.state.isRefreshing,
    draftSelected: draft,
    loadDraftCount: () async {
      final result = await slot.cubit.fetch(
        query.copyWith(
          status: PaymentVoucherStatusFilter.draft,
          page: 1,
          pageSize: 1,
        ),
      );
      return result.fold((_) => null, (page) => page.totalCount);
    },
    toggleDraft: () => slot.cubit.setStatus(
      draft ? PaymentVoucherStatusFilter.all : PaymentVoucherStatusFilter.draft,
    ),
  );
}
