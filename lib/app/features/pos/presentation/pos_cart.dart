import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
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
    if (lines.isEmpty) return const Center(child: AppText(PosKeys.empty));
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
          return Padding(
            padding: EdgeInsets.only(bottom: context.ui.spacing.md),
            child: AppCard(
              selected: selected == index,
              onTap: () => onSelected(index),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText.raw(
                              line.variant.title ??
                                  PosKeys.unknownProduct.tr(context: context),
                              type: AppTextType.titleMedium,
                              maxLines: 2,
                            ),
                            SizedBox(height: context.ui.spacing.xs),
                            AppText.raw(line.variant.details, maxLines: 2),
                          ],
                        ),
                      ),
                      posMoney(c, line.total),
                    ],
                  ),
                  SizedBox(height: context.ui.spacing.sm),
                  Wrap(
                    spacing: context.ui.spacing.sm,
                    runSpacing: context.ui.spacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      posMoney(c, line.variant.price!),
                      AppButton.raw(
                        '−',
                        onPressed: !c.editable || line.quantity <= Decimal.one
                            ? null
                            : () => c.quantity(
                                index,
                                line.quantity - Decimal.one,
                              ),
                        size: AppButtonSize.large,
                        variant: AppButtonVariant.outlined,
                      ),
                      AppButton.raw(
                        line.quantity.toString(),
                        onPressed: c.editable ? () => onQuantity(index) : null,
                        size: AppButtonSize.large,
                        variant: AppButtonVariant.outlined,
                      ),
                      AppButton.raw(
                        '+',
                        onPressed: c.editable
                            ? () =>
                                  c.quantity(index, line.quantity + Decimal.one)
                            : null,
                        size: AppButtonSize.large,
                        variant: AppButtonVariant.outlined,
                      ),
                      AppDropdownMenu(
                        anchorBuilder: (context, toggle, open) =>
                            AppIconButton(
                              AppIcons.more,
                              tooltipKey: PosKeys.more,
                              onPressed: toggle,
                              variant: AppButtonVariant.outlined,
                              size: AppButtonSize.large,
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
                  if (line.quantity > line.variant.available) ...[
                    SizedBox(height: context.ui.spacing.xs),
                    const AppText(PosKeys.lowStock),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
