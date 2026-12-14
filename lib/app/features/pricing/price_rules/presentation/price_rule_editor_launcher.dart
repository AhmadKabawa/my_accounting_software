import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

/// Product-level rule assignment is intentionally paused during the v2 migration.
/// TODO(pricing-v2-b): restore product-level assignment against the new rule model.
Future<int?> showPriceRuleEditor(
  BuildContext context, {
  Object? item,
  bool duplicate = false,
  int? productId,
  int? priceListId,
  int? suggestedPriority,
}) async {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      content: const AppText(PricingKeys.ruleMigrationNotice),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const AppText(PricingKeys.cancel),
        ),
      ],
    ),
  );
  return null;
}
