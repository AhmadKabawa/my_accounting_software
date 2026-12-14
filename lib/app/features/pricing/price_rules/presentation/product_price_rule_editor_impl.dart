import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/navigation/product_price_rule_editor.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_editor_launcher.dart';

/// TODO(pricing-v2-b): reconnect product assignment after the v2 migration.
class ProductPriceRuleEditorImpl implements ProductPriceRuleEditor {
  const ProductPriceRuleEditorImpl();

  @override
  Future<int?> show({
    required BuildContext context,
    required int productId,
    required int priceListId,
    required int suggestedPriority,
  }) => showPriceRuleEditor(
    context,
    productId: productId,
    priceListId: priceListId,
    suggestedPriority: suggestedPriority,
  );
}
