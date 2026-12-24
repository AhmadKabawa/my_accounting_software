part of 'product_variant_matrix.dart';

enum _Measure {
  price(ProductTaskKeys.price, 'price'),
  quantity(ProductTaskKeys.quantity, 'quantity'),
  cost(ProductTaskKeys.accountingCost, 'cost'),
  lastPurchase(ProductTaskKeys.lastPurchase, null);

  const _Measure(this.label, this.moduleId);
  final AppKey label;
  final String? moduleId;

  Decimal? amount(ProductVariantFacts facts) => switch (this) {
    price => facts.price,
    quantity => facts.quantity,
    cost => facts.averageCost,
    lastPurchase => facts.lastPurchaseCost,
  };

  String? currencyCode(ProductVariantFacts facts) => switch (this) {
    price => facts.priceCurrencyCode,
    quantity => null,
    cost || lastPurchase => facts.costCurrencyCode,
  };

  int? currency(ProductVariantFacts facts) => switch (this) {
    price => facts.priceCurrencyId,
    quantity => null,
    cost || lastPurchase => facts.costCurrencyId,
  };
}

extension _MatrixValue on _ProductVariantMatrixState {
  Widget _value(BuildContext context, int variantId, _Measure measure) {
    final facts = widget.facts[variantId];
    final amount = facts == null ? null : measure.amount(facts);
    if (facts == null || amount == null) {
      if (_canSelect && measure != _Measure.quantity) {
        return _selector(
          ProductTaskKeys.unknownValue.tr(context: context),
          {variantId},
        );
      }
      return const AppText(
        ProductTaskKeys.unknownValue,
        type: AppTextType.bodySmall,
      );
    }
    final currency = measure.currency(facts);
    final code = measure.currencyCode(facts);
    final text = [
      amount.scale <= MoneyRounding.maxDecimalPlaces
          ? AmountFormatter.formatDecimal(amount, decimalPlaces: amount.scale)
          : amount.toString(),
      if (code != null && code.isNotEmpty)
        code
      else if (currency != null)
        ProductTaskKeys.currencyUnavailable.tr(context: context),
    ].join(AmountFormatter.labelSeparator);
    if (_canSelect && measure != _Measure.quantity) {
      return _selector(text, {variantId});
    }
    final module = measure.moduleId;
    final open = module == null ? null : widget.actionFor(module, variantId);
    final empty = measure == _Measure.quantity && amount <= Decimal.zero;
    if (open != null && !empty) {
      return AppButton.raw(
        text,
        size: AppButtonSize.small,
        variant: AppButtonVariant.text,
        onPressed: open,
      );
    }
    return AppText.raw(
      text,
      type: AppTextType.titleSmall,
      color: empty ? context.ui.theme.colors.error : null,
    );
  }
}
