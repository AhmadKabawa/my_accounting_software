import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/date_picker_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/home/domain/dashboard.dart';
import 'package:accounting_software/app/features/home/presentation/cubit/dashboard_cubit.dart';
import 'package:accounting_software/app/features/home/presentation/localization/home_keys.dart';
import 'package:accounting_software/app/features/home/presentation/widgets/document_activity.dart';
import 'package:accounting_software/app/features/home/presentation/widgets/sales_activity.dart';

class PeriodActivity extends StatelessWidget {
  const PeriodActivity({super.key, required this.open});
  final ValueChanged<String> open;

  static const labels = <DashboardPeriod, AppKey>{
    DashboardPeriod.today: HomeKeys.today,
    DashboardPeriod.week: HomeKeys.week,
    DashboardPeriod.month: DatePickerKeys.thisMonth,
    DashboardPeriod.previousMonth: DatePickerKeys.previousMonth,
  };

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<DashboardCubit>();
    final state = cubit.state;
    final routes = cubit.plan.indicators;
    final sales = routes[Indicator.sales];
    final documents = routes.keys.where((id) => id.isDocument).toList();
    final ui = context.ui;
    final local = MaterialLocalizations.of(context);
    final window = state.window;
    final start = local.formatShortDate(window.start);
    final end = local.formatShortDate(window.end);
    final cards = [
      if (sales != null) SalesActivity(onOpen: () => open(sales.path)),
      if (documents.isNotEmpty)
        DocumentActivity(
          items: documents,
          open: (id) => open(routes[id]!.path),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final wide =
                box.maxWidth >=
                MediaQuery.textScalerOf(
                  context,
                ).scale(AppComponentSize.formContentWidth.of(context));
            final heading = Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: ui.spacing.sm,
              children: [
                const AppText(HomeKeys.activity, type: AppTextType.titleLarge),
                AppText.raw(
                  start == end
                      ? start
                      : DatePickerKeys.rangeValue.tr(
                          context: context,
                          namedArgs: {'start': start, 'end': end},
                        ),
                  type: AppTextType.bodySmall,
                  color: ui.theme.colors.onSurfaceVariant,
                ),
              ],
            );
            Widget choices(
              Iterable<MapEntry<DashboardPeriod, AppKey>> options,
            ) => AppChipSelect<DashboardPeriod>(
              options: [
                for (final option in options)
                  AppChipOption(
                    value: option.key,
                    label: option.value.tr(context: context),
                  ),
              ],
              multiple: false,
              selected: {state.period},
              onChanged: (selection) {
                if (selection.isNotEmpty) cubit.selectPeriod(selection.single);
              },
            );
            if (!wide) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: ui.spacing.sm,
                children: [
                  heading,
                  Wrap(
                    spacing: ui.spacing.sm,
                    runSpacing: ui.spacing.sm,
                    children: [
                      choices(labels.entries.take(2)),
                      choices(labels.entries.skip(2)),
                    ],
                  ),
                ],
              );
            }
            return Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: ui.spacing.sm,
              runSpacing: ui.spacing.sm,
              children: [heading, choices(labels.entries)],
            );
          },
        ),
        ui.spacing.gap(AppSpacing.smMd),
        if (cards.length == 1)
          cards.single
        else
          LayoutBuilder(
            builder: (context, box) {
              final min = MediaQuery.textScalerOf(
                context,
              ).scale(AppComponentSize.formContentWidth.of(context));
              if (box.maxWidth < min) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: ui.spacing.md,
                  children: cards,
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: ui.spacing.md,
                children: [
                  Expanded(flex: 3, child: cards.first),
                  Expanded(flex: 2, child: cards.last),
                ],
              );
            },
          ),
      ],
    );
  }
}
