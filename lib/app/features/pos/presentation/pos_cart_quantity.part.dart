part of 'pos_cart.dart';

extension _CartQuantity on PosCart {
  Widget _controls(BuildContext context, PosLine line, int index) {
    final c = controller;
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
    return controls;
  }
}
