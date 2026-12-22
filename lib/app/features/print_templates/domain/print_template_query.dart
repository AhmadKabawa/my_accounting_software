import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

import 'package:accounting_software/app/core/platform/print/print.dart';

enum PrintTemplateStatus { all, active, archived }

enum PrintTemplateSource { all, builtIn, custom }

enum PrintTemplateSort { name, kind }

class PrintTemplateQuery extends Equatable
    implements PagedQuery<PrintTemplateQuery> {
  const PrintTemplateQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
    this.sortBy = PrintTemplateSort.name,
    this.ascending = true,
    this.kind,
    this.status = PrintTemplateStatus.all,
    this.source = PrintTemplateSource.all,
  });

  @override
  final String search;
  @override
  final int page;
  @override
  final int pageSize;
  final PrintTemplateSort sortBy;
  final bool ascending;
  final PrintTemplateKind? kind;
  final PrintTemplateStatus status;
  final PrintTemplateSource source;

  PrintTemplateQuery copyWith({
    String? search,
    int? page,
    int? pageSize,
    PrintTemplateSort? sortBy,
    bool? ascending,
    PrintTemplateKind? kind,
    bool clearKind = false,
    PrintTemplateStatus? status,
    PrintTemplateSource? source,
  }) => PrintTemplateQuery(
    search: search ?? this.search,
    page: page ?? this.page,
    pageSize: pageSize ?? this.pageSize,
    sortBy: sortBy ?? this.sortBy,
    ascending: ascending ?? this.ascending,
    kind: clearKind ? null : kind ?? this.kind,
    status: status ?? this.status,
    source: source ?? this.source,
  );

  @override
  bool get hasActiveFilters =>
      search.trim().isNotEmpty ||
      kind != null ||
      status != PrintTemplateStatus.all ||
      source != PrintTemplateSource.all;

  @override
  PrintTemplateQuery withSearch(String value) =>
      copyWith(search: value, page: 1);

  @override
  PrintTemplateQuery withPage(int value) => copyWith(page: value);

  @override
  PrintTemplateQuery cleared() => copyWith(
    search: '',
    page: 1,
    clearKind: true,
    status: PrintTemplateStatus.all,
    source: PrintTemplateSource.all,
  );

  @override
  List<Object?> get props => [
    search,
    page,
    pageSize,
    sortBy,
    ascending,
    kind,
    status,
    source,
  ];
}
