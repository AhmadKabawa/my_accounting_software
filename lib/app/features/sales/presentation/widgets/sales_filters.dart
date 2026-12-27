import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_range_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/domain/sales_query.dart';
import 'package:accounting_software/app/features/sales/presentation/cubit/sales_list_cubit.dart';
import 'package:accounting_software/app/features/sales/presentation/localization/sales_keys.dart';
import 'sales_values.dart';

typedef SalesSlot =
    CrudSlotContext<SalesHistoryRow, SalesQuery, SalesListCubit>;

AppKey _label(SalesFilter filter) => switch (filter) {
  SalesFilter.branch => SalesKeys.branch,
  SalesFilter.customer => SalesKeys.customer,
  SalesFilter.cashier => SalesKeys.cashier,
  SalesFilter.session => SalesKeys.shift,
  SalesFilter.payment => SalesKeys.paymentStatus,
};

List<Widget> salesFilters(SalesSlot slot) {
  final query = slot.state.query;
  return [
    AppDateRangeField.openEnded(
      start: query.from,
      end: query.to,
      onDatesChanged: (start, end) =>
          slot.cubit.applyQueryAndLoad(query.withDates(start, end)),
    ),
    for (final filter in SalesFilter.values)
      if (!query.returns || filter != SalesFilter.payment)
        _SalesPicker(
          key: ValueKey(filter),
          filter: filter,
          returns: query.returns,
          cubit: slot.cubit,
          selected: query.filters[filter],
          onChanged: (value) =>
              slot.cubit.applyQueryAndLoad(query.withFilter(filter, value)),
        ),
  ];
}

List<FilterBarFilter> salesFilterChips(SalesSlot slot) {
  final query = slot.state.query;
  return [
    for (final entry in query.filters.entries)
      FilterBarFilter(
        id: entry.key.name,
        label: _label(entry.key),
        value: entry.key == SalesFilter.payment
            ? paymentLabel(entry.value.id).tr(context: slot.context)
            : entry.value.label,
        onRemove: () =>
            slot.cubit.applyQueryAndLoad(query.withFilter(entry.key, null)),
      ),
    if (query.from case final date?)
      FilterBarFilter(
        id: 'from',
        label: SalesKeys.dateFrom,
        value: DateOnly.format(slot.context, date),
        onRemove: () =>
            slot.cubit.applyQueryAndLoad(query.withDates(null, query.to)),
      ),
    if (query.to case final date?)
      FilterBarFilter(
        id: 'until',
        label: SalesKeys.dateTo,
        value: DateOnly.format(slot.context, date),
        onRemove: () =>
            slot.cubit.applyQueryAndLoad(query.withDates(query.from, null)),
      ),
  ];
}

class _SalesPicker extends StatefulWidget {
  const _SalesPicker({
    super.key,
    required this.filter,
    required this.returns,
    required this.cubit,
    required this.selected,
    required this.onChanged,
  });
  final SalesFilter filter;
  final bool returns;
  final SalesListCubit cubit;
  final SalesFilterOption? selected;
  final ValueChanged<SalesFilterOption?> onChanged;

  @override
  State<_SalesPicker> createState() => _SalesPickerState();
}

class _SalesPickerState extends State<_SalesPicker> {
  final _options = <SalesFilterOption>[];
  AppKey? _failure;
  int _revision = 0;
  int _page = 0;
  String _search = '';
  bool _loading = false;
  bool _more = false;

  @override
  void initState() {
    super.initState();
    if (widget.filter != SalesFilter.payment) _load('');
  }

  Future<void> _load(String search, {int page = 1}) async {
    final revision = ++_revision;
    setState(() {
      _loading = true;
      _failure = null;
      _search = search;
    });
    final result = await widget.cubit.repository.options(
      widget.filter,
      returns: widget.returns,
      page: page,
      search: search,
    );
    if (!mounted || revision != _revision) return;
    setState(() {
      _loading = false;
      result.fold((failure) => _failure = failure.messageKey, (result) {
        if (page == 1) _options.clear();
        _options.addAll(result.items);
        _page = page;
        _more = result.hasNextPage;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final isPayment = widget.filter == SalesFilter.payment;
    final selected = widget.selected;
    final options = {
      if (selected != null) selected.id: selected,
      if (isPayment)
        for (final code in ['PAID', 'PARTIAL', 'UNPAID'])
          code: (id: code, label: paymentLabel(code).tr(context: context))
      else
        for (final option in _options) option.id: option,
    };
    return CoreEntityPickerField<String>.fromSource(
      source: EntityPickerSource(
        options: [
          for (final option in options.values)
            AppEntityOption(value: option.id, label: option.label),
        ],
        canQuickAdd: false,
        isLoading: _loading,
        loadError: _failure?.tr(context: context),
        onSearchChanged: isPayment ? null : (term) => _load(term),
        onRetry: () => _load(_search),
        hasMore: _more,
        onLoadMore: () {
          if (!_loading) _load(_search, page: _page + 1);
        },
      ),
      label: _label(widget.filter).tr(context: context),
      selected: selected == null ? null : [selected.id],
      onChanged: (values) => widget.onChanged(options[values.firstOrNull]),
    );
  }
}
