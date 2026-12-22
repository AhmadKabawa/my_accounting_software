part of 'sales_units_control_panel.dart';

class _SalesUnitsScopeSelection extends StatefulWidget {
  const _SalesUnitsScopeSelection({
    required this.controller,
    required this.items,
  });
  final SalesUnitsViewController controller;
  final List<SalesUnitsPanelItem> items;

  @override
  State<_SalesUnitsScopeSelection> createState() =>
      _SalesUnitsScopeSelectionState();
}

class _SalesUnitsScopeSelectionState extends State<_SalesUnitsScopeSelection> {
  Set<String> get _selected => widget.controller.state.selectedRowKeys;
  VariantScope<String> _scope = Variants<String>({});
  Set<String> _lastScopeKeys = const {};
  final Map<String, int> _colorIds = {};
  final Map<String, int> _sizeIds = {};
  int? _colorId(SalesUnitsPanelItem item) {
    final key = item.row.colorKey ?? item.color;
    return key == null
        ? null
        : _colorIds.putIfAbsent(key, () => _colorIds.length + 1);
  }

  int? _sizeId(SalesUnitsPanelItem item) {
    final key = item.row.sizeId?.toString() ?? item.size;
    return key == null
        ? null
        : _sizeIds.putIfAbsent(key, () => _sizeIds.length + 1);
  }

  void _toggleGroup(bool Function(SalesUnitsPanelItem) inGroup) {
    final keys = {for (final item in widget.items.where(inGroup)) item.row.key};
    widget.controller.setSelectedRowKeys(
      toggleSalesUnitsGroup(
        _selected,
        widget.items.map((item) => item.row),
        (row) => keys.contains(row.key),
      ),
    );
  }

  Widget build(BuildContext context) {
    final itemKeys = widget.items.map((item) => item.row.key.value).toSet();
    final selected = _selected.intersection(itemKeys);
    if (!setEquals(selected, _lastScopeKeys)) {
      _scope = Variants<String>(selected);
      _lastScopeKeys = selected;
    }
    final scoped = <ScopedVariant<String>>[
      for (final item in widget.items)
        ScopedVariant(
          id: item.row.key.value,
          colorId: _colorId(item),
          sizeId: _sizeId(item),
        ),
    ];
    final colors = <int, ScopeOption<int>>{};
    final sizes = <int, ScopeOption<int>>{};
    for (final item in widget.items) {
      final color = _colorId(item);
      final size = _sizeId(item);
      if (color != null && item.color != null) {
        colors[color] = ScopeOption(
          color,
          item.color!,
          swatchHex: item.swatchHex,
        );
      }
      if (size != null && item.size != null) {
        sizes[size] = ScopeOption(size, item.size!);
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        ScopePicker<String>(
          scope: _scope,
          colors: colors.values.toList(),
          sizes: sizes.values.toList(),
          variants: [
            for (final item in widget.items)
              ScopeOption(item.row.key.value, item.label),
          ],
          onChanged: (scope) {
            final resolved = VariantScopeResolver.resolve(scope, scoped);
            setState(() {
              _scope = scope;
              _lastScopeKeys = resolved;
            });
            widget.controller.setSelectedRowKeys({
              ..._selected.difference(selected),
              ...resolved,
            });
          },
        ),
        Wrap(
          spacing: context.ui.spacing.sm,
          runSpacing: context.ui.spacing.xs,
          children: [
            AppButton(
              SalesUnitsPanelKeys.shortcutVisible,
              variant: AppButtonVariant.text,
              size: AppButtonSize.small,
              onPressed: () => _toggleGroup((item) => item.isVisible),
            ),
            AppButton(
              SalesUnitsPanelKeys.shortcutMissing,
              variant: AppButtonVariant.text,
              size: AppButtonSize.small,
              onPressed: () => _toggleGroup((item) => item.isMissing),
            ),
          ],
        ),
      ],
    );
  }
}
