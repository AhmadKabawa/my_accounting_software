import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'cost_batch_history_remote.dart';
import 'package:accounting_software/app/core/foundation/costs/accounting_cost_operations.dart';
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
  bool get searchWasTruncated;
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
  Future<ApiResult<CostBatchResult>> setVariantsCost({
    required List<int> variantIds,
    required String cost,
    required int currencyId,
    required String reason,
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
  CostsRemoteDataSourceImpl(this._api);
  final IApiClient _api;
  CostCurrency? _baseCurrency;
  bool _searchWasTruncated = false;
  @override
  bool get searchWasTruncated => _searchWasTruncated;

  DateTime _dayAfter(DateTime value) => value.isUtc
      ? value.add(const Duration(days: 1))
      : DateTime(value.year, value.month, value.day + 1);

  @override
  Future<ApiResult<List<CostCurrency>>> getActiveCurrencies() async {
    final result = await _api.get<List<CostCurrency>>(
      CostsEndpoints.currencies,
      queryParameters: {
        'select':
            'id,code,name,decimal_places,is_base,rounding_increment,rounding_method',
        'is_active': 'eq.true',
        'order': 'is_base.desc,code.asc',
        'limit': '100',
      },
      fromJsonList: (rows) => rows
          .map(
            (row) =>
                CostCurrency.fromJson(Map<String, dynamic>.from(row as Map)),
          )
          .toList(),
    );
    if (result is ApiSuccess<List<CostCurrency>>) {
      for (final currency in result.data) {
        if (currency.isBase) {
          _baseCurrency = currency;
          break;
        }
      }
    }
    return result;
  }

  String _cleanSearch(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[,()*%\\]'), '').trim();
    return cleaned.length > 60 ? cleaned.substring(0, 60) : cleaned;
  }

  Future<ApiResult<List<int>>> _searchVariantIds(String q) async {
    _searchWasTruncated = false;
    if (q.isEmpty) return const ApiSuccess(<int>[]);
    final variants = await _api.get<List<int>>(
      CostsEndpoints.productVariants,
      queryParameters: {
        'select': 'id',
        'or': '(sku.ilike.*$q*,variant_name.ilike.*$q*)',
        'limit': '500',
      },
      fromJsonList: (rows) => rows
          .map((row) => int.tryParse((row['id'] ?? '').toString()) ?? 0)
          .where((id) => id > 0)
          .toList(),
    );
    if (variants is ApiFailure<List<int>>) return variants;
    final ids = <int>{...(variants as ApiSuccess<List<int>>).data};
    final products = await _api.get<List<int>>(
      CostsEndpoints.products,
      queryParameters: {'select': 'id', 'name': 'ilike.*$q*', 'limit': '200'},
      fromJsonList: (rows) => rows
          .map((row) => int.tryParse((row['id'] ?? '').toString()) ?? 0)
          .where((id) => id > 0)
          .toList(),
    );
    if (products is ApiFailure<List<int>>) return products;
    final productIds = (products as ApiSuccess<List<int>>).data;
    if (productIds.isNotEmpty) {
      final productVariants = await _api.get<List<int>>(
        CostsEndpoints.productVariants,
        queryParameters: {
          'select': 'id',
          'product_id': 'in.(${productIds.join(',')})',
          'limit': '500',
        },
        fromJsonList: (rows) => rows
            .map((row) => int.tryParse((row['id'] ?? '').toString()) ?? 0)
            .where((id) => id > 0)
            .toList(),
      );
      if (productVariants is ApiFailure<List<int>>) return productVariants;
      ids.addAll((productVariants as ApiSuccess<List<int>>).data);
    }
    _searchWasTruncated = ids.length > 500;
    final sorted = ids.toList()..sort();
    return ApiSuccess(sorted.take(500).toList());
  }

  @override
  Future<ApiResult<PaginatedResult<CostEntry>>> getCosts(CostsQuery q) async {
    const select =
        'variant_id,currency_id,average_cost,last_purchase_cost,updated_at,currencies(code,decimal_places,rounding_increment,rounding_method),product_variants(sku,variant_name,products(id,name))';
    final search = _cleanSearch(q.search);
    if (search.isEmpty) {
      _searchWasTruncated = false;
      return _api.getPaginated<CostEntry>(
        CostsEndpoints.variantCosts,
        fromJson: CostEntry.fromJson,
        page: q.page,
        limit: q.pageSize,
        parser: PaginatedParserPresets.supabase,
        queryParameters: {
          'select': select,
          'order': '${q.sort}.${q.ascending ? 'asc' : 'desc'},variant_id.asc',
          if (q.currencyId != null) 'currency_id': 'eq.${q.currencyId}',
        },
      );
    }
    final matches = await _searchVariantIds(search);
    if (matches is ApiFailure<List<int>>) return ApiFailure(matches.exception);
    final ids = (matches as ApiSuccess<List<int>>).data;
    if (ids.isEmpty) {
      return ApiSuccess(
        PaginatedResult<CostEntry>(
          items: const [],
          totalCount: 0,
          currentPage: q.page,
          totalPages: 0,
        ),
      );
    }
    return _api.getPaginated<CostEntry>(
      CostsEndpoints.variantCosts,
      fromJson: CostEntry.fromJson,
      page: q.page,
      limit: q.pageSize,
      parser: PaginatedParserPresets.supabase,
      queryParameters: {
        'select': select,
        'order': '${q.sort}.${q.ascending ? 'asc' : 'desc'},variant_id.asc',
        'variant_id': 'in.(${ids.join(',')})',
        if (q.currencyId != null) 'currency_id': 'eq.${q.currencyId}',
      },
    );
  }

  @override
  Future<ApiResult<PaginatedResult<CostAdjustment>>> getHistory({
    required int page,
    required int pageSize,
    String? targetType,
    DateTime? from,
    DateTime? to,
  }) async {
    if (AppConfig.productActivity) {
      return CostBatchHistoryRemote(_api).load(
        page: page,
        pageSize: pageSize,
        productId: targetType == null || targetType.isEmpty
            ? null
            : int.tryParse(targetType) ?? -1,
        from: from,
        to: to == null ? null : _dayAfter(to),
      );
    }
    final result = await _api.getPaginated<CostAdjustment>(
      CostsEndpoints.adjustments,
      fromJson: CostAdjustment.fromJson,
      page: page,
      limit: pageSize,
      parser: PaginatedParserPresets.supabase,
      queryParameters: {
        'select':
            'id,target_type,target_id,old_cost_base,new_cost_base,'
            'input_cost,input_currency_id,currencies(code,decimal_places,rounding_increment,rounding_method),reason,created_at',
        'order': 'created_at.desc,id.desc',
        if (targetType != null && targetType.isNotEmpty)
          'target_type': 'eq.$targetType',
        if (from != null) 'created_at': 'gte.${from.toUtc().toIso8601String()}',
        if (to != null)
          'and': '(created_at.lt.${_dayAfter(to).toUtc().toIso8601String()})',
      },
    );
    if (result is! ApiSuccess<PaginatedResult<CostAdjustment>>) return result;
    final rows = result.data.items;
    final variantIds = rows
        .where((row) => row.targetType == 'VARIANT')
        .map((row) => row.targetId)
        .toSet()
        .toList();
    final productIds = rows
        .where((row) => row.targetType == 'PRODUCT')
        .map((row) => row.targetId)
        .toSet()
        .toList();
    final names = <String, String>{};
    if (_baseCurrency == null) {
      await getActiveCurrencies();
    }
    final baseDecimalPlaces = _baseCurrency?.decimalPlaces ?? 2;
    final baseRoundingIncrement = _baseCurrency?.roundingIncrement ?? '0';
    final baseRoundingMethod = _baseCurrency?.roundingMethod ?? 'HALF_UP';

    if (variantIds.isNotEmpty) {
      final lookup = await _api.get<List<Map<String, dynamic>>>(
        CostsEndpoints.productVariants,
        queryParameters: {
          'select': 'id,sku,variant_name,products(name)',
          'id': 'in.(${variantIds.join(',')})',
        },
        fromJsonList: (items) =>
            items.map((item) => Map<String, dynamic>.from(item)).toList(),
      );
      if (lookup is ApiSuccess<List<Map<String, dynamic>>>) {
        for (final item in lookup.data) {
          final product = item['products'] as Map<String, dynamic>? ?? const {};
          final productName = (product['name'] ?? '').toString();
          final sku = (item['sku'] ?? '').toString();
          if (productName.isNotEmpty || sku.isNotEmpty) {
            names['VARIANT:${item['id']}'] = productName.isEmpty
                ? sku
                : (sku.isEmpty ? productName : '$productName · $sku');
          }
        }
      }
    }
    if (productIds.isNotEmpty) {
      final lookup = await _api.get<List<Map<String, dynamic>>>(
        CostsEndpoints.products,
        queryParameters: {
          'select': 'id,name',
          'id': 'in.(${productIds.join(',')})',
        },
        fromJsonList: (items) =>
            items.map((item) => Map<String, dynamic>.from(item)).toList(),
      );
      if (lookup is ApiSuccess<List<Map<String, dynamic>>>) {
        for (final item in lookup.data) {
          final name = (item['name'] ?? '').toString();
          if (name.isNotEmpty) names['PRODUCT:${item['id']}'] = name;
        }
      }
    }
    return ApiSuccess(
      PaginatedResult<CostAdjustment>(
        items: rows
            .map(
              (row) => row.copyWith(
                targetName:
                    names['${row.targetType}:${row.targetId}'] ??
                    '#${row.targetId}',
                baseCurrencyDecimalPlaces: baseDecimalPlaces,
                baseCurrencyRoundingIncrement: baseRoundingIncrement,
                baseCurrencyRoundingMethod: baseRoundingMethod,
              ),
            )
            .toList(),
        totalCount: result.data.totalCount,
        currentPage: result.data.currentPage,
        totalPages: result.data.totalPages,
        isFromCache: result.data.isFromCache,
      ),
    );
  }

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
  Future<ApiResult<CostBatchResult>> setVariantsCost({
    required List<int> variantIds,
    required String cost,
    required int currencyId,
    required String reason,
  }) => _api.post(
    CostsEndpoints.setVariantsCost,
    data: {
      'p_variant_ids': variantIds.toSet().toList(),
      'p_cost': cost,
      'p_currency': currencyId,
      'p_reason': reason.trim(),
    },
    fromJsonList: (rows) {
      final row = rows.single as Map;
      return CostBatchResult(
        batchId: row['batch_id'] as String,
        affectedCount: row['affected_count'] as int,
      );
    },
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
