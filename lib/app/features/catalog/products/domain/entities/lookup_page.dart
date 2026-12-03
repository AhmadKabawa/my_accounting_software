import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class LookupPage extends Equatable {
  const LookupPage({
    required this.items,
    required this.totalCount,
    required this.currentPage,
    required this.totalPages,
  });

  factory LookupPage.fromPaginated(PaginatedResult<CatalogLookup> page) =>
      LookupPage(
        items: page.items,
        totalCount: page.totalCount,
        currentPage: page.currentPage,
        totalPages: page.totalPages,
      );

  final List<CatalogLookup> items;
  final int totalCount;
  final int currentPage;
  final int totalPages;

  bool get hasNextPage => currentPage < totalPages;

  @override
  List<Object?> get props => [items, totalCount, currentPage, totalPages];
}
