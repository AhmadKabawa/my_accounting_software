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
  const AttributeOption({required this.id, required this.name});

  final int id;
  final String name;
}
