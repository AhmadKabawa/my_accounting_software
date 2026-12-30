import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/localization/keys/date_picker_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/home/presentation/cubit/dashboard_cubit.dart';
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
    final window = context.watch<DashboardCubit>().state.window;
    CountPoint point(SalesBucket bucket) {
      final single = bucket.start == bucket.end;
      String range(String start, String end) => DatePickerKeys.rangeValue.tr(
        context: context,
        namedArgs: {'start': start, 'end': end},
      );
      final start = local.formatDecimal(bucket.start.day);
      final end = local.formatDecimal(bucket.end.day);
      return CountPoint(
        label: single ? start : range(start, end),
        fullLabel: single
            ? DateOnly.format(context, bucket.start)
            : range(
                local.formatShortDate(bucket.start),
                local.formatShortDate(bucket.end),
              ),
        value: bucket.count,
        emphasized: bucket.end == window.end,
      );
    }

    Widget metric(
      HomeKeys label,
      List<String> values, {
      bool primary = false,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          label,
          type: AppTextType.bodyMedium,
          color: ui.theme.colors.onSurfaceVariant,
        ),
        for (final value in values)
          AppText.raw(
            value,
            type: primary ? AppTextType.amountKpi : AppTextType.amountLg,
            color: primary
                ? ui.theme.colors.primary
                : ui.theme.colors.onSurface,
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
                  const AppIcon(
                    AppIcons.salesInvoices,
                    tone: AppIconTone.primary,
                  ),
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
                    metric(HomeKeys.invoiceCount, [
                      local.formatDecimal(result.count),
                    ], primary: true),
                    if (result.amounts.isNotEmpty)
                      metric(HomeKeys.totals, [
                        for (final total in result.amounts)
                          AmountFormatter.format(
                            total.amount,
                            currency: total.currency,
                          ),
                      ]),
                  ],
                ),
                if (result.count == 0) ...[
                  ui.spacing.gap(AppSpacing.sm),
                  AppText(
                    HomeKeys.noSales,
                    type: AppTextType.bodyMedium,
                    color: ui.theme.colors.onSurfaceVariant,
                  ),
                ],
                if (result.trend.any((bucket) => bucket.count > 0)) ...[
                  ui.spacing.gap(AppSpacing.md),
                  AppText(
                    window.chartStart != window.start
                        ? HomeKeys.contextWeek
                        : result.trend.first.start == result.trend.first.end
                        ? HomeKeys.dailyTrend
                        : HomeKeys.weeklyTrend,
                    type: AppTextType.bodySmall,
                    color: ui.theme.colors.onSurfaceVariant,
                  ),
                  ui.spacing.gap(AppSpacing.sm),
                  AppCountChart(points: result.trend.map(point).toList()),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
