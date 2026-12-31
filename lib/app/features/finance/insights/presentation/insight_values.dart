import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/finance/insights/domain/insight.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/insights_cubit.dart';
import 'package:accounting_software/app/features/finance/insights/presentation/localization/insight_keys.dart';

import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';

class InsightValues extends StatelessWidget {
  const InsightValues(this.topic, {
    super.key,
    this.compare = false,
    this.detail = false,
    this.change = false,
  });
  final Topic topic;
  final bool compare, detail, change;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<InsightsCubit>();
    final reading = cubit.state[(topic, compare)];
    if (reading == null) return const AppText(InsightKeys.loading);
    if (reading is! Loaded) {
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const AppText(InsightKeys.missing),
          AppButton(
            CommonKeys.retry,
            variant: AppButtonVariant.text,
            onPressed: () => cubit.read(topic, compare),
          ),
        ],
      );
    }
    final previous = cubit.state[(topic, true)];
    final values = change && previous is Loaded
        ? differences(reading.data, previous.data)
        : reading.data.totals;
    return Column(
      spacing: context.ui.spacing.sm,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (reading.data.limited)
          const AppText(InsightKeys.limited, type: AppTextType.bodySmall),
        if (reading.data.incomplete.isNotEmpty)
          AppText(
            reading.data.incomplete.contains(Measure.sales)
                ? InsightKeys.incompleteSales : InsightKeys.incompleteMargin,
            type: AppTextType.bodySmall,
          ),
        if (values.isNotEmpty || reading.data.incomplete.isEmpty)
          EntryValues(reading, values, emphasis: true, comparison: detail),
      ],
    );
  }
}

class EntryValues extends StatelessWidget {
  const EntryValues(this.reading, this.rows, {super.key, this.emphasis = false, this.comparison = false});
  final Loaded reading;
  final List<Entry> rows;
  final bool emphasis, comparison;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    if (rows.isEmpty) return const AppText(InsightKeys.empty);
    Widget value(Entry row) {
      final type = comparison ? AppTextType.titleLarge
          : emphasis ? AppTextType.amountLg : AppTextType.titleMedium;
      if (row.money case final amount?) {
        return AppBatchedMoneyText.resolved(
          money: amount, currency: reading.currencies[amount.currencyId]!,
          textType: type,
        );
      }
      return AppText.raw(
        InsightKeys.unitValue.tr(context: context, namedArgs: {
          'value': row.quantity.toString(),
          'unit': row.unresolved != null
              ? InsightKeys.missingUnit.tr(context: context, namedArgs: {
                  'id': row.unresolved.toString(),
                })
              : row.unit!,
        }),
        type: type,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: emphasis ? ui.spacing.xs : ui.spacing.sm,
      children: [
        for (final row in rows)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: ui.spacing.sm,
            children: [
              if (row.label != null)
                AppText.raw(row.label!, type: AppTextType.titleSmall),
              if (!emphasis || row.measure != Measure.income &&
                  row.measure != Measure.sales && row.measure != Measure.stock &&
                  row.measure != Measure.valuation && row.measure != Measure.balance)
                AppText(
                  InsightKeys.values.byName(row.measure.name),
                  type: AppTextType.bodySmall,
                  color: ui.theme.colors.onSurfaceVariant,
                ),
              value(row),
            ],
          ),
      ],
    );
  }
}
