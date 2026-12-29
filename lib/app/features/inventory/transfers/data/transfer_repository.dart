import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';

import '../../adjustments/data/count_repository.dart';
import '../../adjustments/domain/stock_adjustment.dart';
import '../domain/stock_transfer.dart';
import '../domain/transfer_draft.dart';
import '../domain/transfer_query.dart';
import '../presentation/transfer_keys.dart';

typedef TransferRow = Map<String, dynamic>;

class TransferRepository {
  const TransferRepository(this.api, this.catalogSource);
  final IApiClient api;
  final CountRepository catalogSource;
  static const endpoint = AppEndpoint('/rest/v1/stock_transfers');
  static const fields =
      'id,uuid,transfer_number,from_warehouse_id,to_warehouse_id,status,'
      'requested_at,approved_at,shipped_at,received_at,notes,updated_at,'
      'creator:users!stock_transfers_created_by_fkey(username),'
      'approver:users!stock_transfers_approved_by_fkey(username),'
      'shipper:users!stock_transfers_shipped_by_fkey(username),'
      'receiver:users!stock_transfers_received_by_fkey(username),'
      'items:stock_transfer_items(count)';
  static const lineFields =
      'id,variant_id,quantity_requested:quantity_requested::text,'
      'quantity_shipped:quantity_shipped::text,quantity_received:quantity_received::text,'
      'quantity_damaged:quantity_damaged::text,quantity_missing:quantity_missing::text';

  static String scopeFilter(TransferScope scope) {
    final ids = scope.warehouses.map((w) => w.id).join(',');
    return '(from_warehouse_id.in.($ids),to_warehouse_id.in.($ids))';
  }

  static Map<String, dynamic> parameters(
    TransferQuery query,
    TransferScope scope, {
    bool countOnly = false,
  }) {
    final ids = scope.warehouses.map((w) => w.id).join(',');
    final term = PostgrestValue.escapeLike(query.search.trim());
    final order = query.sort == TransferSort.date
        ? 'requested_at'
        : 'transfer_number';
    return {
      'select': countOnly ? 'id' : fields,
      'and':
          '(${['or${scopeFilter(scope)}', if (query.from != null) 'from_warehouse_id.eq.${query.from}', if (query.to != null) 'to_warehouse_id.eq.${query.to}', if (query.direction == TransferDirection.outgoing) 'from_warehouse_id.in.($ids)', if (query.direction == TransferDirection.incoming) 'to_warehouse_id.in.($ids)', if (query.start != null) 'requested_at.gte.${CountDates.start(query.start!)}', if (query.end != null) 'requested_at.lt.${CountDates.end(query.end!)}'].join(',')})',
      if (term.isNotEmpty) 'transfer_number': 'ilike."*$term*"',
      if (query.status != null) 'status': 'eq.${query.status!.code}',
      'order': '$order.${query.ascending ? "asc" : "desc"}.nullslast,id.asc',
    };
  }

  Future<Either<Failure, PaginatedResult<StockTransfer>>> list(
    TransferQuery query,
    TransferScope scope, {
    CancelToken? token,
  }) async {
    if (!scope.canRead) return const Left(PermissionFailure());
    if (scope.warehouses.isEmpty) {
      return Right(
        PaginatedResult(
          items: const [],
          totalCount: 0,
          currentPage: query.page,
          totalPages: 1,
        ),
      );
    }
    return (await api.getPaginated<StockTransfer>(
      endpoint,
      fromJson: StockTransfer.fromJson,
      queryParameters: parameters(query, scope),
      parser: PaginatedParserPresets.supabase,
      page: query.page,
      limit: query.pageSize,
      cancelToken: token,
    )).toEither();
  }

  Future<Either<Failure, int?>> count(
    TransferQuery query,
    TransferScope scope,
  ) async {
    if (!scope.canRead) return const Left(PermissionFailure());
    if (scope.warehouses.isEmpty) return const Right(0);
    return (await api.getPaginated<int>(
      endpoint,
      fromJson: (j) => j['id'] as int,
      queryParameters: parameters(query, scope, countOnly: true),
      parser: PaginatedParserPresets.supabase,
      page: 1,
      limit: 1,
    )).toEither().map((r) => r.totalIsExact ? r.totalCount : null);
  }

  Future<Either<Failure, StockTransfer>> detail(int id, TransferScope scope) =>
      _read({'id': 'eq.$id'}, scope);

  Future<Either<Failure, StockTransfer>> _read(
    Map<String, dynamic> filter,
    TransferScope scope,
  ) async {
    if (!scope.canRead || scope.warehouses.isEmpty) {
      return const Left(PermissionFailure());
    }
    return (await api.get<List<StockTransfer>>(
      endpoint,
      fromJsonList: (rows) =>
          rows.map((r) => StockTransfer.fromJson(r as TransferRow)).toList(),
      queryParameters: {'select': fields, 'or': scopeFilter(scope), ...filter},
    )).toEither().flatMap(
      (rows) =>
          rows.length == 1 ? Right(rows.single) : const Left(NotFoundFailure()),
    );
  }

  Future<Either<Failure, List<TransferLine>>> lines(int id) async =>
      (await catalogSource.all('stock_transfer_items', {
        'select': lineFields,
        'stock_transfer_id': 'eq.$id',
        'order': 'id.asc',
      })).map((rows) => rows.map(TransferLine.fromJson).toList());

  Future<Either<Failure, Map<int, Decimal>>> balances(
    int id,
    TransferScope scope,
  ) async {
    if (!scope.operates(id)) return const Left(PermissionFailure());
    return (await catalogSource.all('v_stock_available', {
      'select': 'variant_id,quantity_available:quantity_available::text',
      'warehouse_id': 'eq.$id',
      'order': 'variant_id.asc',
    })).map(
      (rows) => {
        for (final row in rows)
          row['variant_id'] as int: Decimal.parse(
            row['quantity_available'].toString(),
          ),
      },
    );
  }

  Future<Either<Failure, List<TransferRow>>> costs(
    int id,
    TransferScope scope,
  ) async {
    if (!scope.canCosts) return const Left(PermissionFailure());
    return catalogSource.all('v_transfer_costs', {
      'select':
          'transfer_item_id,unit_cost:unit_cost::text,loss_value:loss_value::text',
      'transfer_id': 'eq.$id',
      'order': 'transfer_item_id.asc',
    });
  }

  Future<Either<Failure, bool>> damagedWarehouse(
    StockTransfer t,
    TransferScope scope,
  ) async {
    if (!scope.operates(t.to)) return const Left(PermissionFailure());
    final receiver = scope.warehouses.where((w) => w.id == t.to).firstOrNull;
    if (receiver?.branchId == null) return const Right(false);
    return (await catalogSource.all('warehouses', {
      'select': 'id',
      'branch_id': 'eq.${receiver!.branchId}',
      'type': 'eq.DAMAGED',
      'is_active': 'eq.true',
      'order': 'id.asc',
    })).map((rows) => rows.isNotEmpty);
  }

  Future<Either<Failure, TransferRow>> save(
    TransferDraft draft,
    TransferScope scope,
  ) async {
    if (!draft.valid ||
        !scope.can(TransferScope.write) ||
        !scope.operates(draft.from!) ||
        !scope.sees(draft.to!)) {
      return const Left(PermissionFailure());
    }
    final result = await _rpc('save_stock_transfer_draft', draft.payload());
    if (result.fold((f) => f is TransferUncertain, (_) => false)) {
      await _read({'uuid': 'eq.${draft.uuid}'}, scope);
    }
    return result;
  }

  Future<Either<Failure, Unit>> transition(
    StockTransfer t,
    TransferScope scope,
    TransferAction action,
    List<TransferLine> lines, {
    Shipment? shipment,
    Receipt? receipt,
  }) async {
    Map<int, Decimal>? available;
    if (action == TransferAction.approve &&
        scope.canAction(action) &&
        scope.operates(t.from)) {
      final result = await balances(t.from, scope);
      available = result.fold((_) => null, (r) => r);
    }
    final block = scope.block(action, t, lines, available: available);
    if (block != null) {
      return Left(ValidationFailure(messageKey: TransferKeys.forBlock(block)));
    }
    if (action == TransferAction.delete) return deleteDraft(t, scope);
    if (action == TransferAction.ship &&
            (shipment == null || !shipment.valid(lines)) ||
        action == TransferAction.receive &&
            (receipt == null || !receipt.valid(lines))) {
      return const Left(
        ValidationFailure(messageKey: TransferKeys.invalidQuantity),
      );
    }
    if (action == TransferAction.receive && receipt!.hasDamage) {
      final damaged = await damagedWarehouse(t, scope);
      if (!damaged.fold((_) => false, (r) => r)) {
        return const Left(
          ValidationFailure(messageKey: TransferKeys.noDamaged),
        );
      }
    }
    // Lifecycle RPCs return void; the shared client decodes a successful
    // empty PostgREST response as Unit, not a JSON document.
    final response = await api.post<Unit>(
      AppEndpoint('/rest/v1/rpc/${action.name}_transfer'),
      data: {
        'p_transfer_id': t.id,
        if (action == TransferAction.ship) 'p_items': shipment!.payload(),
        if (action == TransferAction.receive) 'p_items': receipt!.payload(),
      },
    );
    final result = response.when<Either<Failure, Unit>>(
      success: (value) => Right(value),
      failure: (error) => Left(mapError(error)),
    );
    if (result.fold((f) => f is TransferUncertain, (_) => false)) {
      await detail(t.id, scope);
    }
    return result;
  }

  Future<Either<Failure, Unit>> deleteDraft(
    StockTransfer t,
    TransferScope scope,
  ) async {
    if (scope.block(TransferAction.delete, t, const []) != null) {
      return const Left(PermissionFailure());
    }
    final result = (await api.delete(
      endpoint,
      queryParameters: {
        'id': 'eq.${t.id}',
        'status': 'eq.DRAFT',
        'updated_at': 'eq.${t.version}',
      },
    )).toEither();
    final remaining = await detail(t.id, scope);
    if (remaining.fold((f) => f is NotFoundFailure, (_) => false)) {
      return const Right(unit);
    }
    if (result.isLeft()) return result;
    return const Left(
      ValidationFailure(messageKey: TransferKeys.versionConflict),
    );
  }

  Future<Either<Failure, TransferRow>> _rpc(
    String name,
    Map<String, Object?> payload,
  ) async {
    final result = await api.post<TransferRow>(
      AppEndpoint('/rest/v1/rpc/$name'),
      data: payload,
      fromJson: (j) => j,
    );
    return result.when<Either<Failure, TransferRow>>(
      success: (r) => Right(r),
      failure: (e) => Left(mapError(e)),
    );
  }

  static Failure mapError(AppException e) {
    if (e is ApiException) {
      if (e.type == ApiExceptionType.timeout ||
          e.type == ApiExceptionType.noInternet ||
          e.type == ApiExceptionType.unknown ||
          e.type == ApiExceptionType.serverError) {
        return const TransferUncertain();
      }
      if (e.errorCode == 'PGRST202') {
        return const ValidationFailure(
          messageKey: TransferKeys.saveUnavailable,
        );
      }
      if (e.details == 'TRANSFER_VERSION_CONFLICT') {
        return const ValidationFailure(
          messageKey: TransferKeys.versionConflict,
        );
      }
      final key = switch (e.errorCode) {
        'ERP01' => TransferKeys.locked,
        'ERP02' => TransferKeys.invalidState,
        'ERP04' => TransferKeys.insufficient,
        'ERP16' => TransferKeys.warehouseDenied,
        'ERP22' => TransferKeys.invalidData,
        _ => null,
      };
      if (key != null) return ValidationFailure(messageKey: key);
    }
    return ExceptionMapper.map(e);
  }
}

class TransferUncertain extends Failure {
  const TransferUncertain() : super(messageKey: TransferKeys.unknownOutcome);
}
