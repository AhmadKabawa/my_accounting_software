import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

enum PrintTemplateSort { name, kind }

class PrintTemplateQuery extends Equatable
    implements PagedQuery<PrintTemplateQuery> {
  const PrintTemplateQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
    this.sortBy = PrintTemplateSort.name,
    this.ascending = true,
  });

  @override
  final String search;
  @override
  final int page;
  @override
  final int pageSize;
  final PrintTemplateSort sortBy;
  final bool ascending;

  PrintTemplateQuery copyWith({
    String? search,
    int? page,
    int? pageSize,
    PrintTemplateSort? sortBy,
    bool? ascending,
  }) => PrintTemplateQuery(
    search: search ?? this.search,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    sortBy: sortBy ?? this.sortBy,
    ascending: ascending ?? this.ascending,
  );

  @override
  bool get hasActiveFilters => search.trim().isNotEmpty;

  @override
  PrintTemplateQuery withSearch(String value) =>
      copyWith(search: value, page: 1);

  @override
  PrintTemplateQuery withPage(int value) => copyWith(page: value);

  @override
  PrintTemplateQuery cleared() => copyWith(search: '', page: 1);

  @override
  List<Object?> get props => [search, page, pageSize, sortBy, ascending];
}
