import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';

typedef PurchasePageLoader<T> =
    Future<Either<Failure, PaginatedResult<T>>> Function(
      String search,
      int page,
      Map<String, Set<String>> filters,
    );

/// Server-searched single selection over the shared entity picker.
class PurchaseRemotePicker<T> extends StatefulWidget {
  const PurchaseRemotePicker({
    super.key,
    required this.labelKey,
    required this.load,
    required this.idOf,
    required this.nameOf,
    required this.onSelected,
    this.codeOf,
    this.selectedId,
    this.selectedName,
    this.enabled = true,
    this.filters = const [],
    this.addLabelKey,
    this.onAdd,
  });

  final AppKey labelKey;
  final PurchasePageLoader<T> load;
  final int Function(T) idOf;
  final String Function(T) nameOf;
  final String? Function(T)? codeOf;
  final ValueChanged<T> onSelected;
  final int? selectedId;
  final String? selectedName;
  final bool enabled;

  /// Applied by the server through [load]; `matches` mirrors it locally.
  final List<AppEntityFilter<int>> filters;

  /// Add action inside the picker. Returns the new item to select it.
  final AppKey? addLabelKey;
  final Future<T?> Function(BuildContext context)? onAdd;

  @override
  State<PurchaseRemotePicker<T>> createState() =>
      _PurchaseRemotePickerState<T>();
}

class _PurchaseRemotePickerState<T> extends State<PurchaseRemotePicker<T>> {
  final _items = <int, T>{};
  String _search = '';
  Map<String, Set<String>> _filters = const {};
  int _page = 1;
  int _pages = 1;
  int _request = 0;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(1);
  }

  Future<void> _load(int page) async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await widget.load(_search, page, _filters);
    if (!mounted || request != _request) return;
    setState(() {
      _loading = false;
      result.fold(
        (failure) => _error = failure.messageKey.tr(context: context),
        (found) {
          if (page == 1) _items.clear();
          for (final item in found.items) {
            _items[widget.idOf(item)] = item;
          }
          _page = page;
          _pages = found.totalPages;
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selectedId;
    return CoreEntityPickerField<int>(
      label: widget.labelKey.tr(context: context),
      enabled: widget.enabled,
      clearable: false,
      selected: [?selected],
      options: [
        for (final entry in _items.entries)
          AppEntityOption(
            value: entry.key,
            label: widget.nameOf(entry.value),
            code: widget.codeOf?.call(entry.value),
            data: entry.value,
          ),
        if (selected != null && !_items.containsKey(selected))
          AppEntityOption(
            value: selected,
            label: widget.selectedName ?? '$selected',
          ),
      ],
      isLoading: _loading,
      loadError: _error,
      onRetry: () => _load(_page),
      hasMore: _page < _pages,
      onLoadMore: _loading ? null : () => _load(_page + 1),
      filters: widget.filters,
      quickAdd: widget.onAdd == null || widget.addLabelKey == null
          ? null
          : AppEntityQuickAdd<int>(
              label: widget.addLabelKey!.tr(context: context),
              onAdd: (_, _) async {
                final item = await widget.onAdd!(this.context);
                if (item == null || !mounted) return null;
                final id = widget.idOf(item);
                setState(() => _items[id] = item);
                return AppEntityOption(value: id, label: widget.nameOf(item));
              },
            ),
      onQueryChanged: (query, filters, _, _) {
        _search = query.trim();
        _filters = filters;
        _load(1);
      },
      onChanged: (ids) {
        final item = _items[ids.firstOrNull];
        if (item != null) widget.onSelected(item);
      },
    );
  }
}
