part of 'pos_cart.dart';

extension _PosCartVariantRow on PosCart {
  Widget _line(
    BuildContext context,
    int index,
    PosLine line, {
    bool showTitle = true,
  }) {
    final c = controller;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final hasDiscount = line.discount > Decimal.zero;
    final lowStock = line.quantity > line.variant.available;
    final canChange = c.editable && line.variant.productId != null;
    final title =
        line.variant.title ?? PosKeys.unknownProduct.tr(context: context);
    final details = line.variant.details;
    final info = Tooltip(
      message: [title, details].join(' · '),
      child: Semantics(
        button: canChange,
        label: canChange ? PosKeys.selectVariant.tr(context: context) : null,
        child: InkWell(
          key: ValueKey('pos.variant.$index'),
          onTap: canChange ? () => onVariant(index) : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: AppComponentSize.posRow.of(context),
            ),
            child: Row(
              children: [
                if (canChange)
                  const AppIcon(AppIcons.edit, size: AppIconSize.sm),
                Flexible(
                  child: AppText.raw(
                    details.isEmpty
                        ? PosKeys.selectVariant.tr(context: context)
                        : details,
                    color: canChange
                        ? Theme.of(context).colorScheme.primary
                        : muted,
                    maxLines: 2,
                    useEllipsis: true,
                    type: AppTextType.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    Future<void> step(Decimal by) async {
      final lines = c.basket?.lines;
      if (lines == null ||
          index >= lines.length ||
          !identical(line, lines[index]))
        return;
      onSelected(index);
      try {
        await c.quantity(index, line.quantity + by);
      } catch (e) {
        c.report(e);
      }
    }

    final plus = line.quantity + Decimal.one <= line.variant.available;
    final gap = context.ui.spacing.sm;
    final controls = DecoratedBox(
      decoration: ShapeDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIconButton(
            AppIcons.remove,
            tooltipKey: PosKeys.decreaseQty,
            size: AppButtonSize.small,
            density: AppDensity.compact,
            onPressed: c.editable && line.quantity > Decimal.one
                ? () => step(-Decimal.one)
                : null,
          ),
          Flexible(
            child: AppButton.raw(
              line.quantity.toString(),
              key: ValueKey('pos.quantity.$index'),
              onPressed: c.editable ? () => onQuantity(index) : null,
              size: AppButtonSize.small,
              density: AppDensity.compact,
              variant: AppButtonVariant.outlined,
            ),
          ),
          AppIconButton(
            AppIcons.add,
            tooltipKey: PosKeys.increaseQty,
            size: AppButtonSize.small,
            density: AppDensity.compact,
            disabledReasonKey: plus ? null : PosKeys.lowStock,
            onPressed: c.editable && plus ? () => step(Decimal.one) : null,
          ),
        ],
      ),
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (c.can('sales.discount'))
          AppIconButton(
            AppIcons.payment,
            key: ValueKey('pos.discount.$index'),
            tooltipKey: PosKeys.lineDiscount,
            size: AppButtonSize.small,
            density: AppDensity.compact,
            variant: AppButtonVariant.text,
            onPressed: c.editable ? () => onDiscount(index) : null,
          ),
        if (c.can('inventory.view_other_branches'))
          AppIconButton(
            AppIcons.warehouses,
            tooltipKey: PosKeys.otherBranches,
            size: AppButtonSize.small,
            density: AppDensity.compact,
            variant: AppButtonVariant.text,
            onPressed: () => onStock(index),
          ),
        SizedBox(width: gap),
        AppIconButton(
          AppIcons.delete,
          tooltipKey: PosKeys.delete,
          density: AppDensity.compact,
          size: AppButtonSize.small,
          color: Theme.of(context).colorScheme.error,
          onPressed: c.editable ? () => onRemove(index) : null,
        ),
      ],
    );
    final amount = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (lowStock || hasDiscount)
          Tooltip(
            message: (lowStock ? PosKeys.lowStock : PosKeys.lineDiscount).tr(
              context: context,
            ),
            child: AppIcon(
              lowStock ? AppIcons.warning : AppIcons.payment,
              size: AppIconSize.sm,
              tone: lowStock ? AppIconTone.danger : AppIconTone.neutral,
            ),
          ),
        Flexible(child: posMoney(c, line.total)),
      ],
    );
    final inlineEditor = editor?.call(index, line);
    return AppCard(
      padding: AppSpacing.none,
      selected: selected == index,
      onTap: () => onSelected(index),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: context.ui.spacing.xs),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: AppText.raw(
                    showTitle ? title : details,
                    type: AppTextType.titleSmall,
                    maxLines: 1,
                    useEllipsis: true,
                  ),
                ),
                SizedBox(width: gap),
                Flexible(child: amount),
              ],
            ),
            LayoutBuilder(
              builder: (context, bounds) {
                if (bounds.maxWidth <
                    AppComponentSize.detailsPanelWidth.of(context)) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      info,
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [controls, actions],
                      ),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: info),
                    SizedBox(
                      width: AppComponentSize.fieldSmallWidth.of(context),
                      child: controls,
                    ),
                    actions,
                  ],
                );
              },
            ),
            if (c.floorClaim?.items.where((item) => item.variantId == line.variant.id).firstOrNull case final requested?)
              FloorLine(c, requested, line.variant),
          if (inlineEditor != null) inlineEditor,
          ],
        ),
      ),
    );
  }
}
