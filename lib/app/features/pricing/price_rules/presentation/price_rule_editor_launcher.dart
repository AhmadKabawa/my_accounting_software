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
  if (productId != null && (productId <= 0 || priceListId == null || priceListId <= 0)) {
    MessageViewWidgets.showMessage(
      context,
      messageKey: PricingKeys.ruleProductListUnavailable,
      type: MessageType.error,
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

  final lookups = <String, List<PricingLookupOption>>{};
  if (productId == null) {
    final names = ['products', 'categories', 'tags', 'brands', 'product_types'];
    final lookupResults = await Future.wait(names.map((name) => repository.getLookup(name)));
    if (!context.mounted) return null;
    for (var index = 0; index < names.length; index++) {
      lookups[names[index]] = lookupResults[index].fold((failure) {
        _showPricingFailure(context, failure);
        return <PricingLookupOption>[];
      }, (rows) => rows).toList();
    }
  }
  final listsResult = await repository.getActivePricingRuleLists();
  if (!context.mounted) return null;
  final lists = listsResult.fold((failure) {
    _showPricingFailure(context, failure);
    return <PricingRulePriceList>[];
  }, (rows) => rows);
  if (productId != null && !lists.any((list) => list.id == priceListId)) {
    MessageViewWidgets.showMessage(
      context,
      messageKey: PricingKeys.ruleProductListUnavailable,
      type: MessageType.error,
    );
    return null;
  }
  return showAppFormDialog<int>(
    context,
    (_) => PricingRuleV2EditorDialog(
      repository: repository,
      rule: rule,
      priceLists: lists,
      lookups: lookups,
      readOnly: readOnly,
      lockedProductId: productId,
      initialPriceListId: priceListId,
      initialPriority: suggestedPriority,
    ),
  );
}

void _showPricingFailure(BuildContext context, Failure failure) {
  MessageViewWidgets.showMessage(context, messageKey: failure.messageKey, type: MessageType.error);
}
