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
          final menu = AppDropdownMenu(
            anchorBuilder: (context, toggle, open) => AppIconButton(
              AppIcons.more,
              tooltipKey: PosKeys.more,
              onPressed: toggle,
              variant: AppButtonVariant.text,
              size: AppButtonSize.small,
              density: AppDensity.compact,
            ),
            children: [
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
            ],
          );
          final canChange = c.editable && line.variant.productId != null;
          final title = line.variant.title ??
              PosKeys.unknownProduct.tr(context: context);
          final details = line.variant.details;
          final info = Tooltip(
            message: [title, details].join(' · '),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText.raw(
                  title,
                  type: AppTextType.titleSmall,
                  maxLines: 1,
                  useEllipsis: true,
                ),
                Semantics(
                  button: canChange,
                  label: canChange ? PosKeys.selectVariant.tr(context: context) : null,
                  child: InkWell(
                    onTap: canChange ? () => onVariant(index) : null,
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
                            maxLines: 1,
                            useEllipsis: true,
                            type: AppTextType.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
          Future<void> step(Decimal by) async {
            final lines = c.basket?.lines;
            if (lines == null || index >= lines.length ||
                !identical(line, lines[index])) return;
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
              if (c.can('sales.discount') ||
                  c.can('inventory.view_other_branches'))
                menu,
              SizedBox(width: gap),
              AppIconButton(
                AppIcons.delete,
                tooltipKey: PosKeys.delete,
                size: AppButtonSize.small,
                color: Theme.of(context).colorScheme.error,
                onPressed: c.editable ? () => onRemove(index) : null,
              ),
            ],
          );
          final amount = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              posMoney(c, line.total),
              if (lowStock || hasDiscount)
                Tooltip(
                  message: (lowStock ? PosKeys.lowStock : PosKeys.lineDiscount)
                      .tr(context: context),
                  child: AppIcon(
                    lowStock ? AppIcons.warning : AppIcons.payment,
                    size: AppIconSize.sm,
                    tone: lowStock ? AppIconTone.danger : AppIconTone.neutral,
                  ),
                ),
            ],
          );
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
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final font = Theme.of(context).textTheme.bodyMedium!.fontSize!;
                    final large = MediaQuery.textScalerOf(context).scale(font) >
                        Theme.of(context).textTheme.titleLarge!.fontSize!;
                    if (large || bounds.maxWidth <
                        AppComponentSize.detailsPanelWidth.of(context)) {
                      return Column(
                        children: [
                          Row(
                            children: [
                              Expanded(flex: 2, child: info),
                              Flexible(child: amount),
                            ],
                          ),
                          SizedBox(height: gap),
                          Wrap(
                            spacing: gap,
                            runSpacing: gap,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [controls, actions],
                          ),
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(flex: 3, child: info),
                        SizedBox(
                          width: AppComponentSize.pageSizeControlWidth.of(context) +
                              AppComponentSize.posRow.of(context),
                          child: controls,
                        ),
                        SizedBox(width: gap),
                        Expanded(flex: 2, child: amount),
                        actions,
                      ],
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
