import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/pricing_rule_v2_editor_dialog.dart';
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
  // TODO(pricing-v2-b): restore product-level assignment against the aggregate RPC model.
  if (productId != null) {
    MessageViewWidgets.showMessage(
      context,
      messageKey: PricingKeys.ruleMigrationNotice,
      type: MessageType.info,
    );
    return null;
  }

  final repository = sl<PricingRepository>();
  PricingRule? rule;
  if (item != null) {
    final result = await repository.getPricingRule(item.id);
    if (!context.mounted) return null;
    rule = result.fold((failure) {
      _showPricingFailure(context, failure);
      return null;
    }, (value) => value);
    if (rule == null) return null;
    if (duplicate) {
      rule = PricingRule(
        name: rule.name, notes: rule.notes, priority: rule.priority,
        lines: rule.lines, targets: rule.targets,
      );
    }
  }

  final names = ['products', 'categories', 'tags', 'brands', 'product_types'];
  final lookupResults = await Future.wait(names.map((name) => repository.getLookup(name)));
  final lookups = <String, List<PricingLookupOption>>{};
  for (var index = 0; index < names.length; index++) {
    lookups[names[index]] = lookupResults[index].fold((failure) {
      _showPricingFailure(context, failure);
      return <PricingLookupOption>[];
    }, (rows) => rows).toList();
  }
  final listsResult = await repository.getActivePricingRuleLists();
  if (!context.mounted) return null;
  final lists = listsResult.fold((failure) {
    _showPricingFailure(context, failure);
    return <PricingRulePriceList>[];
  }, (rows) => rows);
  final saved = await showAppFormDialog<bool>(
    context,
    (_) => PricingRuleV2EditorDialog(
      repository: repository,
      rule: rule,
      priceLists: lists,
      lookups: lookups,
      readOnly: readOnly,
    ),
  );
  return saved == true ? (rule?.id ?? -1) : null;
}

void _showPricingFailure(BuildContext context, Failure failure) {
  MessageViewWidgets.showMessage(context, messageKey: failure.messageKey, type: MessageType.error);
}
