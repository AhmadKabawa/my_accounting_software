part of 'count_lines.dart';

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
