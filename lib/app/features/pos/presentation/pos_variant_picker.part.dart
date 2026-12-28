part of 'pos_catalog_variant_dialog.dart';

class PosVariantPicker extends StatefulWidget {
  const PosVariantPicker({
    super.key,
    required this.title,
    required this.rows,
    required this.controller,
    this.current,
    this.onPick,
  });
  final String title;
  final List<PosJson> rows;
  final PosController controller;
  final PosVariant? current;
  final ValueChanged<int>? onPick;

  @override
  State<PosVariantPicker> createState() => _PickerState();
}

class _PickerState extends State<PosVariantPicker> {
  String _color(PosJson row) => row['color']?.toString() ?? '';
  String? selected;

  String _colorLabel(String color) {
    final name = color.isEmpty ? PosKeys.noColor.tr(context: context) : color;
    final stocked = widget.rows.any(
      (r) => _color(r) == color && posDecimal(r['available']).sign > 0,
    );
    if (stocked) return name;
    return [name, PosKeys.soldOutHere.tr(context: context)].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    final colors = rows.map(_color).toSet();
    final current = rows.where((r) => r['variant_id'] == widget.current?.id);
    final sellable = rows.where(
      (r) => r['price'] != null && posDecimal(r['available']) >= Decimal.one,
    );
    final active = selected ??
        current.map(_color).firstOrNull ??
        sellable.map(_color).firstOrNull ??
        colors.firstOrNull;
    final visible = rows.where((r) => _color(r) == active);
    final gap = context.ui.spacing.sm;
    final choices = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (rows.isEmpty) const AppText(PosKeys.noResults),
        if (colors.length > 1 || (active ?? '').isNotEmpty) ...[
          const AppText(PosKeys.color, type: AppTextType.titleSmall),
          SizedBox(height: gap),
          Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final color in colors)
                Semantics(
                  selected: active == color,
                  child: AppButton.raw(
                    _colorLabel(color),
                    icon: active == color ? AppIcons.check : null,
                    variant: active == color
                        ? AppButtonVariant.primary
                        : AppButtonVariant.outlined,
                    onPressed: () => setState(() => selected = color),
                  ),
                ),
            ],
          ),
          SizedBox(height: context.ui.spacing.md),
        ],
        if (visible.any((r) => r['size'] != null))
          const AppText(PosKeys.size, type: AppTextType.titleSmall),
        for (final row in visible) ...[
          SizedBox(height: gap),
          _option(context, row),
        ],
      ],
    );
    if (widget.onPick != null) return choices;
    return AlertDialog(
      title: AppText.raw(widget.title, maxLines: 2, useEllipsis: true),
      content: SizedBox(
        width: AppComponentSize.posShiftWidth.of(context),
        child: SingleChildScrollView(child: choices),
      ),
      actions: [
        AppButton(
          PosKeys.cancel,
          onPressed: () => Navigator.pop(context),
          variant: AppButtonVariant.text,
        ),
      ],
    );
  }

  Widget _option(BuildContext context, PosJson row) {
    final c = widget.controller;
    final id = row['variant_id'] as int;
    final current = widget.current?.id == id;
    final stock = posDecimal(row['available']);
    final price = row['price'];
    final size = row['size']?.toString() ?? '';
    final code = row['barcode']?.toString();
    final label = [
      if (_color(row).isNotEmpty) _color(row),
      if (code != null && code.isNotEmpty) code else '#$id',
    ].join(' · ');
    final lines = c.basket?.lines ?? const <PosLine>[];
    final inCart = lines.where((l) => l.variant.id == id).firstOrNull;
    final replacing = lines
        .where((l) => l.variant.id == widget.current?.id)
        .firstOrNull;
    final needed = (inCart?.quantity ?? Decimal.zero) +
        (replacing?.quantity ?? Decimal.one);
    final enough = current
        ? stock >= (inCart?.quantity ?? Decimal.one)
        : stock >= needed;
    final enabled = c.editable && !current && price != null && enough;
    void choose() {
      final pick = widget.onPick;
      if (pick != null) {
        pick(id);
      } else {
        Navigator.pop(context, id);
      }
    }
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      selected: current,
      padding: AppSpacing.sm,
      onTap: enabled ? choose : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.raw(
            size.isEmpty ? PosKeys.noSize.tr(context: context) : size,
            type: AppTextType.titleMedium,
          ),
          AppText.raw(
            label,
            color: scheme.onSurfaceVariant,
            type: AppTextType.bodySmall,
          ),
          Wrap(
            spacing: context.ui.spacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (price != null && c.basket != null)
                posMoney(c, Money.fromRaw(price, c.basket!.currency))
              else
                const AppText(PosKeys.noPrice),
              if (stock.sign <= 0)
                AppText(PosKeys.soldOutHere, color: scheme.error)
              else ...[
                const AppText(PosKeys.stock),
                AppText.raw(stock.toString()),
                if (!enough) AppText(PosKeys.lowStock, color: scheme.error),
              ],
              if (current)
                AppText(PosKeys.currentOption, color: scheme.primary)
              else
                AppButton(
                  widget.current == null ? PosKeys.addItem : PosKeys.select,
                  onPressed: enabled ? choose : null,
                  size: AppButtonSize.small,
                ),
              if (c.can('inventory.view_other_branches'))
                AppButton(
                  PosKeys.otherBranches,
                  icon: AppIcons.warehouses,
                  variant: AppButtonVariant.text,
                  size: AppButtonSize.small,
                  onPressed: () => showBranchStock(
                    context,
                    c,
                    id,
                    [size, label].join(' · '),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
