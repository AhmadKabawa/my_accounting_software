typedef VariantCombination = ({String? colorKey, int? sizeId});

typedef VariantInheritanceValue = ({
  int referenceId,
  String amount,
  int currencyId,
});

typedef VariantInheritanceCopy = ({
  int branchId,
  int? priceListId,
  VariantInheritanceValue? price,
  VariantInheritanceValue? cost,
  String reason,
});

Map<String, Object?> variantInheritancePayload(VariantInheritanceCopy copy) => {
  'branch_id': copy.branchId,
  'price_list_id': ?copy.priceListId,
  if (copy.price case final price?) 'price': _value(price),
  if (copy.cost case final cost?) 'cost': _value(cost),
  'reason': copy.reason,
};

Map<String, Object?> _value(VariantInheritanceValue value) => {
  'reference_id': value.referenceId,
  'amount': value.amount,
  'currency_id': value.currencyId,
};
