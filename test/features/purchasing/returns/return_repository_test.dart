import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/return_keys.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/inventory/damaged/data/damaged_repository.dart';
import 'package:accounting_software/app/features/inventory/damaged/domain/damaged_stock.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_models.dart';
import 'package:accounting_software/app/features/purchasing/returns/data/return_repository.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/purchase_return.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/return_access.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/return_draft.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/return_query.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'return_fixture.dart';

class _Api extends ReturnApiFake {
  String? endpoint;
  Map<String, dynamic>? params;
  Object? payload;
  bool exact = true;
  bool missingSave = false;
  ApiException? rpcError;
  bool returnLine = false;

  @override
  Future<ApiResult<PaginatedResult<T>>> getPaginated<T>(
    AppEndpoint path, {
    required JsonFactory<T> fromJson,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool? requiresAuth,
    PaginatedParser? parser,
    int? page,
    int? limit,
  }) async {
    endpoint = path.toStringPath();
    params = queryParameters;
    return ApiSuccess(
      PaginatedResult(
        items: returnLine
            ? [
                fromJson({
                  'id': 1,
                  'purchase_invoice_item_id': 10,
                  'variant_id': 20,
                  'quantity': '1',
                  'variant': {'sku': 'S'},
                }),
              ]
            : const [],
        totalCount: 73,
        currentPage: page ?? 1,
        totalPages: returnLine ? 1 : 73,
        totalIsExact: exact,
      ),
    );
  }

  @override
  Future<ApiResult<T>> post<T>(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool? requiresAuth,
  }) async {
    endpoint = path.toStringPath();
    payload = data;
    if (rpcError != null) return ApiFailure(rpcError!);
    if (missingSave) {
      return ApiFailure(ApiException.notFound(errorCode: 'PGRST202'));
    }
    return ApiSuccess(fromJson!({'id': 7}));
  }
}

void main() {
  test(
    'save maps deployed version, locked item and document-link errors',
    () async {
      final api = _Api();
      final repository = ReturnRepository(api);
      final draft = ReturnDraft(
        date: DateTime.utc(2026, 12, 22),
        requestId: ReturnDraft.newRequestId(),
        warehouse: 2,
        reason: 'Damage',
        quantities: const {10: '1'},
      );
      for (final (code, message, key) in [
        (
          'ERP22',
          'PURCHASE_RETURN_VERSION_CONFLICT',
          ReturnKeys.changedElsewhere,
        ),
        ('ERP03', 'Return is locked', ReturnKeys.itemsLocked),
        ('ERP18', 'Invalid refund link', ReturnKeys.linkMismatch),
      ]) {
        api.rpcError = ApiException.erp(
          errorCode: code,
          serverMessage: message,
        );
        await expectLater(
          repository.save(
            draft,
            originalInvoice(),
            ReturnAccess(returnSnapshot()),
          ),
          throwsA(
            isA<ValidationFailure>().having(
              (failure) => failure.messageKey,
              'messageKey',
              key,
            ),
          ),
        );
      }
    },
  );
  test(
    'return detail never selects revoked cost columns, including without costs.view',
    () async {
      final api = _Api()..returnLine = true;
      final repository = ReturnRepository(api);
      final fixture = ReturnRepositoryFake()
        ..savedDraft = ReturnDraft(
          date: DateTime.utc(2026, 12, 22),
          requestId: ReturnDraft.newRequestId(),
          warehouse: 2,
          reason: 'Damage',
          quantities: const {10: '1'},
        );
      final record = await fixture.detail(7, ReturnAccess(returnSnapshot()));
      for (final permissions in [
        returnPermissions,
        returnPermissions.where((p) => p != ReturnAccess.costs).toSet(),
      ]) {
        final rows = await repository.lines(
          record,
          ReturnAccess(returnSnapshot(permissions: permissions)),
        );
        expect(api.endpoint, '/rest/v1/purchase_return_items');
        expect(api.params!['select'], isNot(contains('unit_cost')));
        expect(rows.single.cost, isNull);
      }
    },
  );
  test('return counts match filters and use exact server count', () async {
    final api = _Api();
    final repository = ReturnRepository(api);
    final scope = ReturnAccess(returnSnapshot());
    const query = ReturnQuery(
      status: ReturnStatus.draft,
      supplier: 5,
      branch: 1,
      page: 4,
    );
    expect(await repository.count(query, scope), 73);
    expect(api.endpoint, '/rest/v1/purchase_returns');
    expect(api.params, containsPair('branch_id', 'in.(1)'));
    expect(api.params, containsPair('status', 'eq.DRAFT'));
    expect(api.params, containsPair('supplier_id', 'eq.5'));
    expect(api.params, containsPair('select', 'id'));
    api.exact = false;
    expect(await repository.count(query, scope), isNull);
  });

  test(
    'damaged count intersects warehouse access, branch and filters',
    () async {
      final api = _Api();
      final repository = DamagedRepository(api);
      final scope = InventoryScope(
        returnSnapshot(
          permissions: {...returnPermissions, InventoryScope.read},
        ),
      );
      const query = DamagedQuery(
        search: 'blue',
        branch: 1,
        sort: DamagedSort.quantity,
      );
      expect(await repository.count(query, scope), 73);
      expect(api.endpoint, '/rest/v1/v_stock_available');
      expect(api.params, containsPair('warehouse_id', 'in.(2)'));
      expect(api.params, containsPair('quantity_available', 'gt.0'));
      expect(api.params!['order'], startsWith('quantity_available.'));
      expect(await repository.count(query.change(warehouse: (3,)), scope), 0);
      api.exact = false;
      expect(await repository.count(query, scope), isNull);
    },
  );

  test(
    'draft save sends only source line identity and quantity, maps missing RPC',
    () async {
      final api = _Api();
      final repository = ReturnRepository(api);
      final scope = ReturnAccess(returnSnapshot());
      final draft = ReturnDraft(
        date: DateTime.utc(2026, 12, 22),
        requestId: ReturnDraft.newRequestId(),
        warehouse: 2,
        reason: 'Damage',
        quantities: const {10: '1'},
      );
      expect(await repository.save(draft, originalInvoice(), scope), 7);
      expect(api.endpoint, '/rest/v1/rpc/save_purchase_return_draft');
      expect((api.payload as Map)['p_items'], [
        {'purchase_invoice_item_id': 10, 'quantity': '1'},
      ]);
      api.missingSave = true;
      await expectLater(
        repository.save(draft, originalInvoice(), scope),
        throwsA(isA<ReturnSaveUnavailable>()),
      );
    },
  );
}
