part of 'pos_shift_history_page.dart';

List<Widget> _historyFilters(_HistorySlot slot, PosRepository repository) {
  final query = slot.state.query;
  return [
    AppDateRangeField.openEnded(
      start: query.from,
      end: query.through,
      onDatesChanged: (from, through) => slot.cubit.apply(
        query.copyWith(from: from, through: through, changeDates: true),
      ),
    ),
    _ShiftScopePicker(
      key: const ValueKey('cashier'),
      repository: repository,
      kind: 'cashier',
      label: PosKeys.shiftCashier,
      selected: query.cashier,
      onChanged: (id) =>
          slot.cubit.apply(query.copyWith(cashier: id, changeCashier: true)),
    ),
    _ShiftScopePicker(
      key: const ValueKey('terminal'),
      repository: repository,
      kind: 'terminal',
      label: PosKeys.terminal,
      selected: query.terminal?.toString(),
      onChanged: (id) => slot.cubit.apply(
        query.copyWith(terminal: int.tryParse(id ?? ''), changeTerminal: true),
      ),
    ),
    CoreEntityPickerField<String>.fromSource(
      source: EntityPickerSource(
        canQuickAdd: false,
        options: [
          AppEntityOption(
            value: 'OPEN',
            label: PosKeys.shiftIsOpen.tr(context: slot.context),
          ),
          AppEntityOption(
            value: 'CLOSED',
            label: PosKeys.shiftIsClosed.tr(context: slot.context),
          ),
        ],
      ),
      label: PosKeys.shiftStatus.tr(context: slot.context),
      selected: query.status == null ? null : [query.status!],
      onChanged: (values) => slot.cubit.apply(
        query.copyWith(status: values.firstOrNull, changeStatus: true),
      ),
    ),
  ];
}

List<FilterBarFilter> _historyFilterChips(_HistorySlot slot) {
  final query = slot.state.query;
  return [
    if (query.from case final date?)
      FilterBarFilter(
        id: 'from',
        label: PosKeys.shiftFrom,
        value: DateOnly.format(slot.context, date),
        onRemove: () => slot.cubit.apply(
          query.copyWith(through: query.through, changeDates: true),
        ),
      ),
    if (query.through case final date?)
      FilterBarFilter(
        id: 'through',
        label: PosKeys.shiftThrough,
        value: DateOnly.format(slot.context, date),
        onRemove: () => slot.cubit.apply(
          query.copyWith(from: query.from, changeDates: true),
        ),
      ),
    if (query.status case final status?)
      FilterBarFilter(
        id: 'status',
        label: PosKeys.shiftStatus,
        value: (status == 'OPEN' ? PosKeys.shiftIsOpen : PosKeys.shiftIsClosed)
            .tr(context: slot.context),
        onRemove: () => slot.cubit.apply(query.copyWith(changeStatus: true)),
      ),
  ];
}

class _ShiftScopePicker extends StatefulWidget {
  const _ShiftScopePicker({
    super.key,
    required this.repository,
    required this.kind,
    required this.label,
    required this.selected,
    required this.onChanged,
  });

  final PosRepository repository;
  final String kind;
  final AppKey label;
  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  State<_ShiftScopePicker> createState() => _ShiftScopePickerState();
}

class _ShiftScopePickerState extends State<_ShiftScopePicker> {
  final _options = <AppEntityOption<String>>[];
  AppEntityOption<String>? _selected;
  AppKey? _error;
  String _search = '';
  bool _busy = false, _hasMore = false;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load('');
  }

  Future<void> _load(String search, {bool append = false}) async {
    final version = ++_request;
    final offset = append ? _options.length : 0;
    setState(() {
      _busy = true;
      _error = null;
      _search = search;
    });
    try {
      final result = await widget.repository.rpc('pos_shift_history_options', {
        'p_kind': widget.kind,
        'p_search': search,
        'p_offset': offset,
      });
      if (!mounted || version != _request) return;
      final rows = posRows(result['rows']).map(
        (row) => AppEntityOption<String>(
          value: row['id'] as String,
          label: row['label'] as String,
        ),
      );
      setState(() {
        if (!append) _options.clear();
        _options.addAll(rows);
        _hasMore = _options.length < (result['total_count'] as int);
        _busy = false;
      });
    } on Failure catch (failure) {
      if (!mounted || version != _request) return;
      setState(() {
        _error = failure.messageKey;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = {
      if (_selected case final option? when option.value == widget.selected)
        option.value: option,
      for (final option in _options) option.value: option,
    };
    return CoreEntityPickerField<String>.fromSource(
      source: EntityPickerSource(
        options: options.values.toList(growable: false),
        canQuickAdd: false,
        isLoading: _busy,
        loadError: _error?.tr(context: context),
        onSearchChanged: (term) => _load(term),
        onRetry: () => _load(_search),
        hasMore: _hasMore,
        onLoadMore: () {
          if (!_busy) _load(_search, append: true);
        },
      ),
      label: widget.label.tr(context: context),
      selected: widget.selected == null ? null : [widget.selected!],
      onChanged: (values) {
        final id = values.firstOrNull;
        _selected = options[id];
        widget.onChanged(id);
      },
    );
  }
}
