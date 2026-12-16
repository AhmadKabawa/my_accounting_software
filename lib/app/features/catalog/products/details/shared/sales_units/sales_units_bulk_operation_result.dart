import 'package:accounting_software/app/core/localization/translations/app_key.dart';

/// Result of a bulk action that considered both saved and draft row keys.
class SalesUnitsBulkOperationResult {
  const SalesUnitsBulkOperationResult({
    required this.executedCount,
    required this.skippedByReason,
  });

  final int executedCount;
  final Map<AppKey, int> skippedByReason;

  int get skippedCount =>
      skippedByReason.values.fold(0, (total, count) => total + count);
}
