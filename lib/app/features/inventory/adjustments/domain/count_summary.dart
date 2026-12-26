import 'package:decimal/decimal.dart';
import 'stock_adjustment.dart';
import 'count_catalog.dart';

typedef UnitCountSummary = ({Decimal gain, Decimal loss});
Map<int?, UnitCountSummary> countSummary(
  Iterable<CountLine> lines,
  CountCatalog catalog,
) {
  final summaries = <int?, UnitCountSummary>{};
  for (final l in lines) {
    final difference = l.difference;
    if (difference == null) continue;
    final unit = catalog.variants[l.variantId]?.unitId;
    final old = summaries[unit] ?? (gain: Decimal.zero, loss: Decimal.zero);
    summaries[unit] = (
      gain: old.gain + (difference > Decimal.zero ? difference : Decimal.zero),
      loss: old.loss + (difference < Decimal.zero ? -difference : Decimal.zero),
    );
  }
  return summaries;
}
