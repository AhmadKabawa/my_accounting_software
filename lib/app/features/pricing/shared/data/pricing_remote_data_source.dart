import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/pricing/shared/data/pricing_endpoints.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list_query.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule_query.dart';

class PricingListRow {
  const PricingListRow(this.json);
  final Map<String, dynamic> json;
}
class PricingRuleRow {
  const PricingRuleRow(this.json);
  final Map<String, dynamic> json;
}

abstract interface class PricingRemoteDataSource {
  Future<ApiResult<PaginatedResult<PricingListRow>>> getPriceLists(PriceListQuery query);
  Future<ApiResult<PricingListRow>> savePriceList({int? id, required Map<String, dynamic> body});
  Future<ApiResult<Unit>> setPriceListActive(int id, bool active);
  Future<ApiResult<Unit>> setDefaultPriceList(int id);
  Future<ApiResult<bool>> hasPriceListReferences(int id);
  Future<ApiResult<PaginatedResult<PricingRuleRow>>> getPriceRules(PriceRuleQuery query);
  Future<ApiResult<PricingRuleRow>> savePriceRule({int? id, required Map<String, dynamic> body});
  Future<ApiResult<bool>> hasActiveRuleConflict({int? excludingId, required Map<String, dynamic> body});
  Future<ApiResult<Unit>> setPriceRuleActive(int id, bool active);
  Future<ApiResult<Unit>> deletePriceRule(int id);
  Future<ApiResult<List<Map<String, dynamic>>>> getLookup(String table, {String search = ''});
}

class PricingRemoteDataSourceImpl implements PricingRemoteDataSource {
  const PricingRemoteDataSourceImpl(this._api);
  final IApiClient _api;

  @override
  Future<ApiResult<PaginatedResult<PricingListRow>>> getPriceLists(PriceListQuery q) {
    final search = PostgrestValue.escapeLike(q.search.trim());
    return _api.getPaginated<PricingListRow>(
      PricingEndpoints.priceLists,
      fromJson: PricingListRow.new,
      page: q.page, limit: q.pageSize, parser: PaginatedParserPresets.supabase,
      queryParameters: {
        'select': 'id,name,code,currency_id,price_type,is_default,is_active,created_at,currencies(id,code,name)',
        'order': '${q.sort}.${q.ascending ? 'asc' : 'desc'},id.asc',
        if (search.isNotEmpty) 'or': '(name.ilike."*$search*",code.ilike."*$search*")',
        if (q.type != PriceListTypeFilter.all) 'price_type': 'eq.${q.type.name}',
        if (q.currencyId != null) 'currency_id': 'eq.${q.currencyId}',
        if (q.status == PriceListStatusFilter.active) 'is_active': 'eq.true',
        if (q.status == PriceListStatusFilter.inactive) 'is_active': 'eq.false',
      },
    );
  }

  @override
  Future<ApiResult<PricingListRow>> savePriceList({int? id, required Map<String, dynamic> body}) =>
      id == null
          ? _api.post(PricingEndpoints.priceLists, data: body,
              options: Options(headers: {'Prefer': 'return=representation'}),
              fromJsonList: (rows) => PostgrestValue.single(rows, (m) => PricingListRow(m), what: 'price list'))
          : _api.patch(PricingEndpoints.priceLists, queryParameters: {'id': 'eq.$id'},
              data: body, options: Options(headers: {'Prefer': 'return=representation'}),
              fromJsonList: (rows) => PostgrestValue.single(rows, (m) => PricingListRow(m), what: 'price list'));

  @override
  Future<ApiResult<Unit>> setPriceListActive(int id, bool active) => _api.patch(
    PricingEndpoints.priceLists, queryParameters: {'id': 'eq.$id'},
    data: {'is_active': active}, options: Options(headers: {'Prefer': 'return=minimal'}),
    fromJson: (_) => unit,
  );

  @override
  Future<ApiResult<Unit>> setDefaultPriceList(int id) => _api.post(
    PricingEndpoints.setDefaultPriceList, data: {'p_price_list_id': id},
    options: Options(headers: {'Prefer': 'return=minimal'}), fromJson: (_) => unit,
  );

  @override
  Future<ApiResult<bool>> hasPriceListReferences(int id) async {
    final prices = await _api.get<List<Map<String, dynamic>>>(PricingEndpoints.variantPrices,
      queryParameters: {'select': 'id', 'price_list_id': 'eq.$id', 'limit': '1'},
      fromJsonList: (rows) => rows.cast<Map<String, dynamic>>());
    if (prices is ApiFailure<List<Map<String, dynamic>>>) {
      return ApiFailure<bool>(prices.exception);
    }
    final rules = await _api.get<List<Map<String, dynamic>>>(PricingEndpoints.priceRules,
      queryParameters: {'select': 'id', 'price_list_id': 'eq.$id', 'limit': '1'},
      fromJsonList: (rows) => rows.cast<Map<String, dynamic>>());
    if (rules is ApiFailure<List<Map<String, dynamic>>>) {
      return ApiFailure<bool>(rules.exception);
    }
    final hasPrices = (prices as ApiSuccess<List<Map<String, dynamic>>>).data.isNotEmpty;
    final hasRules = (rules as ApiSuccess<List<Map<String, dynamic>>>).data.isNotEmpty;
    return ApiSuccess(hasPrices || hasRules);
  }

  @override
  Future<ApiResult<PaginatedResult<PricingRuleRow>>> getPriceRules(PriceRuleQuery q) {
    final search = PostgrestValue.escapeLike(q.search.trim());
    final scopeColumn = switch (q.scope) {
      PriceRuleScopeFilter.productType => 'product_type_id',
      PriceRuleScopeFilter.category => 'category_id',
      PriceRuleScopeFilter.brand => 'brand_id',
      PriceRuleScopeFilter.product => 'product_id',
      _ => null,
    };
    return _api.getPaginated<PricingRuleRow>(
      PricingEndpoints.priceRules, fromJson: PricingRuleRow.new,
      page: q.page, limit: q.pageSize, parser: PaginatedParserPresets.supabase,
      queryParameters: {
        'select': 'id,name,code,calculation_method,percentage,cost_basis,product_type_id,category_id,brand_id,product_id,price_list_id,target_currency_id,priority,is_active,created_at,price_lists(id,name,code),target_currency:currencies(id,code),product_types(id,name),categories(id,name),brands(id,name),products(id,name)',
        'order': '${q.sort}.${q.ascending ? 'asc' : 'desc'},id.asc',
        if (search.isNotEmpty) 'or': '(name.ilike."*$search*",code.ilike."*$search*")',
        if (q.method != PriceRuleMethodFilter.all) 'calculation_method': 'eq.${q.method.name}',
        if (q.costBasis != PriceRuleCostBasisFilter.all)
          'cost_basis': 'eq.${q.costBasis == PriceRuleCostBasisFilter.lastPurchase ? 'last_purchase' : 'average'}',
        if (q.priceListId != null) 'price_list_id': 'eq.${q.priceListId}',
        if (q.targetCurrencyId != null) 'target_currency_id': 'eq.${q.targetCurrencyId}',
        if (scopeColumn != null) '$scopeColumn': 'not.is.null',
        if (q.scope == PriceRuleScopeFilter.all) 'product_type_id': 'is.null',
        if (q.scope == PriceRuleScopeFilter.all) 'category_id': 'is.null',
        if (q.scope == PriceRuleScopeFilter.all) 'brand_id': 'is.null',
        if (q.scope == PriceRuleScopeFilter.all) 'product_id': 'is.null',
        if (q.status == PriceRuleStatusFilter.active) 'is_active': 'eq.true',
        if (q.status == PriceRuleStatusFilter.inactive) 'is_active': 'eq.false',
      },
    );
  }

  @override
  Future<ApiResult<PricingRuleRow>> savePriceRule({int? id, required Map<String, dynamic> body}) =>
      id == null
          ? _api.post(PricingEndpoints.priceRules, data: body,
              options: Options(headers: {'Prefer': 'return=representation'}),
              fromJsonList: (rows) => PostgrestValue.single(rows, (m) => PricingRuleRow(m), what: 'price rule'))
          : _api.patch(PricingEndpoints.priceRules, queryParameters: {'id': 'eq.$id'},
              data: body, options: Options(headers: {'Prefer': 'return=representation'}),
              fromJsonList: (rows) => PostgrestValue.single(rows, (m) => PricingRuleRow(m), what: 'price rule'));

  @override
  Future<ApiResult<bool>> hasActiveRuleConflict({int? excludingId, required Map<String, dynamic> body}) async {
    final query = <String, dynamic>{
      'select': 'id', 'priority': 'eq.${body['priority']}',
      'is_active': 'eq.true', 'limit': '1',
      if (excludingId != null) 'id': 'neq.$excludingId',
    };
    for (final field in ['price_list_id','product_type_id','category_id','brand_id','product_id']) {
      final value = body[field];
      query[field] = value == null ? 'is.null' : 'eq.$value';
    }
    final result = await _api.get<List<Map<String, dynamic>>>(
      PricingEndpoints.priceRules, queryParameters: query,
      fromJsonList: (rows) => rows.cast<Map<String, dynamic>>(),
    );
    return switch (result) {
      ApiSuccess(:final data) => ApiSuccess(data.isNotEmpty),
      ApiFailure(:final exception) => ApiFailure(exception),
    };
  }

  @override
  Future<ApiResult<Unit>> setPriceRuleActive(int id, bool active) => _api.patch(
    PricingEndpoints.priceRules, queryParameters: {'id': 'eq.$id'},
    data: {'is_active': active}, options: Options(headers: {'Prefer': 'return=minimal'}),
    fromJson: (_) => unit,
  );

  @override
  Future<ApiResult<Unit>> deletePriceRule(int id) => _api.delete(
    PricingEndpoints.priceRules, queryParameters: {'id': 'eq.$id'},
    options: Options(headers: {'Prefer': 'return=minimal'}),
  );

  @override
  Future<ApiResult<List<Map<String, dynamic>>>> getLookup(String table, {String search = ''}) async {
    final endpoint = switch (table) {
      'currencies' => PricingEndpoints.currencies,
      'price_lists' => PricingEndpoints.priceLists,
      'product_types' => PricingEndpoints.productTypes,
      'categories' => PricingEndpoints.categories,
      'brands' => PricingEndpoints.brands,
      'products' => PricingEndpoints.products,
      _ => throw ArgumentError.value(table, 'table', 'Unsupported pricing lookup'),
    };
    final escaped = PostgrestValue.escapeLike(search.trim());
    final codeField = table == 'products' ? 'model_code' :
      table == 'categories' || table == 'brands' ? 'slug' : 'code';
    final select = table == 'products' ? 'id,name,model_code,status' : table == 'price_lists' ? 'id,name,code,is_active,currencies(decimal_places,rounding_increment)' : 'id,name,$codeField,is_active';
    final searchFilter = table == 'products'
      ? '(name.ilike."*$escaped*",model_code.ilike."*$escaped*")'
      : '(name.ilike."*$escaped*",$codeField.ilike."*$escaped*")';
    return _api.get(endpoint, queryParameters: {
      'select': select, if (table != 'products') 'is_active': 'eq.true', 'order': 'name.asc',
      'limit': '100',
      if (escaped.isNotEmpty) 'or': searchFilter,
    }, fromJsonList: (rows) => rows.cast<Map<String, dynamic>>());
  }
}
