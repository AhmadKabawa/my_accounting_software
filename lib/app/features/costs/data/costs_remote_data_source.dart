import 'cost_batch_history_remote.dart';
import 'package:accounting_software/app/core/foundation/costs/accounting_cost_operations.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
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
    int? productId,
    DateTime? from,
    DateTime? to,
  });
  Future<ApiResult<List<int>>> getProductVariantIds(int productId);
  Future<ApiResult<List<CostChangePreview>>> previewChange({
    required List<int> variantIds,
    required String newCost,
    CostCurrency? currency,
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
  bool _searchWasTruncated = false;
  @override
  bool get searchWasTruncated => _searchWasTruncated;

  DateTime _dayAfter(DateTime value) => value.isUtc
      ? value.add(const Duration(days: 1))
      : DateTime(value.year, value.month, value.day + 1);

  @override
  Future<ApiResult<List<CostCurrency>>>
  getActiveCurrencies() => _api.get<List<CostCurrency>>(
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
          (row) => CostCurrency.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList(),
  );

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
    int? productId,
    DateTime? from,
    DateTime? to,
  }) => CostBatchHistoryRemote(_api).load(
    page: page,
    pageSize: pageSize,
    productId: productId,
    from: from,
    to: to == null ? null : _dayAfter(to),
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
    CostCurrency? currency,
  }) async {
    if (currency != null) {
      final converted = await _api.post<List<CostChangePreview>>(
        CostsEndpoints.previewVariantsCost,
        data: {
          'p_variant_ids': variantIds,
          'p_cost': newCost,
          'p_currency': currency.id,
        },
        fromJsonList: (rows) => _decodePreview(rows, preserveMissing: true),
      );
      if (!currency.isBase ||
          !converted.toEither().fold(
            (failure) => failure is NotFoundFailure,
            (_) => false,
          )) {
        return converted;
      }
    }
    return _api.post(
      CostsEndpoints.previewCostChange,
      data: {'p_variant_ids': variantIds, 'p_new_cost': newCost},
      fromJsonList: _decodePreview,
    );
  }

  static List<CostChangePreview> _decodePreview(
    List<dynamic> rows, {
    bool preserveMissing = false,
  }) => rows
      .whereType<Map<String, dynamic>>()
      .map(
        (row) =>
            CostChangePreview.fromJson(row, preserveMissing: preserveMissing),
      )
      .toList();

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
