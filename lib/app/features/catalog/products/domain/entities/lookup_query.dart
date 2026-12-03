import 'package:equatable/equatable.dart';

class LookupQuery extends Equatable {
  const LookupQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = 50,
    this.parentId,
  }) : assert(page > 0),
       assert(pageSize > 0);

  final String search;
  final int page;
  final int pageSize;
  final int? parentId;

  @override
  List<Object?> get props => [search, page, pageSize, parentId];
}
