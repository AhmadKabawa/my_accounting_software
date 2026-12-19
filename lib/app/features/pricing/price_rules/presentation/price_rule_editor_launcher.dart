import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_editor_loader.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

Future<int?> showPriceRuleEditor(
  BuildContext context, {
  PriceRule? item,
  bool duplicate = false,
  bool readOnly = false,
  int? productId,
  int? priceListId,
  int? suggestedPriority,
}) async {
  if (productId != null &&
      (productId <= 0 || priceListId == null || priceListId <= 0)) {
    MessageViewWidgets.showMessage(
      context,
      messageKey: PricingKeys.ruleProductListUnavailable,
      type: MessageType.error,
    );
    return null;
  }

  // Open at once; the data loads inside the dialog.
  return showAppFormDialog<int>(
    context,
    (_) => PricingRuleEditorLoader(
      repository: sl<PricingRepository>(),
      item: item,
      duplicate: duplicate,
      readOnly: readOnly,
      productId: productId,
      priceListId: priceListId,
      suggestedPriority: suggestedPriority,
    ),
  );
}
