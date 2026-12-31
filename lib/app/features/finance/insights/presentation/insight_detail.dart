import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/insights/domain/insight.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/insights_cubit.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/localization/insight_keys.dart';

import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/accounting/presentation/routing/accounting_routes.dart';
import 'package:accounting_software/app/features/finance/balances/presentation/routing/balances_routes.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/inventory/presentation/routing/inventory_routes.dart';
import 'package:accounting_software/app/features/reports/presentation/routing/reports_routes.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/insight_values.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/balance_equivalents.dart';

String periodText(BuildContext context, Window window) {
  final local = MaterialLocalizations.of(context);
  final start = local.formatShortDate(window.start);
  if (window.start == window.end) return start;
  return InsightKeys.scope.tr(context: context, namedArgs: {
    'start': start, 'end': local.formatShortDate(window.end),
  });
}

class InsightDetail extends StatefulWidget {
  const InsightDetail({super.key, required this.topic, required this.branch});
  final Topic topic;
  final int branch;

  @override
  State<InsightDetail> createState() => _InsightDetailState();
}

class _InsightDetailState extends State<InsightDetail> {
  static const _batch = 10;
  int limit = _batch;

  @override
  Widget build(BuildContext context) {
    final topic = widget.topic;
    final cubit = context.watch<InsightsCubit>();
    final current = cubit.state[(topic, false)];
    final reference = cubit.state[(topic, true)];
    final ui = context.ui;
    final compare = cubit.comparison != null && !topic.current;
    final (hint, route) = switch (topic) {
      Topic.income => (InsightKeys.ledgerHint, AccountingRoutes.journal),
      Topic.sales => (InsightKeys.salesHint, ReportsRoutes.center),
      Topic.valuation => (InsightKeys.valuationHint, ReportsRoutes.center),
      Topic.balances => (InsightKeys.balanceHint, BalancesRoutes.balances),
      Topic.vouchers => (InsightKeys.voucherHint, FinanceRoutes.payments),
      Topic.stock => (InsightKeys.stockHint, InventoryRoutes.balances),
      Topic.movement => (InsightKeys.movementHint, InventoryRoutes.balances),
    };
    Widget column(InsightKeys key, Widget child, [Window? window]) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ui.spacing.sm,
      children: [
        AppText(key, type: AppTextType.titleMedium,
            color: key == InsightKeys.delta ? ui.theme.colors.primary : null),
        if (window != null)
          AppText.raw(periodText(context, window), type: AppTextType.bodySmall)
        else
          const AppText(InsightKeys.formula, type: AppTextType.bodySmall),
        child,
      ],
    );
    Widget history(Loaded value) {
      final days = value.data.byDay;
      final size = days.isEmpty ? value.data.rows.length : days.length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ui.spacing.sm,
        children: [
          if (days.isNotEmpty) ...[
            const AppText(InsightKeys.daily, type: AppTextType.titleMedium),
            for (final e in days.entries.take(limit))
              columnForDay(context, e.key, EntryValues(value, e.value)),
          ] else
            EntryValues(value, value.data.rows.take(limit).toList()),
          if (size > limit || limit > _batch)
            AppButton(
              size > limit ? InsightKeys.more : InsightKeys.less,
              variant: AppButtonVariant.text,
              onPressed: () => setState(() {
                limit = size > limit ? limit + _batch : _batch;
              }),
            ),
        ],
      );
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ui.spacing.md,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: ui.spacing.sm,
            children: [
              AppText(InsightKeys.values.byName(topic.name), type: AppTextType.titleLarge),
              AppButton(
                InsightKeys.records,
                variant: AppButtonVariant.text,
                onPressed: () async {
                  await context.push<Object?>(route.path);
                  if (context.mounted && !cubit.isClosed) await cubit.refresh();
                },
              ),
            ],
          ),
          AppText(hint, color: ui.theme.colors.onSurfaceVariant),
          if (topic.current) const AppText(InsightKeys.now, type: AppTextType.bodySmall),
          if (compare)
            LayoutBuilder(builder: (context, box) {
              final min = MediaQuery.textScalerOf(context)
                  .scale(AppComponentSize.fieldSmallWidth.of(context));
              final columns = [
                column(InsightKeys.current, InsightValues(topic, detail: true), cubit.period),
                column(InsightKeys.previous, InsightValues(topic, compare: true, detail: true),
                    cubit.comparison),
                if (current is Loaded && reference is Loaded &&
                    !current.data.limited && !reference.data.limited)
                  column(InsightKeys.delta, InsightValues(topic, change: true, detail: true)),
              ];
              if (box.maxWidth < (min + ui.spacing.sm) * columns.length) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: ui.spacing.md,
                  children: columns,
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: ui.spacing.sm,
                children: [for (final c in columns) Expanded(child: c)],
              );
            })
          else if (current is! Loaded || current.data.rows.isEmpty)
            InsightValues(topic, detail: true),
          if (current is Loaded && current.data.rows.isNotEmpty) ...[
            if (topic == Topic.balances) ...[
              BalanceEquivalents(reading: current, branch: widget.branch),
              const AppText(InsightKeys.accounts, type: AppTextType.titleMedium),
            ],
            history(current),
          ],
        ],
      ),
    );
  }

  Widget columnForDay(BuildContext context, DateTime date, Widget child) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          AppText.raw(MaterialLocalizations.of(context).formatFullDate(date),
              type: AppTextType.titleSmall, color: context.ui.theme.colors.primary),
          child,
        ],
      );
}
