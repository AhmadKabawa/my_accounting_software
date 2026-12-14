import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/navigation/product_price_rule_editor.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_editor_launcher.dart';

/// Opens the v2 rule editor with a product target locked to the current product.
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
