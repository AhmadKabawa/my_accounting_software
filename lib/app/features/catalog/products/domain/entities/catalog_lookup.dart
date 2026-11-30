import 'package:equatable/equatable.dart';

enum CatalogLookupKind {
  productTypes('product_types'),
  brands('brands'),
  countries('countries'),
  categories('categories'),
  genders('genders');

  const CatalogLookupKind(this.table);
  final String table;
}

class CatalogLookup extends Equatable {
  const CatalogLookup({required this.id, required this.name, this.code});
  final int id;
  final String name;
  final String? code;
  @override
  List<Object?> get props => [id, name, code];
}
