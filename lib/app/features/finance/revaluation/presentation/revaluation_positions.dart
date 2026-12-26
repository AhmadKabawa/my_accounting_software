import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';

import '../domain/revaluation.dart';
import 'revaluation_keys.dart';

typedef _K = RevaluationKeys;

class RevaluationPositions extends StatelessWidget {
  const RevaluationPositions({
    super.key,
    required this.data,
    required this.draft,
  });
  final RevaluationData data;
  final RevaluationDraft draft;

  @override
  Widget build(BuildContext context) {
    final positions = draft.positions;
    if (positions.isEmpty) return const AppText(_K.noPositions);
    Widget amount(Money money) {
      final currency = data.currencies[money.currencyId];
      return currency == null
          ? const ValueOrDash(value: null)
          : AppBatchedMoneyText.resolved(money: money, currency: currency);
    }

    final columns = <DataTableColumn<RevaluationPosition>>[
      DataTableColumn(
        labelKey: _K.account,
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, row) => AppText.raw(row.account),
      ),
      DataTableColumn(
        labelKey: _K.party,
        cellBuilder: (_, row) => ValueOrDash(value: row.party),
      ),
      DataTableColumn(
        labelKey: _K.native,
        numeric: true,
        cellBuilder: (_, row) => amount(row.native),
      ),
      DataTableColumn(
        labelKey: _K.carrying,
        numeric: true,
        cellBuilder: (_, row) => amount(row.carrying),
      ),
      DataTableColumn(
        labelKey: _K.adjustment,
        numeric: true,
        cellBuilder: (_, row) => amount(row.adjustment),
      ),
    ];
    return AppMoneyDisplayBatch(
      kind: AppMoneyBatchKind.book,
      amounts: const [],
      child: LayoutBuilder(
        builder: (context, constraints) {
          final visible = AppDataTable.visibleFor(
            context,
            columns,
            width: constraints.maxWidth,
            hasSelection: false,
            hasActions: false,
          );
          return AppDataTable<RevaluationPosition>(
            rows: positions,
            rowId: positions.indexOf,
            columns: columns,
            pinFirstColumn: visible.length < columns.length,
          );
        },
      ),
    );
  }
}
