import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_count_chart/app_count_chart.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/home/domain/dashboard.dart';
import 'package:accounting_software/app/features/home/presentation/cubit/dashboard_cubit.dart';
import 'package:accounting_software/app/features/home/presentation/localization/home_keys.dart';
import 'package:accounting_software/app/features/home/presentation/widgets/indicator_content.dart';

class DocumentActivity extends StatelessWidget {
  const DocumentActivity({super.key, required this.items, required this.open});
  final List<Indicator> items;
  final ValueChanged<Indicator> open;

  static const labels = {
    Indicator.receipts: HomeKeys.receipts,
    Indicator.supplierPayments: HomeKeys.supplierPayments,
    Indicator.postedPurchases: HomeKeys.postedPurchases,
  };

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final values = context.watch<DashboardCubit>().state.values;
    final points = <CountPoint>[];
    for (final id in labels.keys.where(items.contains)) {
      if (values[id] case final value?) {
        final name = labels[id]!.tr(context: context);
        points.add(
          CountPoint(label: name, fullLabel: name, value: value.count),
        );
      }
    }
    Widget link(HomeKeys label, Indicator id) => AppButton(
      label,
      variant: AppButtonVariant.text,
      size: AppButtonSize.small,
      onPressed: () => open(id),
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ui.spacing.md,
        children: [
          Row(
            spacing: ui.spacing.sm,
            children: [
              const AppIcon(AppIcons.journal, tone: AppIconTone.primary),
              const Expanded(
                child: AppText(
                  HomeKeys.documents,
                  type: AppTextType.titleLarge,
                ),
              ),
            ],
          ),
          if (points.length == items.length &&
              points.every((p) => p.value == 0))
            AppText(
              HomeKeys.noDocuments,
              type: AppTextType.bodyMedium,
              color: ui.theme.colors.onSurfaceVariant,
            )
          else if (points.length == items.length && points.length > 1)
            AppCountChart(horizontal: true, points: points)
          else
            for (final id in labels.keys.where(items.contains))
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppText(labels[id]!, type: AppTextType.bodyMedium),
                  IndicatorContent(
                    id,
                    builder: (result) => AppText.raw(
                      MaterialLocalizations.of(
                        context,
                      ).formatDecimal(result.count),
                      type: AppTextType.amountKpi,
                    ),
                  ),
                ],
              ),
          Wrap(
            spacing: ui.spacing.sm,
            runSpacing: ui.spacing.xs,
            children: [
              if (items.contains(Indicator.receipts))
                link(HomeKeys.voucherLog, Indicator.receipts),
              if (items.contains(Indicator.postedPurchases))
                link(HomeKeys.purchaseLog, Indicator.postedPurchases),
            ],
          ),
        ],
      ),
    );
  }
}
