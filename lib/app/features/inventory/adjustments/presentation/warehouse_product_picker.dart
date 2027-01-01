import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../domain/count_catalog.dart';

class WarehouseProductPicker extends StatefulWidget {
  const WarehouseProductPicker({super.key, required this.catalog,
    required this.warehouse, required this.enabled, required this.label,
    this.onProduct, this.onVariant, this.product, this.selected, this.selectedLabel})
      : assert((onProduct == null) != (onVariant == null));
  final ValueChanged<int?>? onVariant;
  final int? product, selected;
  final String? selectedLabel;
  final CountCatalog catalog;
  final int? warehouse;
  final bool enabled;
  final String label;
  final ValueChanged<int>? onProduct;

  @override
  State<WarehouseProductPicker> createState() => _WarehouseProductPickerState();
}

class _WarehouseProductPickerState extends State<WarehouseProductPicker> {
  final _options = <int, CountVariant>{};
  int _revision = 0;
  int? _cursor;
  String _query = '';
  bool _loading = false;
  AppKey? _error;

  @override
  void initState() {
    super.initState();
    _reset('');
  }

  @override
  void didUpdateWidget(WarehouseProductPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.catalog != oldWidget.catalog || widget.warehouse != oldWidget.warehouse ||
        widget.product != oldWidget.product || widget.enabled != oldWidget.enabled) _reset('');
  }

  void _reset(String query) {
    _revision++;
    _query = query.trim();
    _cursor = null;
    _error = null;
    _loading = false;
    _options.clear();
    if (widget.enabled && widget.warehouse != null) _load();
  }

  Future<void> _load({int? product}) async {
    final search = widget.catalog.search;
    final warehouse = widget.warehouse;
    if (search == null || warehouse == null || !widget.enabled || _loading) return;
    final revision = ++_revision;
    setState(() { _loading = true; _error = null; });
    int? after = product == null ? _cursor : null;
    final selected = <int, CountVariant>{};
    do {
      final result = await search(warehouse, product == null ? _query : '', after, product ?? widget.product, null);
      if (!mounted || revision != _revision) return;
      final failure = result.fold((e) => e, (_) => null);
      if (failure != null) {
        setState(() {
          _error = failure.messageKey;
          _loading = false;
          _options.clear();
          _cursor = null;
        });
        return;
      }
      final rows = result.getOrElse(() => []);
      for (final row in rows) {
        selected[row.id] = row;
      }
      final next = rows.length == inventoryPickerLimit ? rows.last.id : null;
      if (next != null && after != null && next <= after) break;
      after = next;
    } while (product != null && after != null);
    setState(() {
      _loading = false;
      if (product == null) {
        _cursor = after;
        _options.addAll(selected);
      }
    });
    if (product != null && selected.isNotEmpty) {
      widget.catalog.variants.addAll(selected);
      widget.onProduct!(product);
    }
  }

  @override
  Widget build(BuildContext context) => CoreEntityPickerField<int>(
    key: ValueKey(widget.warehouse),
    label: widget.label, enabled: widget.enabled && widget.warehouse != null,
    selected: [?widget.selected], isLoading: _loading,
    loadError: _error?.tr(context: context),
    onRetry: () => _reset(_query),
    hasMore: _cursor != null, onLoadMore: () => _load(),
    onSearchChanged: widget.catalog.search == null ? null : _reset,
    options: [
      if (widget.selected != null && !_options.containsKey(widget.selected))
        AppEntityOption(value: widget.selected!, label: widget.selectedLabel ?? '#${widget.selected}'),
      if (widget.catalog.search == null)
        for (final p in widget.catalog.products.entries)
          AppEntityOption(value: p.key, label: p.value)
      else
        for (final v in _options.values)
          AppEntityOption(value: v.id, label: v.label, code: v.sku),
    ],
    onChanged: (ids) {
      final id = ids.firstOrNull;
      if (widget.onVariant case final select?) {
        select(id);
        return;
      }
      if (id == null) return;
      if (widget.catalog.search == null) {
        widget.onProduct!(id);
        return;
      }
      final variant = _options[id];
      if (variant != null) _load(product: variant.product);
    },
  );
}
