import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/datasources/purchase_invoices_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/models/purchase_invoice_save_exception.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/purchase_invoices_endpoint.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/repositories/purchase_invoices_repository_impl.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_save_failure.dart';

class _Api extends Fake implements IApiClient {
  _Api({
    this.failItem = false,
    this.failCleanup = false,
    this.posted = false,
  });

  final bool failItem;
  final bool failCleanup;
  final bool posted;
  final calls = <String>[];
  Map<String, Object?>? headerBody;
  Map<String, Object?>? itemFilter;
  Map<String, Object?>? deleteFilter;

  @override
  Future<ApiResult<T>> get<T>(
    AppEndpoint path, {
    Map<String, Object?>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    if (path == PurchaseInvoicesEndpoint.currencies) {
      return ApiSuccess(fromJsonList!([
        {
          'id': 1,
          'code': 'USD',
          'name': 'US Dollar',
          'is_base': true,
          'decimal_places': 2,
          'rounding_increment': '0.01',
          'rounding_method': 'HALF_UP',
        },
      ]));
    }
    calls.add('read');
    return ApiSuccess(
      fromJsonList!([
        {
          'id': 9,
          'supplier_id': 1,
          'branch_id': 2,
          'currency_id': 1,
          'exchange_rate': '1',
          'invoice_date': '2026-12-19',
          'subtotal': '10',
          'discount': '0',
          'tax': '0',
          'total_amount': '10',
          'total_base': '10',
          'doc_status': posted ? 'POSTED' : 'DRAFT',
          'payment_status': 'UNPAID',
          'purchase_invoice_items': [
            {
              'id': 4,
              'variant_id': 3,
              'warehouse_id': 2,
              'quantity': '1',
              'unit_cost': '10',
              'discount': '0',
              'tax_amount': '0',
              'total_cost': '10',
            },
          ],
        },
      ]),
    );
  }

  @override
  Future<ApiResult<T>> post<T>(
    AppEndpoint path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    if (path == PurchaseInvoicesEndpoint.invoices) {
      calls.add('insertHeader');
      headerBody = data as Map<String, Object?>;
      return ApiSuccess(fromJsonList!([{'id': 9}]));
    }
    calls.add('insertItems');
    if (failItem) return ApiFailure(ApiException.server());
    return ApiSuccess(unit as T);
  }

  @override
  Future<ApiResult<T>> patch<T>(
    AppEndpoint path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    if (path == PurchaseInvoicesEndpoint.invoices) {
      calls.add('patchHeader');
      headerBody = data as Map<String, Object?>;
      return ApiSuccess(fromJsonList!([{'id': 9}]));
    }
    calls.add('patchItem');
    itemFilter = queryParameters;
    if (failItem) return ApiFailure(ApiException.server());
    return ApiSuccess(fromJsonList!([{'id': 4}]));
  }

  @override
  Future<ApiResult<Unit>> delete(
    AppEndpoint path, {
    Object? data,
    Map<String, Object?>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    calls.add('delete');
    deleteFilter = queryParameters;
    return failCleanup
        ? ApiFailure(ApiException.server())
        : const ApiSuccess(unit);
  }
}

PurchaseInvoiceDraft _draft({int? id, String quantity = '1'}) =>
    PurchaseInvoiceDraft(
      supplierId: 1,
      branchId: 2,
      currencyId: 1,
      exchangeRate: Decimal.one,
      invoiceDate: DateTime(2026, 12, 19),
      invoiceDiscount: Money.zero(1),
      lines: [
        PurchaseInvoiceLineDraft(
          id: id,
          variantId: 3,
          warehouseId: 2,
          quantity: Decimal.parse(quantity),
          unitCost: Money.parse('10', 1),
          discount: Money.zero(1),
          tax: Money.zero(1),
        ),
      ],
    );

void main() {
  test('failed item batch compensates only by deleting the draft', () async {
    final api = _Api(failItem: true);
    final source = PurchaseInvoicesRemoteDataSourceImpl(api);
    final result = await source.createDraft(_draft());
    expect(result, isA<ApiFailure<Object?>>());
    expect(api.calls, ['insertHeader', 'insertItems', 'delete']);
    expect(api.headerBody, isNot(contains('doc_status')));
    expect(api.deleteFilter, {'id': 'eq.9', 'doc_status': 'eq.DRAFT'});
  });

  test('failed cleanup re-reads and exposes incomplete draft', () async {
    final api = _Api(failItem: true, failCleanup: true);
    final source = PurchaseInvoicesRemoteDataSourceImpl(api);
    final result = await source.createDraft(_draft());
    final failure = (result as ApiFailure).exception;
    expect(failure, isA<PurchaseInvoiceSaveException>());
    final recovery = failure as PurchaseInvoiceSaveException;
    expect(recovery.cleanupFailed, isTrue);
    expect(recovery.current?.invoice.id, 9);
    expect(api.calls.last, 'read');
  });

  test('edit does not resend or delete unchanged lines', () async {
    final api = _Api();
    final source = PurchaseInvoicesRemoteDataSourceImpl(api);
    final result = await source.updateDraft(9, _draft(id: 4));
    expect(result, isA<ApiSuccess<Object?>>());
    expect(api.calls, ['read', 'patchHeader', 'read']);
    expect(api.headerBody, isNot(contains('doc_status')));
  });

  test('item failure reloads and maps recovery to a typed failure', () async {
    final api = _Api(failItem: true);
    final repository = PurchaseInvoicesRepositoryImpl(
      PurchaseInvoicesRemoteDataSourceImpl(api),
    );
    final result = await repository.updateDraft(9, _draft(id: 4, quantity: '2'));
    final failure = result.fold(
      (failure) => failure,
      (_) => fail('Must not report successful save'),
    );
    expect(failure, isA<PurchaseInvoiceSaveFailure>());
    final recovery = failure as PurchaseInvoiceSaveFailure;
    expect(recovery.current?.id, 9);
    expect(recovery.cleanupFailed, isFalse);
    expect(api.calls, ['read', 'patchHeader', 'patchItem', 'read']);
    expect(api.itemFilter, {'id': 'eq.4', 'purchase_invoice_id': 'eq.9'});
  });

  test('posted invoice is rejected before any mutation', () async {
    final api = _Api(posted: true);
    final source = PurchaseInvoicesRemoteDataSourceImpl(api);
    final result = await source.updateDraft(9, _draft(id: 4));
    expect(result, isA<ApiFailure<Object?>>());
    expect(api.calls, ['read']);
  });
}
