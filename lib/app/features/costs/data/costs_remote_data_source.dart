import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/costs/data/costs_endpoints.dart';
import 'package:accounting_software/app/features/costs/domain/cost_adjustment.dart';
import 'package:accounting_software/app/features/costs/domain/cost_change_preview.dart';
import 'package:accounting_software/app/features/costs/domain/cost_entry.dart';
import 'package:accounting_software/app/features/costs/domain/cost_currency.dart';
import 'package:accounting_software/app/features/costs/domain/costs_query.dart';

abstract interface class CostsRemoteDataSource {
  Future<ApiResult<List<CostCurrency>>> getActiveCurrencies();
  Future<ApiResult<PaginatedResult<CostEntry>>> getCosts(CostsQuery query);
  Future<ApiResult<PaginatedResult<CostAdjustment>>> getHistory({
    required int page,
    required int pageSize,
    String? targetType,
    DateTime? from,
    DateTime? to,
  });
  Future<ApiResult<List<int>>> getProductVariantIds(int productId);
  Future<ApiResult<List<CostChangePreview>>> previewChange({
    required List<int> variantIds,
    required String newCost,
  });
  Future<ApiResult<Unit>> setVariantCost({
    required int variantId,
    required String cost,
    required int currencyId,
    required String reason,
  });
  Future<ApiResult<Unit>> setModelCost({
    required int productId,
    required String cost,
    required int currencyId,
    required String reason,
  });
}

class CostsRemoteDataSourceImpl implements CostsRemoteDataSource {
  const CostsRemoteDataSourceImpl(this._api);
  final IApiClient _api;

  DateTime _dayAfter(DateTime value) => value.isUtc
      ? DateTime.utc(value.year, value.month, value.day + 1)
      : DateTime(value.year, value.month, value.day + 1);

  @override
  Future<ApiResult<List<CostCurrency>>> getActiveCurrencies() => _api.get(
    CostsEndpoints.currencies,
    queryParameters: {
      'select': 'id,code,name,decimal_places,is_base',
      'is_active': 'eq.true',
      'order': 'is_base.desc,code.asc',
      'limit': '100',
    },
    fromJsonList: (rows) => rows
        .map((row) => CostCurrency.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList(),
  );

  @override
  Future<ApiResult<PaginatedResult<CostEntry>>> getCosts(
    CostsQuery q,
  ) => _api.getPaginated<CostEntry>(
    CostsEndpoints.variantCosts,
    fromJson: CostEntry.fromJson,
    page: q.page,
    limit: q.pageSize,
    parser: PaginatedParserPresets.supabase,
    queryParameters: {
      'select': 'variant_id,currency_id,average_cost,last_purchase_cost,updated_at,'
          'currencies(code,decimal_places,rounding_increment,rounding_method),product_variants(sku,variant_name,products(id,name))',
      'order': '${q.sort}.${q.ascending ? 'asc' : 'desc'},variant_id.asc',
      if (q.currencyId != null) 'currency_id': 'eq.${q.currencyId}',
      if (q.search.trim().isNotEmpty)
        'or': '(product_variants.sku.ilike.*${q.search.trim()}*,'
            'product_variants.products.name.ilike.*${q.search.trim()}*)',
    },
  );

  @override
  Future<ApiResult<PaginatedResult<CostAdjustment>>> getHistory({
    required int page,
    required int pageSize,
    String? targetType,
    DateTime? from,
    DateTime? to,
  }) => _api.getPaginated<CostAdjustment>(
    CostsEndpoints.adjustments,
    fromJson: CostAdjustment.fromJson,
    page: page,
    limit: pageSize,
    parser: PaginatedParserPresets.supabase,
    queryParameters: {
      'select': 'id,target_type,target_id,old_cost_base,new_cost_base,'
          'input_cost,input_currency_id,currencies(code,decimal_places,rounding_increment,rounding_method),reason,created_at',
      'order': 'created_at.desc,id.desc',
      if (targetType != null && targetType.isNotEmpty)
        'target_type': 'eq.$targetType',
      if (from != null) 'created_at': 'gte.${from.toUtc().toIso8601String()}',
      if (to != null)
        'and': '(created_at.lt.${_dayAfter(to).toUtc().toIso8601String()})',
    },
  );

  @override
  Future<ApiResult<List<int>>> getProductVariantIds(int productId) => _api.get(
    CostsEndpoints.productVariants,
    queryParameters: {
      'select': 'id',
      'product_id': 'eq.$productId',
      'order': 'id.asc',
      'limit': '1000',
    },
    fromJsonList: (rows) => rows
        .map((row) => int.tryParse((row['id'] ?? '').toString()) ?? 0)
        .where((id) => id > 0)
        .toList(),
  );

  @override
  Future<ApiResult<List<CostChangePreview>>> previewChange({
    required List<int> variantIds,
    required String newCost,
  }) => _api.post(
    CostsEndpoints.previewCostChange,
    data: {'p_variant_ids': variantIds, 'p_new_cost': newCost},
    fromJsonList: (rows) => rows
        .whereType<Map<String, dynamic>>()
        .map(CostChangePreview.fromJson)
        .toList(),
  );

  @override
  Future<ApiResult<Unit>> setVariantCost({
    required int variantId,
    required String cost,
    required int currencyId,
    required String reason,
  }) => _api.post(
    CostsEndpoints.setVariantCost,
    data: {
      'p_variant': variantId,
      'p_cost': cost,
      'p_currency': currencyId,
      'p_reason': reason.trim(),
    },
    fromJson: (_) => unit,
  );

  @override
  Future<ApiResult<Unit>> setModelCost({
    required int productId,
    required String cost,
    required int currencyId,
    required String reason,
  }) => _api.post(
    CostsEndpoints.setModelCost,
    data: {
      'p_product': productId,
      'p_cost': cost,
      'p_currency': currencyId,
      'p_reason': reason.trim(),
    },
    fromJson: (_) => unit,
  );
}
