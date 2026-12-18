/// Query constraints accepted by the server-side costs list.
class CostsQuery {
  const CostsQuery({
    this.page = 1,
    this.pageSize = 25,
    this.sort = 'updated_at',
    this.ascending = false,
    this.search = '',
    this.currencyId,
  }) : assert(page > 0),
       assert(pageSize > 0),
       assert(sort == 'updated_at' ||
           sort == 'average_cost' ||
           sort == 'last_purchase_cost');

  final int page;
  final int pageSize;
  final String sort;
  final bool ascending;
  final String search;
  final int? currencyId;
}
