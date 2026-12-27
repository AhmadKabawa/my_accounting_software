import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import '../domain/pos_keys.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';

class PosCart extends StatelessWidget {
  const PosCart({
    super.key,
    required this.controller,
    required this.selected,
    required this.onSelected,
    required this.onQuantity,
    required this.onDiscount,
    required this.onStock,
    required this.onRemove,
    required this.onVariant,
  });
  final PosController controller;
  final int selected;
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
        for (final line in lines) ...[line.variant.price!, line.total],
        c.basket!.estimate,
      ],
      kind: AppMoneyBatchKind.price,
      child: ListView.builder(
        itemCount: lines.length,
        itemBuilder: (context, index) {
          final line = lines[index];
          final hasDiscount = line.discount > Decimal.zero;
          final lowStock = line.quantity > line.variant.available;
          return Padding(
            padding: EdgeInsets.only(bottom: context.ui.spacing.sm),
            child: AppCard(
              padding: AppSpacing.sm,
              selected: selected == index,
              onTap: () => onSelected(index),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText.raw(
                              line.variant.title ??
                                  PosKeys.unknownProduct.tr(context: context),
                              type: AppTextType.titleSmall,
                              maxLines: 2,
                              useEllipsis: true,
                            ),
                            if (line.variant.details.isNotEmpty) ...[
                              SizedBox(height: context.ui.spacing.xs),
                              AppText.raw(
                                line.variant.details,
                                type: AppTextType.bodySmall,
                                color: muted,
                                maxLines: 1,
                                useEllipsis: true,
                              ),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(width: context.ui.spacing.sm),
                      posMoney(c, line.total),
                    ],
                  ),
                  SizedBox(height: context.ui.spacing.sm),
                  Wrap(
                    spacing: context.ui.spacing.xs,
                    runSpacing: context.ui.spacing.xs,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Wrap(
                        spacing: context.ui.spacing.xs,
                        runSpacing: context.ui.spacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          posMoney(c, line.variant.price!),
                          if (hasDiscount)
                            const AppBadge(
                              label: PosKeys.lineDiscount,
                              tone: AppBadgeTone.info,
                              size: AppBadgeSize.small,
                              icon: AppIcons.payment,
                            ),
                          if (lowStock)
                            const AppBadge(
                              label: PosKeys.lowStock,
                              tone: AppBadgeTone.error,
                              size: AppBadgeSize.small,
                              icon: AppIcons.warning,
                            ),
                        ],
                      ),
                      Wrap(
                        spacing: context.ui.spacing.xs,
                        runSpacing: context.ui.spacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          AppIconButton(
                            AppIcons.remove,
                            tooltipKey: PosKeys.quantity,
                            onPressed:
                                !c.editable || line.quantity <= Decimal.one
                                ? null
                                : () => c.quantity(
                                    index,
                                    line.quantity - Decimal.one,
                                  ),
                            size: AppButtonSize.medium,
                            variant: AppButtonVariant.outlined,
                          ),
                          AppButton.raw(
                            line.quantity.toString(),
                            onPressed: c.editable
                                ? () => onQuantity(index)
                                : null,
                            size: AppButtonSize.medium,
                            variant: AppButtonVariant.outlined,
                          ),
                          AppIconButton(
                            AppIcons.add,
                            tooltipKey: PosKeys.quantity,
                            onPressed: c.editable
                                ? () => c.quantity(
                                    index,
                                    line.quantity + Decimal.one,
                                  )
                                : null,
                            size: AppButtonSize.medium,
                            variant: AppButtonVariant.outlined,
                          ),
                          AppDropdownMenu(
                            anchorBuilder: (context, toggle, open) =>
                                AppIconButton(
                                  AppIcons.more,
                                  tooltipKey: PosKeys.more,
                                  onPressed: toggle,
                                  variant: AppButtonVariant.outlined,
                                  size: AppButtonSize.medium,
                                ),
                            children: [
                              AppDropdownItem(
                                label: PosKeys.selectVariant,
                                onPressed: c.editable
                                    ? () => onVariant(index)
                                    : null,
                                icon: AppIcons.products,
                              ),
                              if (c.can('sales.discount'))
                                AppDropdownItem(
                                  label: PosKeys.lineDiscount,
                                  onPressed: c.editable
                                      ? () => onDiscount(index)
                                      : null,
                                  icon: AppIcons.payment,
                                ),
                              if (c.can('inventory.view_other_branches'))
                                AppDropdownItem(
                                  label: PosKeys.otherBranches,
                                  onPressed: () => onStock(index),
                                  icon: AppIcons.warehouses,
                                ),
                              AppDropdownItem(
                                label: PosKeys.delete,
                                onPressed: c.editable
                                    ? () => onRemove(index)
                                    : null,
                                icon: AppIcons.delete,
                              ),
                            ],
                          ),
                        ],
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
