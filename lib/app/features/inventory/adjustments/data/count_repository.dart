import 'dart:convert';

import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';

import '../domain/count_query.dart';
import '../domain/stock_adjustment.dart';
import '../presentation/count_keys.dart';

typedef CountRow = Map<String, dynamic>;

class CountStockChanged extends Failure {
  const CountStockChanged(this.variants)
    : super(messageKey: CountKeys.stockChanged);
  final Set<int> variants;
  @override
  List<Object?> get props => [...super.props, variants];
}

class CountMissingCost extends Failure {
  const CountMissingCost(this.variant)
    : super(messageKey: CountKeys.missingCost);
  final int variant;
  @override
  List<Object?> get props => [...super.props, variant];
}

class CountRepository {
  const CountRepository(this.api, {this.preferences});
  final IApiClient api;
  final StorageService? preferences;
  StorageKey _warehouseKey(CountScope s, int? branch) => StorageKey(
    'inventory.stock_count.warehouse.${s.snapshot!.userId}.${branch ?? "all"}',
  );
  Future<int?> defaultWarehouse(
    CountScope s,
    int? branch,
    int? contextWarehouse,
  ) async {
    if (contextWarehouse != null && s.operates(contextWarehouse))
      return contextWarehouse;
    if (s.snapshot == null) return null;
    int? last;
    try {
      last = await preferences?.read<int>(_warehouseKey(s, branch));
    } on CacheException {
      /* Optional preference. */
    }
    if (last != null && s.operates(last)) return last;
    final inBranch = s.writable.where((w) => w.branchId == branch);
    return inBranch.firstOrNull?.id ?? s.writable.firstOrNull?.id;
  }

  Future<void> rememberWarehouse(
    CountScope s,
    int? branch,
    int warehouse,
  ) async {
    if (s.snapshot != null && s.operates(warehouse)) {
      try {
        await preferences?.write<int>(_warehouseKey(s, branch), warehouse);
      } on CacheException {
        /* Saving the document already succeeded. */
      }
    }
  }

  static const endpoint = AppEndpoint('/rest/v1/stock_adjustments');
  static const fields =
      'id,uuid,adjustment_number,warehouse_id,adjustment_date,status,reason,notes,'
      'updated_at,posted_at,reversal_of_id,creator:users!stock_adjustments_created_by_fkey(username),'
      'items:stock_adjustment_items(count)';
  static const lineFields =
      'variant_id,system_quantity:system_quantity::text,'
      'counted_quantity:counted_quantity::text,difference_quantity:difference_quantity::text,notes';

  static Map<String, dynamic> parameters(
    CountQuery q,
    List<int> warehouseIds, {
    bool countOnly = false,
  }) {
    final term = PostgrestValue.escapeLike(q.search.trim());
    final order = switch (q.sort) {
      AdjustmentOrder.date => 'adjustment_date',
      AdjustmentOrder.number => 'adjustment_number',
      AdjustmentOrder.status => 'status',
    };
    return {
      'select': countOnly ? 'id' : fields,
      'warehouse_id': q.warehouse == null
          ? 'in.(${warehouseIds.join(',')})'
          : 'eq.${q.warehouse}',
      if (term.isNotEmpty)
        'or': '(adjustment_number.ilike."*$term*",notes.ilike."*$term*")',
      if (q.status != null)
        'status': 'eq.${q.status == "POSTED_ORIGINAL" ? "POSTED" : q.status}',
      if (q.reasons.isNotEmpty)
        'reason': 'in.(${q.reasons.map((r) => r.code).join(',')})',
      if (q.status == 'POSTED_ORIGINAL')
        'reversal_of_id': 'is.null'
      else if (q.reversal != null)
        'reversal_of_id': q.reversal! ? 'not.is.null' : 'is.null',
      if (q.from != null || q.through != null)
        'and':
            '(${[if (q.from != null) 'adjustment_date.gte.${CountDates.start(q.from!)}', if (q.through != null) 'adjustment_date.lt.${CountDates.end(q.through!)}'].join(',')})',
      'order': '$order.${q.ascending ? "asc" : "desc"},id.asc',
    };
  }

  bool _empty(CountQuery q, CountScope s) =>
      s.warehouses.isEmpty ||
      (q.warehouse != null && !s.warehouses.any((w) => w.id == q.warehouse)) ||
      (q.status == 'POSTED_ORIGINAL' && q.reversal == true);

  Future<Either<Failure, PaginatedResult<StockAdjustment>>> list(
    CountQuery q,
    CountScope s, {
    CancelToken? token,
  }) async {
    if (!s.canRead) return const Left(PermissionFailure());
    if (_empty(q, s))
      return Right(
        PaginatedResult(
          items: const [],
          totalCount: 0,
          currentPage: q.page,
          totalPages: 1,
        ),
      );
    return (await api.getPaginated<StockAdjustment>(
      endpoint,
      fromJson: StockAdjustment.fromJson,
      queryParameters: parameters(q, s.warehouses.map((w) => w.id).toList()),
      parser: PaginatedParserPresets.supabase,
      page: q.page,
      limit: q.pageSize,
      cancelToken: token,
    )).toEither();
  }

  Future<Either<Failure, int?>> count(CountQuery q, CountScope s) async {
    if (!s.canRead) return const Left(PermissionFailure());
    if (_empty(q, s)) return const Right(0);
    return (await api.getPaginated<int>(
      endpoint,
      fromJson: (r) => r['id'] as int,
      queryParameters: parameters(
        q,
        s.warehouses.map((w) => w.id).toList(),
        countOnly: true,
      ),
      parser: PaginatedParserPresets.supabase,
      page: 1,
      limit: 1,
    )).toEither().map((r) => r.totalIsExact ? r.totalCount : null);
  }

  Future<Either<Failure, List<CountRow>>> all(
    String table,
    Map<String, dynamic> params,
  ) async {
    final rows = <CountRow>[];
    for (var page = 1; ; page++) {
      final result = await api.getPaginated<CountRow>(
        AppEndpoint('/rest/v1/$table'),
        fromJson: (r) => r,
        queryParameters: params,
        parser: PaginatedParserPresets.supabase,
        page: page,
        limit: 100,
      );
      switch (result) {
        case ApiFailure<PaginatedResult<CountRow>>(:final exception):
          return Left(ExceptionMapper.map(exception));
        case ApiSuccess<PaginatedResult<CountRow>>(:final data):
          rows.addAll(data.items);
          if (!data.hasNextPage) return Right(rows);
      }
    }
  }

  Future<Either<Failure, StockAdjustment>> detail(int id, CountScope s) async {
    if (!s.canRead || s.warehouses.isEmpty)
      return const Left(PermissionFailure());
    final result = await api.get<List<StockAdjustment>>(
      endpoint,
      fromJsonList: (r) =>
          r.map((j) => StockAdjustment.fromJson(j as CountRow)).toList(),
      queryParameters: {
        'select': fields,
        'id': 'eq.$id',
        'warehouse_id': 'in.(${s.warehouses.map((w) => w.id).join(',')})',
      },
    );
    return result.toEither().flatMap(
      (r) => r.length == 1 ? Right(r.single) : const Left(NotFoundFailure()),
    );
  }

  Future<Either<Failure, List<CountLine>>> lines(int id) async => (await all(
    'stock_adjustment_items',
    {'select': lineFields, 'stock_adjustment_id': 'eq.$id', 'order': 'id.asc'},
  )).map((r) => r.map(CountLine.fromJson).toList());

  Future<Either<Failure, CountRow>> save(CountDraft draft, CountScope s) async {
    if (!draft.valid || !s.operates(draft.warehouse!))
      return const Left(PermissionFailure());
    return _rpc('save_stock_adjustment', draft.payload(s.canCosts));
  }

  Future<Either<Failure, CountRow>> post(int id, int warehouse, CountScope s) =>
      s.operates(warehouse)
      ? _rpc('post_stock_adjustment', {'p_adjustment_id': id})
      : Future.value(const Left(PermissionFailure()));
  Future<Either<Failure, CountRow>> reverse(
    StockAdjustment a,
    String reason,
    CountScope s,
  ) {
    if (!s.operates(a.warehouse))
      return Future.value(const Left(PermissionFailure()));
    if (!a.canReverse || reason.trim().isEmpty)
      return Future.value(const Left(ValidationFailure()));
    return _rpc('reverse_stock_adjustment', {
      'p_adjustment_id': a.id,
      'p_reason': reason.trim(),
    });
  }

  Future<Either<Failure, Unit>> deleteDraft(
    StockAdjustment row,
    CountScope s,
  ) async {
    if (!s.operates(row.warehouse) || !row.draft)
      return const Left(PermissionFailure());
    final deleted = (await api.delete(
      endpoint,
      queryParameters: {
        'id': 'eq.${row.id}',
        'status': 'eq.DRAFT',
        'updated_at': 'eq.${row.version}',
      },
    )).toEither();
    if (deleted.isLeft()) return deleted;
    final remaining = await detail(row.id, s);
    return remaining.fold(
      (f) => f is NotFoundFailure ? const Right(unit) : Left(f),
      (_) =>
          const Left(ValidationFailure(messageKey: CountKeys.versionConflict)),
    );
  }

  Future<Either<Failure, CountRow>> _rpc(
    String name,
    Map<String, Object?> payload,
  ) async {
    final result = await api.post<CountRow>(
      AppEndpoint('/rest/v1/rpc/$name'),
      data: payload,
      fromJson: (r) => r,
    );
    return result.when<Either<Failure, CountRow>>(
      success: (r) => Right(r),
      failure: (e) {
        if (e is ApiException) {
          if (e.message == 'STOCK_CHANGED') {
            Set<int> ids = {};
            try {
              final raw = jsonDecode(e.details ?? '') as Map;
              ids = (raw['variant_ids'] as List).whereType<int>().toSet();
            } on FormatException {
              /* The refresh still checks every line. */
            } on TypeError {
              /* Malformed detail: refresh every line. */
            }
            return Left(CountStockChanged(ids));
          }
          if (e.details == 'STOCK_ADJUSTMENT_VERSION_CONFLICT') {
            return const Left(
              ValidationFailure(messageKey: CountKeys.versionConflict),
            );
          }
          if (e.errorCode == 'ERP22') {
            final m = RegExp(
              r'item_id=\d+;variant_id=(\d+)',
            ).firstMatch(e.details ?? '');
            if (m != null)
              return Left(CountMissingCost(int.parse(m.group(1)!)));
          }
        }
        return Left(ExceptionMapper.map(e));
      },
    );
  }

  Future<Either<Failure, Map<int, Decimal>>> balances(
    int warehouse,
    CountScope scope,
  ) async {
    if (!scope.operates(warehouse)) return const Left(PermissionFailure());
    final response = await all('rpc/stock_adjustment_balances', {
      'p_warehouse_id': warehouse,
      'order': 'variant_id.asc',
    });
    return response.map(
      (rows) => {
        for (final r in rows)
          r['variant_id'] as int: Decimal.parse(
            r['quantity_on_hand'].toString(),
          ),
      },
    );
  }

  Future<Either<Failure, int?>> barcode(String barcode) async =>
      (await all('barcodes', {
        'select': 'variant_id',
        'barcode': 'eq.$barcode',
        'is_active': 'eq.true',
        'order': 'id.asc',
      })).map((r) => r.firstOrNull?['variant_id'] as int?);
  Future<Either<Failure, List<CountRow>>> movements(int id) => all(
    'rpc/stock_adjustment_movements',
    {'p_adjustment_id': id, 'order': 'id.asc'},
  );
  Future<Either<Failure, List<CountRow>>> related(int id) =>
      all('stock_adjustments', {
        'select': 'id,adjustment_number',
        'reversal_of_id': 'eq.$id',
        'order': 'id.asc',
      });
}
