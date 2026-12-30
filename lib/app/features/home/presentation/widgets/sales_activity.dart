import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_count_chart/app_count_chart.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/home/domain/dashboard.dart';
import 'package:accounting_software/app/features/home/presentation/localization/home_keys.dart';
import 'package:accounting_software/app/features/home/presentation/widgets/indicator_content.dart';

class SalesActivity extends StatelessWidget {
  const SalesActivity({super.key, required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final local = MaterialLocalizations.of(context);
    Widget total(HomeKeys label, int count, {bool primary = false}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          label,
          type: AppTextType.bodyMedium,
          color: ui.theme.colors.onSurfaceVariant,
        ),
        AppText.raw(
          local.formatDecimal(count),
          type: AppTextType.amountKpi,
          color: primary ? ui.theme.colors.primary : ui.theme.colors.onSurface,
        ),
      ],
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppIcon(AppIcons.reports, tone: AppIconTone.primary),
                  ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
                  const Flexible(
                    child: AppText(
                      HomeKeys.sales,
                      type: AppTextType.titleLarge,
                    ),
                  ),
                ],
              ),
              AppButton(
                HomeKeys.salesLog,
                variant: AppButtonVariant.text,
                size: AppButtonSize.small,
                onPressed: onOpen,
              ),
            ],
          ),
          ui.spacing.gap(AppSpacing.md),
          IndicatorContent(
            Indicator.sales,
            builder: (result) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: ui.spacing.xxl,
                  runSpacing: ui.spacing.sm,
                  children: [
                    total(
                      HomeKeys.today,
                      result.week.last.count,
                      primary: true,
                    ),
                    total(HomeKeys.week, result.count),
                  ],
                ),
                ui.spacing.gap(AppSpacing.md),
                if (result.count > 0) ...[
                  AppText.raw(
                    '${DateOnly.format(context, result.week.first.day)} – ${DateOnly.format(context, result.week.last.day)}',
                    type: AppTextType.bodySmall,
                    color: ui.theme.colors.onSurfaceVariant,
                  ),
                  ui.spacing.gap(AppSpacing.md),
                ],
                if (result.count == 0)
                  AppText(
                    HomeKeys.noSales,
                    type: AppTextType.bodyMedium,
                    color: ui.theme.colors.onSurfaceVariant,
                  )
                else
                  AppCountChart(
                    points: [
                      for (final point in result.week)
                        CountPoint(
                          value: point.count,
                          label: local.formatDecimal(point.day.day),
                          fullLabel: DateOnly.format(context, point.day),
                          emphasized: point.day == result.week.last.day,
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
