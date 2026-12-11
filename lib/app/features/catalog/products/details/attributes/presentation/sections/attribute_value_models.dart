/// Definition of one dynamic attribute attached to a product type.
class AttributeDefinition {
  const AttributeDefinition({
    required this.id,
    required this.name,
    required this.code,
    required this.dataType,
    required this.isRequired,
    required this.optionSetId,
  });

  final int id;
  final String name;
  final String code;
  final String dataType;
  final bool isRequired;
  final int? optionSetId;
}

/// One selectable option for an option-set attribute.
class AttributeOption {
  const AttributeOption({
    required this.id,
    required this.name,
    this.sortOrder = 0,
    this.isActive = true,
  });

  final int id;
  final String name;
  final int sortOrder;
  final bool isActive;
}

class ProductOptionSetDefinition {
  const ProductOptionSetDefinition({
    required this.id,
    required this.name,
    required this.selectionType,
    required this.isRequired,
    required this.sortOrder,
    required this.options,
  });

  final int id;
  final String name;
  final String selectionType;
  final bool isRequired;
  final int sortOrder;
  final List<AttributeOption> options;
}

class ProductOptionValue {
  const ProductOptionValue({
    required this.optionSetId,
    required this.optionId,
    required this.sortOrder,
  });

  final int optionSetId;
  final int optionId;
  final int sortOrder;

  @override
  bool operator ==(Object other) =>
      other is ProductOptionValue &&
      other.optionSetId == optionSetId &&
      other.optionId == optionId &&
      other.sortOrder == sortOrder;

  @override
  int get hashCode => Object.hash(optionSetId, optionId, sortOrder);
}
