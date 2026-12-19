import 'package:equatable/equatable.dart';

class LookupQuery extends Equatable {
  const LookupQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
    this.parentId,
    this.activeOnly = true,
    this.sort,
    this.hasCode,
    this.level = LookupLevel.any,
  }) : assert(page > 0),
       assert(pageSize > 0);

  final String search;
  final int page;
  final int pageSize;
  final int? parentId;
  final bool activeOnly;
  final LookupSort? sort;
  final bool? hasCode;
  final LookupLevel level;

  @override
  List<Object?> get props => [
    search,
    page,
    pageSize,
    parentId,
    activeOnly,
    sort,
    hasCode,
    level,
  ];
}

enum LookupSortField { name, code }

enum LookupLevel { any, rootsOnly, childrenOnly }

class LookupSort extends Equatable {
  const LookupSort({required this.field, this.ascending = true});

  final LookupSortField field;
  final bool ascending;

  @override
  List<Object?> get props => [field, ascending];
}
