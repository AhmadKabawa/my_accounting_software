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
import '../domain/pos_models.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'pos_widgets.dart';

part 'pos_cart_quantity.part.dart';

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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText.raw(
                    title,
                    type: AppTextType.titleSmall,
                    maxLines: 1,
                    useEllipsis: true,
                  ),
                  AppText.raw(
                    details.isNotEmpty
                        ? details
                        : PosKeys.selectVariant.tr(context: context),
                    type: AppTextType.bodySmall,
                    maxLines: 1,
                    useEllipsis: true,
                    color: muted,
                  ),
                ],
              ),
            ),
          );
          final unit = AmountFormatter.format(
            line.variant.price!,
            currency: posCurrency(c, line.variant.currency),
          );
          final unitHint =
              '${PosCounterKeys.price.tr(context: context)} · $unit';
          final price = Tooltip(
            message: unitHint,
            child: InkWell(
              key: ValueKey('pos.price.${line.variant.id}'),
              onTap: canDiscount ? () => onDiscount(index) : null,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: AppComponentSize.posRow.of(context),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    posMoney(c, line.total),
                    if (canDiscount && !hasDiscount)
                      AppText(
                        PosCounterKeys.addDiscount,
                        type: AppTextType.bodySmall,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                  ],
                ),
              ),
            ),
          );
          final delete = AppIconButton(
            AppIcons.delete,
            tooltipKey: PosKeys.delete,
            size: AppButtonSize.small,
            density: AppDensity.compact,
            onPressed: c.editable ? () => onRemove(index) : null,
          );
          final quantity = SizedBox(
            width: AppComponentSize.posRow.of(context) * 3,
            child: _controls(context, line, index),
          );
          final other = c.can('inventory.view_other_branches');
          return AppCard(
            padding: AppSpacing.none,
            selected: selected == index,
            onTap: () => onSelected(index),
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: context.ui.spacing.sm,
                end: gap,
                top: gap,
                bottom: gap,
              ),
              child: LayoutBuilder(
                builder: (_, bounds) {
                  final wide =
                      bounds.maxWidth >=
                          AppComponentSize.detailsPanelWidth.of(context) &&
                      line.total.amount.toString().length <= 7 &&
                      !other;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          if (lowStock)
                            const AppIcon(
                              AppIcons.warning,
                              tone: AppIconTone.danger,
                            ),
                          Expanded(flex: wide ? 4 : 6, child: info),
                          SizedBox(width: gap),
                          if (wide) quantity,
                          Expanded(
                            flex: 5,
                            child: Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: price,
                            ),
                          ),
                          if (wide) delete,
                        ],
                      ),
                      if (hasDiscount)
                        InkWell(
                          onTap: canDiscount ? () => onDiscount(index) : null,
                          child: Wrap(
                            spacing: gap,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const AppIcon(
                                AppIcons.productsPricing,
                                size: AppIconSize.sm,
                                tone: AppIconTone.primary,
                              ),
                              AppText(
                                PosKeys.lineDiscount,
                                type: AppTextType.bodySmall,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              posMoney(
                                c,
                                Money(line.discount, line.variant.currency),
                              ),
                              AppText(
                                PosCounterKeys.subtotal,
                                type: AppTextType.bodySmall,
                                color: muted,
                              ),
                              AppText.raw(
                                AmountFormatter.format(
                                  line.variant.price!.times(line.quantity),
                                  currency: posCurrency(
                                    c,
                                    line.variant.currency,
                                  ),
                                ),
                                type: AppTextType.bodySmall,
                                color: muted,
                              ),
                            ],
                          ),
                        ),
                      if (!wide)
                        Row(
                          children: [
                            quantity,
                            const Spacer(),
                            if (other)
                              AppIconButton(
                                AppIcons.warehouses,
                                tooltipKey: PosKeys.otherBranches,
                                size: AppButtonSize.small,
                                onPressed: () => onStock(index),
                              ),
                            delete,
                          ],
                        ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
