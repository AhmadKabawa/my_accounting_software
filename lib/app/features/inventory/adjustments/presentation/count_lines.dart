import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../domain/count_catalog.dart';
import '../domain/stock_adjustment.dart';
import 'count_editor_cubit.dart';
import 'count_keys.dart';

import 'count_line_card.dart';

class CountLines extends StatefulWidget {
  const CountLines({
    super.key,
    required this.draft,
    required this.catalog,
    this.editor,
  });
  final CountDraft draft;
  final CountCatalog catalog;
  final CountEditorCubit? editor;
  @override
  State<CountLines> createState() => _CountLinesState();
}

class _CountLinesState extends State<CountLines> {
  CountFilter _filter = CountFilter.all;
  CountSort _sort = CountSort.difference;
  final _search = TextEditingController();
  final _expanded = <int>{};
  List<int> _order = [];
  final _countNodes = <int, FocusNode>{};
  List<int> _visibleCounts = [];
  void _registerCount(int id, FocusNode? node) {
    if (node == null) {
      _countNodes.remove(id);
    } else {
      _countNodes[id] = node;
    }
  }

  void _nextCount(int id) {
    final index = _visibleCounts.indexOf(id);
    for (final next in _visibleCounts.skip(index + 1)) {
      final node = _countNodes[next];
      if (node != null && node.canRequestFocus) {
        node.requestFocus();
        return;
      }
    }
    _countNodes[id]?.unfocus();
  }

  int? _lastHighlight;
  bool _resort = true;
  int _shownGroups = 40;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editor = widget.editor;
    final all = widget.draft.lines.values;
    final groups = <int, List<CountLine>>{};
    final fresh = editor?.highlighted;
    if (fresh != null && fresh != _lastHighlight) {
      _lastHighlight = fresh;
      _expanded.add(widget.catalog.variants[fresh]?.product ?? fresh);
    }
    for (final l in all) {
      final v = widget.catalog.variants[l.variantId];
      if (!l.matches(_filter)) continue;
      final product = v?.product ?? l.variantId;
      final name = widget.catalog.products[product] ?? '';
      if (!('$name ${v?.label ?? l.variantId}').toLowerCase().contains(
        _search.text.trim().toLowerCase(),
      ))
        continue;
      (groups[product] ??= []).add(l);
    }
    if (_resort) {
      _order = groups.keys.toList();
      _order.sort((a, b) {
        if (_sort == CountSort.difference) {
          final ad = groups[a]!.any((l) => l.matches(CountFilter.difference));
          final bd = groups[b]!.any((l) => l.matches(CountFilter.difference));
          if (ad != bd) return ad ? -1 : 1;
        }
        if (_sort == CountSort.recent)
          return groups.keys
              .toList()
              .indexOf(b)
              .compareTo(groups.keys.toList().indexOf(a));
        return (widget.catalog.products[a] ?? '').compareTo(
          widget.catalog.products[b] ?? '',
        );
      });
      _resort = false;
    }
    _order = [
      ..._order.where(groups.containsKey),
      ...groups.keys.where((id) => !_order.contains(id)),
    ];
    final highlightedProduct = fresh == null
        ? null
        : widget.catalog.variants[fresh]?.product ?? fresh;
    final highlightIndex = _order.indexOf(highlightedProduct ?? -1);
    if (highlightIndex >= _shownGroups) _shownGroups = highlightIndex + 1;
    final shown = _order.take(_shownGroups).toList();
    _visibleCounts = [
      for (final product in shown)
        if (_expanded.contains(product))
          for (final line in groups[product]!) line.variantId,
    ];
    String label(AppKey k) => k.tr(context: context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        AppTextField(
          controller: _search,
          labelKey: CountKeys.lineSearch,
          onChanged: (_) => setState(() => _resort = true),
        ),
        CoreEntityPickerField<CountFilter>(
          label: label(CountKeys.difference),
          selected: [_filter],
          clearable: false,
          options: [
            for (final f in CountFilter.values)
              if (f != CountFilter.missingCost || editor?.attemptedCost == true)
                AppEntityOption(value: f, label: label(CountKeys.filterKey(f))),
          ],
          onChanged: (v) => setState(() {
            _filter = v.firstOrNull ?? CountFilter.all;
            _resort = true;
          }),
        ),
        CoreEntityPickerField<CountSort>(
          label: label(CountKeys.sort),
          selected: [_sort],
          clearable: false,
          options: [
            AppEntityOption(
              value: CountSort.difference,
              label: label(CountKeys.difference),
            ),
            AppEntityOption(
              value: CountSort.product,
              label: label(CountKeys.product),
            ),
            AppEntityOption(
              value: CountSort.recent,
              label: label(CountKeys.recent),
            ),
          ],
          onChanged: (v) => setState(() {
            _sort = v.firstOrNull ?? CountSort.difference;
            _resort = true;
          }),
        ),
        if (groups.isEmpty) const AppText(CountKeys.noResults),
        for (final product in shown)
          _CountGroup(
            key: ValueKey(product),
            name: widget.catalog.products[product] ?? product.toString(),
            lines: groups[product]!,
            catalog: widget.catalog,
            editor: editor,
            expanded: _expanded.contains(product),
            onToggle: () => setState(
              () => _expanded.contains(product)
                  ? _expanded.remove(product)
                  : _expanded.add(product),
            ),
            onCommitted: () => setState(() => _resort = true),
            registerCount: _registerCount,
            nextCount: _nextCount,
          ),
        if (_order.length > _shownGroups)
          AppButton(
            CountKeys.showMore,
            onPressed: () => setState(() => _shownGroups += 40),
          ),
      ],
    );
  }
}

class _CountGroup extends StatefulWidget {
  const _CountGroup({
    super.key,
    required this.name,
    required this.lines,
    required this.catalog,
    required this.expanded,
    required this.onToggle,
    required this.onCommitted,
    required this.registerCount,
    required this.nextCount,
    this.editor,
  });
  final String name;
  final List<CountLine> lines;
  final CountCatalog catalog;
  final CountEditorCubit? editor;
  final bool expanded;
  final VoidCallback onToggle, onCommitted;
  final void Function(int, FocusNode?) registerCount;
  final ValueChanged<int> nextCount;
  @override
  State<_CountGroup> createState() => _CountGroupState();
}

class _CountGroupState extends State<_CountGroup> {
  int? _color, _size;
  int _shownLines = 40;
  @override
  Widget build(BuildContext context) {
    final variants = widget.lines
        .map((l) => widget.catalog.variants[l.variantId])
        .whereType<CountVariant>();
    final colors = {
      for (final v in variants)
        if (v.colorId != null) v.colorId!: v.color ?? '',
    };
    final sizes = {
      for (final v in variants)
        if (v.sizeId != null) v.sizeId!: v.size ?? '',
    };
    final filtered = widget.lines
        .where(
          (line) =>
              (_color == null ||
                  widget.catalog.variants[line.variantId]?.colorId == _color) &&
              (_size == null ||
                  widget.catalog.variants[line.variantId]?.sizeId == _size),
        )
        .toList();
    final highlightedIndex = filtered.indexWhere(
      (l) => l.variantId == widget.editor?.highlighted,
    );
    if (highlightedIndex >= _shownLines) _shownLines = highlightedIndex + 1;
    final identity = AppText.raw('${widget.name} (${widget.lines.length})');
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          if (sl.isRegistered<ProductLineDocumentAdapter>())
            sl<ProductLineDocumentAdapter>().stockCountLine(
              identity: identity,
              expanded: widget.expanded,
              onToggle: widget.onToggle,
            )
          else
            AppCard(onTap: widget.onToggle, child: identity),
          if (widget.expanded) ...[
            if (colors.isNotEmpty)
              CoreEntityPickerField<int>(
                label: CountKeys.color.tr(context: context),
                selected: _color == null ? [] : [_color!],
                options: [
                  for (final e in colors.entries)
                    AppEntityOption(value: e.key, label: e.value),
                ],
                onChanged: (v) => setState(() => _color = v.firstOrNull),
              ),
            if (sizes.isNotEmpty)
              CoreEntityPickerField<int>(
                label: CountKeys.size.tr(context: context),
                selected: _size == null ? [] : [_size!],
                options: [
                  for (final e in sizes.entries)
                    AppEntityOption(value: e.key, label: e.value),
                ],
                onChanged: (v) => setState(() => _size = v.firstOrNull),
              ),
            for (final line in filtered.take(_shownLines))
              CountLineCard(
                key: ValueKey(line.variantId),
                line: line,
                variant: widget.catalog.variants[line.variantId],
                editor: widget.editor,
                onCommitted: widget.onCommitted,
                registerCount: widget.registerCount,
                nextCount: widget.nextCount,
              ),
            if (filtered.length > _shownLines)
              AppButton(
                CountKeys.showMore,
                onPressed: () => setState(() => _shownLines += 40),
              ),
          ],
        ],
      ),
    );
  }
}
