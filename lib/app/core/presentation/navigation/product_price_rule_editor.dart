import 'package:flutter/widgets.dart';

abstract interface class ProductPriceRuleEditor {
  Future<int?> show({
    required BuildContext context,
    required int productId,
    required int priceListId,
    required int suggestedPriority,
  });
}
