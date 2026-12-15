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
import 'package:accounting_software/app/features/pricing/price_rules/domain/pricing_rule_v2.dart';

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
  Future<ApiResult<PaginatedResult<PricingRuleRow>>> getPriceRules(PriceRuleQuery query);
  Future<ApiResult<Unit>> setPriceRuleActive(int id, bool active);
  Future<ApiResult<Unit>> deletePriceRule(int id);
  Future<ApiResult<List<Map<String, dynamic>>>> getLookup(String table, {String search = ''});
  Future<ApiResult<PaginatedResult<PricingRuleSummary>>> listPricingRules({String? status, int? priceListId, String? search, int limit = 100, int offset = 0});
  Future<ApiResult<PricingRule>> getPricingRule(int id);
  Future<ApiResult<PricingRule>> savePricingRule(PricingRule rule);
  Future<ApiResult<PricingRule>> setPricingRuleStatus(int id, String status);
  Future<ApiResult<bool>> deletePricingRule(int id);
  Future<ApiResult<Unit>> addRuleTarget(int ruleId, String targetType, int targetId);
  Future<ApiResult<Unit>> removeRuleTarget(int ruleId, String targetType, int targetId);
  Future<ApiResult<List<PricingRulePriceList>>> getActivePricingRuleLists();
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
        'select': 'id,name,code,currency_id,price_type,is_default,is_active,updated_at,merged_into_id,currencies(id,code,name)',
        'order': '${q.sort}.${q.ascending ? 'asc' : 'desc'},id.asc',
        if (!q.showMerged) 'merged_into_id': 'is.null',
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
    final rules = await _api.post<List<Map<String, dynamic>>>(PricingEndpoints.listPricingRules,
      data: {'p_price_list_id': id, 'p_limit': 1, 'p_offset': 0},
      fromJsonList: (rows) => rows.cast<Map<String, dynamic>>());
    if (rules is ApiFailure<List<Map<String, dynamic>>>) {
      return ApiFailure<bool>(rules.exception);
    }
    final hasPrices = (prices as ApiSuccess<List<Map<String, dynamic>>>).data.isNotEmpty;
    final hasRules = (rules as ApiSuccess<List<Map<String, dynamic>>>).data.isNotEmpty;
    return ApiSuccess(hasPrices || hasRules);
  }

  @override
  Future<ApiResult<PaginatedResult<PricingRuleRow>>> getPriceRules(PriceRuleQuery q) async {
    final search = q.search.trim();
    final result = await _api.post<List<PricingRuleRow>>(
      PricingEndpoints.listPricingRules,
      data: {
        if (q.status != PriceRuleStatusFilter.all) 'p_status': q.status.name,
        if (q.priceListId != null) 'p_price_list_id': q.priceListId,
        if (search.isNotEmpty) 'p_search': search,
        'p_limit': q.pageSize,
        'p_offset': (q.page - 1) * q.pageSize,
      },
      fromJsonList: (rows) => rows
          .map((row) => PricingRuleRow(row as Map<String, dynamic>))
          .toList(),
    );
    if (result is ApiFailure<List<PricingRuleRow>>) {
      return ApiFailure<PaginatedResult<PricingRuleRow>>(result.exception);
    }
    final data = (result as ApiSuccess<List<PricingRuleRow>>).data;
    final total = data.isEmpty
        ? 0
        : int.tryParse(data.first.json['total_count']?.toString() ?? '') ?? data.length;
    return ApiSuccess(PaginatedResult<PricingRuleRow>(
      items: data,
      totalCount: total,
      currentPage: q.page,
      totalPages: total == 0 ? 0 : (total / q.pageSize).ceil(),
    ));
  }

  @override
  Future<ApiResult<Unit>> setPriceRuleActive(int id, bool active) => _api.post(
    PricingEndpoints.setPricingRuleStatus,
    data: {'p_rule_id': id, 'p_status': active ? 'active' : 'disabled'},
    fromJson: (_) => unit,
  );

  @override
  Future<ApiResult<Unit>> deletePriceRule(int id) => _api.post(
    PricingEndpoints.deletePricingRule,
    data: {'p_rule_id': id},
    fromJson: (_) => unit,
  );

  @override
  Future<ApiResult<List<Map<String, dynamic>>>> getLookup(String table, {String search = ''}) async {
    final endpoint = switch (table) {
      'currencies' => PricingEndpoints.currencies,
      'price_lists' => PricingEndpoints.priceLists,
      'product_types' => PricingEndpoints.productTypes,
      'categories' => PricingEndpoints.categories,
      'brands' => PricingEndpoints.brands,
      'tags' => PricingEndpoints.tags,
      'products' => PricingEndpoints.products,
      _ => throw ArgumentError.value(table, 'table', 'Unsupported pricing lookup'),
    };
    final escaped = PostgrestValue.escapeLike(search.trim());
    final codeField = table == 'products' ? 'model_code' :
      table == 'categories' || table == 'brands' || table == 'tags' ? 'slug' : 'code';
    final select = table == 'products' ? 'id,name,model_code,status' : table == 'price_lists' ? 'id,name,code,is_active,currencies(decimal_places,rounding_increment)' : 'id,name,$codeField,is_active';
    final searchFilter = table == 'products'
      ? '(name.ilike."*$escaped*",model_code.ilike."*$escaped*")'
      : '(name.ilike."*$escaped*",$codeField.ilike."*$escaped*")';
    return _api.get(endpoint, queryParameters: {
      'select': table == 'price_lists' ? 'id,name,code,currency_id,price_type,is_default,is_active,merged_into_id,currencies(code,symbol)' : table == 'currencies' ? 'id,name,code,is_active,is_base' : select, if (table != 'products') 'is_active': 'eq.true', if (table == 'price_lists') 'merged_into_id': 'is.null', 'order': 'name.asc',
      'limit': '100',
      if (escaped.isNotEmpty) 'or': searchFilter,
    }, fromJsonList: (rows) => rows.cast<Map<String, dynamic>>());
  }
  @override
  Future<ApiResult<PaginatedResult<PricingRuleSummary>>> listPricingRules({String? status, int? priceListId, String? search, int limit = 100, int offset = 0}) async {
    final result = await _api.post<List<PricingRuleSummary>>(
      PricingEndpoints.listPricingRules,
      data: {
        if (status != null) 'p_status': status,
        if (priceListId != null) 'p_price_list_id': priceListId,
        if (search != null && search.trim().isNotEmpty) 'p_search': search.trim(),
        'p_limit': limit,
        'p_offset': offset,
      },
      fromJsonList: (rows) => rows.whereType<Map<String, dynamic>>().map(PricingRuleSummary.fromJson).toList(),
    );
    return switch (result) {
      ApiSuccess(:final data) => ApiSuccess(PaginatedResult(
        items: data, totalCount: data.isEmpty ? 0 : data.first.totalCount,
        currentPage: (offset ~/ limit) + 1,
        totalPages: data.isEmpty ? 0 : ((data.first.totalCount / limit).ceil()),
      )),
      ApiFailure(:final exception) => ApiFailure(exception),
    };
  }

  @override
  Future<ApiResult<PricingRule>> getPricingRule(int id) => _api.post(
    PricingEndpoints.getPricingRuleDetail,
    data: {'p_rule_id': id},
    fromJson: PricingRule.fromJson,
  );

  @override
  Future<ApiResult<PricingRule>> savePricingRule(PricingRule rule) => _api.post(
    PricingEndpoints.savePricingRule,
    data: {'p_rule': rule.toSaveJson()},
    fromJson: PricingRule.fromJson,
  );

  @override
  Future<ApiResult<PricingRule>> setPricingRuleStatus(int id, String status) => _api.post(
    PricingEndpoints.setPricingRuleStatus,
    data: {'p_rule_id': id, 'p_status': status},
    fromJson: PricingRule.fromJson,
  );

  @override
  Future<ApiResult<bool>> deletePricingRule(int id) async {
    final result = await _api.post<Map<String, dynamic>>(
      PricingEndpoints.deletePricingRule,
      data: {'p_rule_id': id},
      fromJson: (json) => json,
    );
    return switch (result) {
      ApiSuccess(:final data) => ApiSuccess(data['deleted'] == true),
      ApiFailure(:final exception) => ApiFailure(exception),
    };
  }

  @override
  Future<ApiResult<Unit>> addRuleTarget(int ruleId, String targetType, int targetId) => _api.post(
    PricingEndpoints.addRuleTarget,
    data: {'p_rule_id': ruleId, 'p_target_type': targetType, 'p_target_id': targetId},
    fromJson: (_) => unit,
  );

  @override
  Future<ApiResult<Unit>> removeRuleTarget(int ruleId, String targetType, int targetId) => _api.post(
    PricingEndpoints.removeRuleTarget,
    data: {'p_rule_id': ruleId, 'p_target_type': targetType, 'p_target_id': targetId},
    fromJson: (_) => unit,
  );

  @override
  Future<ApiResult<List<PricingRulePriceList>>> getActivePricingRuleLists() async {
    final result = await _api.get<List<Map<String, dynamic>>>(
      PricingEndpoints.priceLists,
      queryParameters: {
        'select': 'id,name,code,is_active,merged_into_id,currencies(code,symbol)',
        'is_active': 'eq.true',
        'merged_into_id': 'is.null',
        'order': 'name.asc',
      },
      fromJsonList: (rows) => rows.cast<Map<String, dynamic>>(),
    );
    return switch (result) {
      ApiSuccess(:final data) => ApiSuccess(data.map((row) {
        final currency = row['currencies'] as Map<String, dynamic>? ?? const {};
        return PricingRulePriceList(
          id: int.tryParse(row['id'].toString()) ?? 0,
          name: (row['name'] ?? '').toString(),
          code: (row['code'] ?? '').toString(),
          currencyCode: currency['code']?.toString(),
          currencySymbol: currency['symbol']?.toString(),
        );
      }).toList()),
      ApiFailure(:final exception) => ApiFailure(exception),
    };
  }

}
