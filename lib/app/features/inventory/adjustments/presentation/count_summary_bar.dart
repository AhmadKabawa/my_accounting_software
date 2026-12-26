import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/sticky_summary_bar/sticky_summary_bar.dart';
import '../domain/count_catalog.dart';
import '../domain/count_summary.dart';
import '../domain/stock_adjustment.dart';
import 'count_keys.dart';

class CountSummaryBar extends StatelessWidget {
  const CountSummaryBar({
    super.key,
    required this.draft,
    required this.catalog,
  });
  final CountDraft draft;
  final CountCatalog catalog;
  @override
  Widget build(BuildContext context) {
    final summary = countSummary(draft.lines.values, catalog);
    String unit(int? id) =>
        catalog.variants.values
            .where((v) => v.unitId == id)
            .firstOrNull
            ?.unit ??
        CountKeys.unitUnknown.tr(context: context);
    return StickySummaryBar(
      items: [
        StickySummaryItem(
          label: CountKeys.itemCount,
          value: AppText.raw(draft.lines.length.toString()),
        ),
        StickySummaryItem(
          label: CountKeys.uncounted,
          value: AppText.raw(draft.uncounted.toString()),
        ),
        for (final entry in summary.entries) ...[
          StickySummaryItem(
            label: CountKeys.gain,
            value: AppText.raw('${entry.value.gain} ${unit(entry.key)}'),
          ),
          StickySummaryItem(
            label: CountKeys.shortage,
            value: AppText.raw('${entry.value.loss} ${unit(entry.key)}'),
          ),
          StickySummaryItem(
            label: CountKeys.net,
            value: AppText.raw(
              '${entry.value.gain - entry.value.loss} ${unit(entry.key)}',
            ),
          ),
        ],
      ],
    );
  }
}
