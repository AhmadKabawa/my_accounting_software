import 'package:equatable/equatable.dart';

enum CatalogLookupKind {
  productTypes('product_types'),
  brands('brands'),
  countries('countries'),
  categories('categories'),
  genders('genders'),
  colors('colors'),
  units('units'),
  ageGroups('age_groups'),
  seasons('seasons'),
  collections('collections'),
  sports('sports'),
  tags('tags'),
  materials('materials'),
  fabricTypes('fabric_types'),
  careInstructions('care_instructions');

  const CatalogLookupKind(this.table);
  final String table;

  bool get isServerPaged =>
      this == CatalogLookupKind.brands || this == CatalogLookupKind.categories;
}

class CatalogLookup extends Equatable {
  const CatalogLookup({
    required this.id,
    required this.name,
    this.code,
    this.parentId,
    this.sortOrder,
  });

  final int id;
  final String name;
  final String? code;
  final int? parentId;
  final int? sortOrder;

  @override
  List<Object?> get props => [id, name, code, parentId, sortOrder];
}
