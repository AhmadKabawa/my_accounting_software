import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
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
          return AppCard(
            padding: AppSpacing.none,
            selected: selected == index,
            onTap: () => onSelected(index),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: context.ui.spacing.xs),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: AppComponentSize.posRow.of(context),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppText.raw(
                            line.variant.title ??
                                PosKeys.unknownProduct.tr(context: context),
                            type: AppTextType.titleSmall,
                            maxLines: 1,
                            useEllipsis: true,
                          ),
                          if (line.variant.details.isNotEmpty)
                            AppText.raw(
                              line.variant.details,
                              type: AppTextType.bodySmall,
                              color: muted,
                              maxLines: 1,
                              useEllipsis: true,
                            ),
                        ],
                      ),
                    ),
                    if (lowStock || hasDiscount)
                      Tooltip(
                        message:
                            (lowStock ? PosKeys.lowStock : PosKeys.lineDiscount)
                                .tr(context: context),
                        child: AppIcon(
                          lowStock ? AppIcons.warning : AppIcons.payment,
                          size: AppIconSize.sm,
                          tone: lowStock
                              ? AppIconTone.danger
                              : AppIconTone.neutral,
                        ),
                      ),
                    SizedBox(width: context.ui.spacing.xs),
                    Flexible(
                      child: AppButton.raw(
                        line.quantity.toString(),
                        onPressed: c.editable ? () => onQuantity(index) : null,
                        size: AppButtonSize.small,
                        density: AppDensity.compact,
                        variant: AppButtonVariant.outlined,
                      ),
                    ),
                    SizedBox(width: context.ui.spacing.xs),
                    Flexible(flex: 2, child: posMoney(c, line.total)),
                    AppDropdownMenu(
                      anchorBuilder: (context, toggle, open) => AppIconButton(
                        AppIcons.more,
                        tooltipKey: PosKeys.more,
                        onPressed: toggle,
                        variant: AppButtonVariant.text,
                        size: AppButtonSize.small,
                        density: AppDensity.compact,
                      ),
                      children: [
                        AppDropdownItem(
                          label: PosKeys.quantity,
                          onPressed: c.editable
                              ? () => onQuantity(index)
                              : null,
                        ),
                        AppDropdownItem(
                          label: PosKeys.selectVariant,
                          onPressed: c.editable ? () => onVariant(index) : null,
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
                          onPressed: c.editable ? () => onRemove(index) : null,
                          icon: AppIcons.delete,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
