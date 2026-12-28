import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

enum DamagedSort { product, quantity }

class DamagedStock {
  const DamagedStock({
    required this.variant,
    required this.warehouse,
    required this.branch,
    required this.product,
    required this.sku,
    required this.variantName,
    required this.warehouseName,
    required this.available,
    this.color,
    this.size,
  });
  final int variant, warehouse;
  final int? branch;
  final String? product, sku, variantName, warehouseName, color, size;
  final Decimal available;
  String get key => '$warehouse:$variant';
}

class DamagedQuery extends Equatable implements PagedQuery<DamagedQuery> {
  const DamagedQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
    this.warehouse,
    this.branch,
    this.sort = DamagedSort.product,
    this.ascending = true,
  });
  @override
  final String search;
  @override
  final int page, pageSize;
  final int? warehouse, branch;
  final DamagedSort sort;
  final bool ascending;
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || warehouse != null || branch != null;

  DamagedQuery change({
    String? search,
    int? page,
    int? pageSize,
    (int?,)? warehouse,
    (int?,)? branch,
    DamagedSort? sort,
    bool? ascending,
  }) => DamagedQuery(
    search: search ?? this.search,
    page: page ?? 1,
    pageSize: pageSize ?? this.pageSize,
    warehouse: warehouse == null ? this.warehouse : warehouse.$1,
    branch: branch == null ? this.branch : branch.$1,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
  );

  @override
  DamagedQuery withSearch(String value) => change(search: value);
  @override
  DamagedQuery withPage(int value) => change(page: value);
  @override
  DamagedQuery cleared() =>
      DamagedQuery(pageSize: pageSize, sort: sort, ascending: ascending);

  Map<String, String> get parameters => {
    if (search.isNotEmpty) 'q': search,
    if (warehouse != null) 'warehouse': '$warehouse',
    if (branch != null) 'branch': '$branch',
    if (sort != DamagedSort.product) 'sort': sort.name,
    if (!ascending) 'asc': 'false',
  };

  factory DamagedQuery.fromUri(Map<String, String> p) => DamagedQuery(
    search: p['q'] ?? '',
    warehouse: int.tryParse(p['warehouse'] ?? ''),
    branch: int.tryParse(p['branch'] ?? ''),
    sort:
        DamagedSort.values.where((v) => v.name == p['sort']).firstOrNull ??
        DamagedSort.product,
    ascending: p['asc'] != 'false',
  );

  @override
  List<Object?> get props => [
    search,
    page,
    pageSize,
    warehouse,
    branch,
    sort,
    ascending,
  ];
}
