import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class LookupPage extends Equatable {
  LookupPage({
    required List<CatalogLookup> items,
    required this.totalCount,
    required this.page,
    required this.pageSize,
  }) : items = List.unmodifiable(items);

  final List<CatalogLookup> items;
  final int totalCount;
  final int page;
  final int pageSize;

  bool get hasMore => page * pageSize < totalCount;

  @override
  List<Object?> get props => [items, totalCount, page, pageSize];
}
