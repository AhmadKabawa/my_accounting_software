import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// Feature-owned allocation editor and remaining amount for one source row.
class AllocationTableRow {
  const AllocationTableRow({
    required this.id,
    required this.date,
    this.overdue = false,
    required this.sourceLabel,
    required this.remainingValue,
    required this.allocationEditor,
  });
  final String id;
  final DateTime date;
  final bool overdue;
  final String sourceLabel;
  final Widget remainingValue;
  final Widget allocationEditor;
}

/// Presents allocation rows oldest-first. Core does not calculate allocations.
class AllocationTable extends StatelessWidget {
  const AllocationTable({
    super.key,
    required this.rows,
    required this.sourceHeader,
    required this.dateHeader,
    required this.remainingHeader,
    required this.allocationHeader,
  });
  final List<AllocationTableRow> rows;
  final AppKey sourceHeader;
  final AppKey dateHeader;
  final AppKey remainingHeader;
  final AppKey allocationHeader;

  String _dateLabel(DateTime value) {
    final year = value.year.toString().padLeft(4, '0');
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  @override
  Widget build(BuildContext context) {
    final ordered = [...rows]
      ..sort((a, b) {
        final dateOrder = a.date.compareTo(b.date);
        return dateOrder == 0 ? a.id.compareTo(b.id) : dateOrder;
      });
    Widget date(AllocationTableRow row) => DefaultTextStyle.merge(
      style: row.overdue
          ? TextStyle(color: Theme.of(context).colorScheme.error)
          : null,
      child: AppText.raw(_dateLabel(row.date)),
    );
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < ScreenEngine.compactContentBreakpoint) {
          return Column(
            spacing: context.ui.spacing.sm,
            children: [
              for (final row in ordered)
                AppCard(
                  key: ValueKey(row.id),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: context.ui.spacing.xs,
                    children: [
                      AppText.raw(row.sourceLabel),
                      Wrap(
                        spacing: context.ui.spacing.sm,
                        children: [AppText(dateHeader), date(row)],
                      ),
                      AppText(remainingHeader),
                      row.remainingValue,
                      AppText(allocationHeader),
                      row.allocationEditor,
                    ],
                  ),
                ),
            ],
          );
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            dataRowMaxHeight: double.infinity,
            columns: [
              DataColumn(label: AppText(sourceHeader)),
              DataColumn(label: AppText(dateHeader)),
              DataColumn(label: AppText(remainingHeader)),
              DataColumn(label: AppText(allocationHeader)),
            ],
            rows: [
              for (final row in ordered)
                DataRow(
                  key: ValueKey(row.id),
                  cells: [
                    DataCell(AppText.raw(row.sourceLabel)),
                    DataCell(date(row)),
                    DataCell(row.remainingValue),
                    DataCell(row.allocationEditor),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}
