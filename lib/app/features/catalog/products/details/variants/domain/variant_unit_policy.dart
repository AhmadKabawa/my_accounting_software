abstract interface class VariantUnitPolicy {
  bool isRequired({int? productTypeId});
}

/// V16 remains open; keep unit assignment optional until the owner approves a
/// product-type policy.
class OptionalVariantUnitPolicy implements VariantUnitPolicy {
  const OptionalVariantUnitPolicy();

  @override
  bool isRequired({int? productTypeId}) => false;
}
