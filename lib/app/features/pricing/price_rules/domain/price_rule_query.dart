import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

enum PriceRuleMethodFilter { all, markup, margin }
enum PriceRuleCostBasisFilter { all, lastPurchase, average }
enum PriceRuleStatusFilter { all, active, inactive }
enum PriceRuleScopeFilter { any, all, productType, category, brand, product }

class PriceRuleQuery extends Equatable implements PagedQuery<PriceRuleQuery> {
  const PriceRuleQuery({
    this.search = '', this.method = PriceRuleMethodFilter.all,
    this.costBasis = PriceRuleCostBasisFilter.all, this.priceListId,
    this.priceListName, this.targetCurrencyId, this.targetCurrencyCode,
    this.scope = PriceRuleScopeFilter.any,
    this.status = PriceRuleStatusFilter.all, this.sort = 'priority',
    this.ascending = true, this.page = 1, this.pageSize = 25,
  });

  @override final String search;
  final PriceRuleMethodFilter method;
  final PriceRuleCostBasisFilter costBasis;
  final int? priceListId;
  final String? priceListName;
  final int? targetCurrencyId;
  final String? targetCurrencyCode;
  final PriceRuleScopeFilter scope;
  final PriceRuleStatusFilter status;
  final String sort;
  final bool ascending;
  @override final int page;
  @override final int pageSize;

  @override
  bool get hasActiveFilters => search.trim().isNotEmpty ||
      method != PriceRuleMethodFilter.all || costBasis != PriceRuleCostBasisFilter.all ||
      priceListId != null || targetCurrencyId != null || scope != PriceRuleScopeFilter.any ||
      status != PriceRuleStatusFilter.all;
  @override
  PriceRuleQuery withSearch(String value) => copyWith(search: value, page: 1);
  @override
  PriceRuleQuery withPage(int value) => copyWith(page: value);
  @override
  PriceRuleQuery cleared() => PriceRuleQuery(pageSize: pageSize, sort: sort, ascending: ascending);

  PriceRuleQuery copyWith({
    String? search, PriceRuleMethodFilter? method,
    PriceRuleCostBasisFilter? costBasis, int? priceListId,
    String? priceListName, bool clearPriceList = false,
    int? targetCurrencyId, String? targetCurrencyCode, bool clearTargetCurrency = false,
    PriceRuleScopeFilter? scope, PriceRuleStatusFilter? status,
    String? sort, bool? ascending, int? page, int? pageSize,
  }) => PriceRuleQuery(
    search: search ?? this.search,
    method: method ?? this.method,
    costBasis: costBasis ?? this.costBasis,
    priceListId: clearPriceList ? null : priceListId ?? this.priceListId,
    priceListName: clearPriceList ? null : priceListName ?? this.priceListName,
    targetCurrencyId: clearTargetCurrency ? null : targetCurrencyId ?? this.targetCurrencyId,
    targetCurrencyCode: clearTargetCurrency ? null : targetCurrencyCode ?? this.targetCurrencyCode,
    scope: scope ?? this.scope, status: status ?? this.status,
    sort: sort ?? this.sort, ascending: ascending ?? this.ascending,
    page: page ?? this.page, pageSize: pageSize ?? this.pageSize,
  );

  @override
  List<Object?> get props => [search, method, costBasis, priceListId, priceListName, targetCurrencyId, targetCurrencyCode, scope, status, sort, ascending, page, pageSize];
}
