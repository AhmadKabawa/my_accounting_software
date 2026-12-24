import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import '../../domain/product_rollup_repository.dart';
import '../tasks/product_task_keys.dart';

/// One alert from the server's own counts, never from guessed variant values.
class ProductLineAlert extends StatelessWidget {
  const ProductLineAlert({super.key, required this.rollups});

  final List<ProductRollup> rollups;

  static AppKey? labelFor(Iterable<ProductRollup> rollups) {
    if (rollups.any((row) =>
        row.measure == ProductRollupMeasure.quantity && row.outOfStockCount > 0)) {
      return ProductTaskKeys.stockAlert;
    }
    if (rollups.any((row) =>
        row.measure == ProductRollupMeasure.price && row.missingCount > 0)) {
      return ProductTaskKeys.priceAlert;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final label = labelFor(rollups);
    if (label == null) return const SizedBox.shrink();
    return AppBadge(
      label: label,
      size: AppBadgeSize.small,
      tone: label == ProductTaskKeys.stockAlert
          ? AppBadgeTone.error
          : AppBadgeTone.warning,
    );
  }
}
