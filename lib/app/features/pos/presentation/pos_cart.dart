import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import 'localization/pos_counter_keys.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

class PosCart extends StatelessWidget {
  const PosCart({
    super.key,
    required this.controller,
    required this.selected,
    this.scrollController,
    required this.onSelected,
    required this.onQuantity,
    required this.onDiscount,
    required this.onStock,
    required this.onRemove,
    required this.onVariant,
  });
  final PosController controller;
  final int selected;
  final ScrollController? scrollController;
  final ValueChanged<int> onSelected,
      onQuantity,
      onDiscount,
      onStock,
      onRemove,
      onVariant;
  @override
  Widget build(BuildContext context) {
    final c = controller;
    final lines = c.basket!.lines;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    if (lines.isEmpty) {
      return const Center(
        child: AppEmptyState(
          icon: AppIcons.scan,
          titleKey: PosKeys.cart,
          descriptionKey: PosKeys.empty,
          compact: true,
        ),
      );
    }
    return AppMoneyDisplayBatch(
      amounts: [
        for (final line in lines) ...[
          line.variant.price!,
          line.total,
          if (line.discount.sign > 0) ...[
            Money(line.discount, line.variant.currency),
            line.variant.price!.times(line.quantity),
          ],
        ],
        c.basket!.estimate,
      ],
      kind: AppMoneyBatchKind.price,
      child: ListView.builder(
        controller: scrollController,
        itemCount: lines.length,
        itemBuilder: (context, position) {
          final index = lines.length - 1 - position;
          final line = lines[index];
          final hasDiscount = line.discount > Decimal.zero;
          final lowStock = line.quantity > line.variant.available;
          final canChange = c.editable && line.variant.productId != null;
          final canDiscount = c.editable && c.can('sales.discount');
          final title =
              line.variant.title ?? PosKeys.unknownProduct.tr(context: context);
          final details = line.variant.details;
          final gap = context.ui.spacing.xs;
          final info = Tooltip(
            message: [title, details].join(' · '),
            child: InkWell(
              onTap: canChange ? () => onVariant(index) : null,
              child: Row(
                children: [
                  Flexible(
                    child: AppText.raw(
                      title,
                      type: AppTextType.titleSmall,
                      maxLines: 1,
                      useEllipsis: true,
                    ),
                  ),
                  SizedBox(width: gap),
                  Flexible(
                    child: AppText.raw(
                      details.isNotEmpty
                          ? details
                          : PosKeys.selectVariant.tr(context: context),
                      type: AppTextType.bodySmall,
                      maxLines: 1,
                      useEllipsis: true,
                      color: muted,
                    ),
                  ),
                ],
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
                  onPressed: c.editable && plus
                      ? () => step(Decimal.one)
                      : null,
                ),
              ],
            ),
          );
          final price = Tooltip(
            message: canDiscount
                ? PosKeys.lineDiscount.tr(context: context)
                : PosCounterKeys.price.tr(context: context),
            child: InkWell(
              key: ValueKey('pos.price.${line.variant.id}'),
              onTap: canDiscount ? () => onDiscount(index) : null,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: AppComponentSize.posRow.of(context),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (canDiscount)
                      const AppIcon(
                        AppIcons.productsPricing,
                        size: AppIconSize.sm,
                        tone: AppIconTone.primary,
                      ),
                    if (!canDiscount)
                      const AppIcon(
                        AppIcons.productsPricing,
                        size: AppIconSize.sm,
                        tone: AppIconTone.neutral,
                      ),
                    SizedBox(width: gap),
                    Flexible(child: posMoney(c, line.variant.price!)),
                  ],
                ),
              ),
            ),
          );
          return AppCard(
            padding: AppSpacing.none,
            selected: selected == index,
            onTap: () => onSelected(index),
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: context.ui.spacing.sm,
                end: gap,
                top: gap,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(flex: 2, child: info),
                      SizedBox(width: gap),
                      if (lowStock)
                        const AppIcon(
                          AppIcons.warning,
                          tone: AppIconTone.danger,
                        ),
                      Flexible(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: posMoney(c, line.total),
                        ),
                      ),
                    ],
                  ),
                  if (hasDiscount)
                    Wrap(
                      spacing: gap,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const AppText(
                          PosCounterKeys.subtotal,
                          type: AppTextType.bodySmall,
                        ),
                        posMoney(
                          c,
                          Money(c.gross(index: index), line.variant.currency),
                        ),
                        const AppText(
                          PosKeys.lineDiscount,
                          type: AppTextType.bodySmall,
                        ),
                        posMoney(
                          c,
                          Money(line.discount, line.variant.currency),
                        ),
                      ],
                    ),
                  Row(
                    children: [
                      Expanded(child: price),
                      SizedBox(width: gap),
                      SizedBox(
                        width: AppComponentSize.fieldSmallWidth.of(context),
                        child: controls,
                      ),
                      if (c.can('inventory.view_other_branches'))
                        AppIconButton(
                          AppIcons.warehouses,
                          tooltipKey: PosKeys.otherBranches,
                          size: AppButtonSize.small,
                          onPressed: () => onStock(index),
                        ),
                      AppIconButton(
                        AppIcons.delete,
                        tooltipKey: PosKeys.delete,
                        size: AppButtonSize.small,
                        onPressed: c.editable ? () => onRemove(index) : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
