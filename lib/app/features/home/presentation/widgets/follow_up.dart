import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/home/domain/dashboard.dart';
import 'package:accounting_software/app/features/home/presentation/localization/home_keys.dart';
import 'package:accounting_software/app/features/home/presentation/widgets/indicator_content.dart';

class FollowUp extends StatelessWidget {
  const FollowUp({super.key, required this.items, required this.open});
  final List<Indicator> items;
  final ValueChanged<Indicator> open;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(HomeKeys.followUp, type: AppTextType.titleMedium),
        ui.spacing.gap(AppSpacing.sm),
        LayoutBuilder(
          builder: (context, box) {
            final gap = ui.spacing.sm;
            final min = MediaQuery.textScalerOf(
              context,
            ).scale(AppComponentSize.formContentWidth.of(context));
            final width = box.maxWidth >= min && items.length > 1
                ? (box.maxWidth - gap) / 2
                : box.maxWidth;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final id in items)
                  SizedBox(
                    width: width,
                    child: _QueueRow(id, onOpen: () => open(id)),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _QueueRow extends StatelessWidget {
  const _QueueRow(this.id, {required this.onOpen});
  final Indicator id;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final colors = ui.theme.colors;
    final semantic = ui.theme.semanticColors;
    final (title, subtitle, icon) = switch (id) {
      Indicator.lowStock => (
        HomeKeys.lowStock,
        HomeKeys.stockUnit,
        AppIcons.stockBalances,
      ),
      Indicator.inbound => (
        HomeKeys.inbound,
        HomeKeys.inTransit,
        AppIcons.stockTransfers,
      ),
      Indicator.purchases => (
        HomeKeys.purchases,
        null,
        AppIcons.purchaseInvoices,
      ),
      Indicator.vouchers => (HomeKeys.vouchers, null, AppIcons.payment),
      _ => throw StateError(id.name),
    };
    return AppCard(
      padding: AppSpacing.smMd,
      onTap: onOpen,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: AppComponentSize.hitArea.of(context),
        ),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: ui.radius.md,
              ),
              child: Padding(
                padding: ui.padding.all(AppSpacing.sm),
                child: AppIcon(icon, tone: AppIconTone.primary),
              ),
            ),
            ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(title, type: AppTextType.titleMedium),
                  if (subtitle != null)
                    AppText(
                      subtitle,
                      type: AppTextType.bodySmall,
                      color: colors.onSurfaceVariant,
                    ),
                ],
              ),
            ),
            ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
            Expanded(
              flex: 2,
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: IndicatorContent(
                  id,
                  builder: (result) {
                    final attention = result.count > 0;
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        color: attention && id == Indicator.lowStock
                            ? semantic.warningContainer
                            : colors.surfaceContainerHighest,
                        borderRadius: ui.radius.sm,
                      ),
                      child: Padding(
                        padding: ui.padding.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        child: AppText.raw(
                          MaterialLocalizations.of(
                            context,
                          ).formatDecimal(result.count),
                          type: AppTextType.amountLg,
                          color: colors.onSurface,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const AppIcon(AppIcons.chevronEnd, tone: AppIconTone.neutral),
          ],
        ),
      ),
    );
  }
}
