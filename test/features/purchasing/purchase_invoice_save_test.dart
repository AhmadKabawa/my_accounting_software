import '../pending_writes_fixture.dart';
import 'package:accounting_software/app/core/foundation/money/fx_rate.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/localization/keys/server_error_keys.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/datasources/purchase_invoices_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/models/purchase_invoice_save_exception.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/purchase_invoices_endpoint.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/repositories/purchase_invoices_repository_impl.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/approved_exchange_rate.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';

class _Api extends Fake implements IApiClient {
  _Api({
    this.saveException,
    this.timeoutCreateFound = true,
    this.invoiceMissing = false,
    this.costsHidden = false,
    this.legacyDetail = false,
  });

  final AppException? saveException;
  final bool timeoutCreateFound;
  final bool invoiceMissing;
  final bool costsHidden;
  final bool legacyDetail;
  final calls = <String>[];
  int costReads = 0;
  Map<String, Object?>? fxBody;
  Map<String, Object?>? saveBody;
  Map<String, Object?>? saveHeader;
  List<Map<String, Object?>>? saveItems;
  Map<String, Object?>? lookupQuery;

  static final _currency = <String, Object?>{
    'id': 1,
    'code': 'USD',
    'name': 'US Dollar',
    'is_base': true,
    'decimal_places': 2,
    'rounding_increment': '0.01',
    'rounding_method': 'HALF_UP',
  };

  static final _invoice = <String, Object?>{
    'id': 9,
    'supplier_id': 1,
    'branch_id': 2,
    'currency_id': 1,
    'exchange_rate': '1',
    'invoice_number': 'SUP-77',
    'invoice_date': '2026-12-19',
    'subtotal': '8',
    'discount': '1',
    'tax': '0.5',
    'total_amount': '7.5',
    'total_base': '7.5',
    'doc_status': 'DRAFT',
    'payment_status': 'UNPAID',
    'purchase_invoice_items': [
      {
        'id': 4,
        'variant_id': 3,
        'warehouse_id': 2,
        'quantity': '1',
        'unit_cost': '10',
        'discount': '2',
        'tax_amount': '0.5',
        'total_cost': '8.5',
      },
    ],
  };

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
      return ApiSuccess(fromJsonList!([_currency]));
    }
    if (path == PurchaseInvoicesEndpoint.itemCosts) {
      costReads++;
      return ApiSuccess(
        fromJsonList!([
          if (!costsHidden)
            <String, dynamic>{'id': 4, 'unit_cost': '10', 'total_cost': '8.5'},
        ]),
      );
    }
    if (queryParameters?.containsKey('invoice_number') ?? false) {
      calls.add('lookupBySupplierInvoiceNumber');
      lookupQuery = queryParameters;
      if (!timeoutCreateFound) {
        return ApiFailure(ApiException.notFound());
      }
      return ApiSuccess(
        fromJsonList!([
          {'id': 9},
        ]),
      );
    }
    calls.add('readInvoice');
    if (legacyDetail &&
        queryParameters?['select'] ==
            PurchaseInvoicesEndpoint.detailSelectWithFx) {
      return ApiFailure(
        ApiException.badRequest(
          errorCode: '42703',
          serverMessage: 'column purchase_invoices.fx_selection does not exist',
        ),
      );
    }
    return ApiSuccess(fromJsonList!(invoiceMissing ? [] : [_invoice]));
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
    if (path == PurchaseInvoicesEndpoint.purchaseFxRate) {
      calls.add('purchaseFxRateRpc');
      fxBody = data as Map<String, Object?>;
      return ApiSuccess(
        fromJson!({
          'rate_id': 12,
          'exchange_rate': '0.00645',
          'rate_date': '2026-12-24T20:59:59Z',
          'source': 'manual',
          'is_stale': true,
          'max_age_hours': 24,
          'max_deviation_percent': 2,
          'default_side': 'SELL',
          'buy_quote': '142',
          'book_quote': '143',
          'sell_quote': '144',
          'min_quote': '141.12',
          'max_quote': '146.88',
        }),
      );
    }
    if (path == const AppEndpoint('/rest/v1/rpc/get_purchase_invoice_draft_receipt')) {
      calls.add('receipt');
      lookupQuery = data as Map<String, Object?>;
      expect(lookupQuery, equals(saveBody));
      return ApiSuccess((timeoutCreateFound ? <String, dynamic>{'invoice_id': 9} : null) as T);
    }
    if ((data as Map).containsKey('p_invoice_id')) {
      expect(path, PurchaseInvoicesEndpoint.saveDraft);
    } else {
      expect(path, const AppEndpoint('/rest/v1/rpc/create_purchase_invoice_draft_once'));
    }
    calls.add('saveDraftRpc');
    saveBody = data as Map<String, Object?>;
    saveHeader = saveBody!['p_header'] as Map<String, Object?>;
    saveItems = (saveBody!['p_items'] as List).cast<Map<String, Object?>>();
    final failure = saveException;
    if (failure != null) return ApiFailure(failure);
    return ApiSuccess(fromJson!({'invoice_id': 9}));
  }
}

PurchaseInvoiceDraft _draft({int? lineId, String invoiceNumber = 'SUP-77'}) =>
    PurchaseInvoiceDraft(
      supplierId: 1,
      branchId: 2,
      currencyId: 1,
      exchangeRate: Decimal.one,
      invoiceDate: DateTime(2026, 12, 19),
      invoiceNumber: invoiceNumber,
      invoiceDiscount: Money.parse('1', 1),
      lines: [
        PurchaseInvoiceLineDraft(
          id: lineId,
          variantId: 3,
          warehouseId: 2,
          quantity: Decimal.one,
          unitCost: Money.parse('10', 1),
          discount: Money.parse('2', 1),
          tax: Money.parse('0.5', 1),
        ),
      ],
    );

void main() {
  test(
    'invoice detail reads the deployed schema without the FX column',
    () async {
      final api = _Api(legacyDetail: true);
      final repo = PurchaseInvoicesRepositoryImpl(
        PurchaseInvoicesRemoteDataSourceImpl(api, writes: MemoryWrites().open(), canReadCosts: () => true),
      );
      final result = await repo.getInvoice(9);
      final invoice = result.getOrElse(
        () => throw StateError('Invoice failed to load'),
      );
      expect(invoice.id, 9);
      expect(invoice.fxSelection, isNull);
      expect(api.calls, ['readInvoice', 'readInvoice']);
      expect(api.costReads, 1);
    },
  );

  test('empty RLS invoice result maps to NotFoundFailure', () async {
    final repo = PurchaseInvoicesRepositoryImpl(
      PurchaseInvoicesRemoteDataSourceImpl(
        _Api(invoiceMissing: true),
        writes: MemoryWrites().open(), canReadCosts: () => true,
      ),
    );
    final result = await repo.getInvoice(9);
    expect(
      result.fold((failure) => failure, (_) => null),
      isA<NotFoundFailure>(),
    );
  });

  test(
    'save sends the selected quote and its reference without audit fields or a required reason',
    () async {
      final api = _Api();
      final source = PurchaseInvoicesRemoteDataSourceImpl(
        api,
        writes: MemoryWrites().open(), canReadCosts: () => true,
      );
      final draft = PurchaseInvoiceDraft(
        supplierId: 1,
        branchId: 2,
        currencyId: 2,
        exchangeRate: Decimal.parse('0.00684931506849315'),
        invoiceDate: DateTime(2026, 12, 25),
        invoiceDiscount: Money.parse('0', 2),
        fxSelection: const FxRateSelection(FxRateSide.manual, '146'),
        fxRateId: 12,
        lines: [
          PurchaseInvoiceLineDraft(
            variantId: 3,
            warehouseId: 2,
            quantity: Decimal.one,
            unitCost: Money.parse('1460', 2),
            discount: Money.parse('0', 2),
            tax: Money.parse('0', 2),
          ),
        ],
      );
      final result = await source.createDraft(draft);
      expect(result, isA<ApiSuccess<Object?>>());
      expect(api.saveHeader!['fx_selection'], {
        'side': 'MANUAL',
        'quote': '146',
        'rate_id': 12,
      });
      expect(api.saveHeader!['exchange_rate_reason'], isNull);
      expect(api.saveHeader, isNot(contains('exchange_rate_set_by')));
    },
  );

  test('detail select never requests column-revoked line costs', () {
    expect(PurchaseInvoicesEndpoint.detailSelect, isNot(contains('unit_cost')));
    expect(
      PurchaseInvoicesEndpoint.detailSelect,
      isNot(contains('total_cost')),
    );
  });

  test('purchase FX quote uses the server RPC and exposes staleness', () async {
    final api = _Api();
    final source = PurchaseInvoicesRemoteDataSourceImpl(
      api,
      writes: MemoryWrites().open(), canReadCosts: () => true,
    );

    final result = await source.getLatestApprovedRate(
      fromCurrencyId: 2,
      toCurrencyId: 1,
      branchId: 2,
      onDate: DateTime(2026, 12, 24),
    );

    expect(result, isA<ApiSuccess<ApprovedExchangeRate>>());
    expect(api.calls, ['purchaseFxRateRpc']);
    expect(api.fxBody, {
      'p_currency_id': 2,
      'p_invoice_date': '2026-12-24',
      'p_branch_id': 2,
    });
    final quote = (result as ApiSuccess<ApprovedExchangeRate>).data;
    expect(quote.rate, Decimal.parse('0.00645'));
    expect(quote.rateId, 12);
    expect(quote.isStale, isTrue);
    expect(quote.maxAgeHours, Decimal.fromInt(24));
    expect(quote.maxDeviationPercent, Decimal.fromInt(2));
    expect(quote.options?.defaultSide, FxRateSide.sell);
    expect(quote.options?.minimum, Decimal.parse('141.12'));
    expect(quote.options?.maximum, Decimal.parse('146.88'));
  });

  test(
    'no costs.view skips the cost endpoint and keeps invoice readable',
    () async {
      final api = _Api();
      final source = PurchaseInvoicesRemoteDataSourceImpl(
        api,
        canReadCosts: () => false,
      );
      final result = await source.getInvoice(9);
      final item = (result as ApiSuccess).data.invoice.items.single;
      expect(item.unitCost, isNull);
      expect(item.totalCost, isNull);
      expect(api.costReads, 0);
      expect(api.calls, ['readInvoice']);
    },
  );

  for (final hidden in [false, true]) {
    test('line costs come from the view, hidden=$hidden', () async {
      final source = PurchaseInvoicesRemoteDataSourceImpl(
        _Api(costsHidden: hidden),
        writes: MemoryWrites().open(), canReadCosts: () => true,
      );
      final result = await source.getInvoice(9);
      final item = (result as ApiSuccess).data.invoice.items.single;
      expect(item.unitCost?.toPlainString(), hidden ? null : '10');
      expect(item.totalCost?.toPlainString(), hidden ? null : '8.5');
    });
  }

  test(
    'create uses one atomic RPC and sends only client-owned fields',
    () async {
      final api = _Api();
      final source = PurchaseInvoicesRemoteDataSourceImpl(
        api,
        writes: MemoryWrites().open(), canReadCosts: () => true,
      );

      final result = await source.createDraft(_draft());

      expect(result, isA<ApiSuccess<Object?>>());
      expect(api.calls, ['saveDraftRpc', 'readInvoice']);
      expect(api.saveBody, isNot(contains('p_invoice_id')));
      expect(api.saveBody!['p_request_id'], isA<String>());
      expect(api.saveHeader!.keys.toSet(), {
        'supplier_id',
        'branch_id',
        'currency_id',
        'exchange_rate',
        'exchange_rate_reason',
        'invoice_number',
        'invoice_date',
        'due_date',
        'discount',
        'notes',
      });
      expect(api.saveHeader, isNot(contains('subtotal')));
      expect(api.saveHeader, isNot(contains('tax')));
      expect(api.saveHeader, isNot(contains('total_amount')));
      expect(api.saveItems!.single['discount'], '2');
      expect(api.saveItems!.single['tax_amount'], '0.5');
      expect(api.saveItems!.single, isNot(contains('total_cost')));
      expect(api.saveItems!.single, isNot(contains('purchase_invoice_id')));
      expect(api.saveItems!.single, isNot(contains('id')));
      final invoice = (result as ApiSuccess).data;
      expect(invoice.invoice.subtotalAfterLineDiscounts.toPlainString(), '8');
      expect(invoice.invoice.discount.toPlainString(), '1');
      expect(invoice.invoice.total.toPlainString(), '7.5');
    },
  );

  test(
    'update sends all lines in one RPC and preserves existing line ids',
    () async {
      final api = _Api();
      final source = PurchaseInvoicesRemoteDataSourceImpl(
        api,
        writes: MemoryWrites().open(), canReadCosts: () => true,
      );

      final result = await source.updateDraft(9, _draft(lineId: 4));

      expect(result, isA<ApiSuccess<Object?>>());
      expect(api.calls, ['saveDraftRpc', 'readInvoice']);
      expect(api.saveBody, containsPair('p_invoice_id', 9));
      expect(api.saveItems!.single['id'], 4);
    },
  );

  for (final number in ['SUP-77', '']) {
    test('lost create reply recovers by UUID, supplier number "$number"', () async {
      final api = _Api(saveException: ApiException.timeout());
      final source = PurchaseInvoicesRemoteDataSourceImpl(
        api, writes: MemoryWrites().open(), canReadCosts: () => true,
      );
      final result = await source.createDraft(_draft(invoiceNumber: number));
      expect(result, isA<ApiSuccess<Object?>>());
      expect(api.calls, ['saveDraftRpc', 'receipt', 'readInvoice']);
      expect(api.lookupQuery!['p_request_id'], api.saveBody!['p_request_id']);
    });
  }

  test(
    'create timeout without a matching invoice returns the original failure',
    () async {
      final api = _Api(
        saveException: ApiException.timeout(),
        timeoutCreateFound: false,
      );
      final source = PurchaseInvoicesRemoteDataSourceImpl(
        api,
        writes: MemoryWrites().open(), canReadCosts: () => true,
      );

      final result = await source.createDraft(_draft());

      expect(result, isA<ApiFailure<Object?>>());
      expect(api.calls, ['saveDraftRpc', 'receipt']);
    },
  );

  test('update timeout requires reload and never retries the RPC', () async {
    final api = _Api(saveException: ApiException.timeout());
    final source = PurchaseInvoicesRemoteDataSourceImpl(
      api,
      writes: MemoryWrites().open(), canReadCosts: () => true,
    );

    final result = await source.updateDraft(9, _draft(lineId: 4));

    expect(result, isA<ApiFailure<Object?>>());
    expect(
      (result as ApiFailure).exception,
      isA<PurchaseInvoiceSaveException>(),
    );
    expect(api.calls, ['saveDraftRpc']);
  });

  test(
    'unrelated unique violations are not mislabeled as invoice duplicates',
    () async {
      final api = _Api(
        saveException: ApiException.conflict(
          errorCode: '23505',
          serverMessage:
              'duplicate key value violates another unique constraint',
        ),
      );
      final repository = PurchaseInvoicesRepositoryImpl(
        PurchaseInvoicesRemoteDataSourceImpl(api, writes: MemoryWrites().open(), canReadCosts: () => true),
      );

      final result = await repository.createDraft(_draft());
      final failure = result.fold(
        (value) => value,
        (_) => fail('Expected failure'),
      );

      expect(failure, isA<ValidationFailure>());
      expect(
        failure.messageKey,
        isNot(ServerErrorKeys.duplicateSupplierInvoiceNumber),
      );
    },
  );

  test(
    'duplicate supplier invoice number maps to a translated validation failure',
    () async {
      final api = _Api(
        saveException: ApiException.conflict(
          errorCode: '23505',
          serverMessage:
              'duplicate key value violates unique constraint "ux_purchase_inv_supplier_number"',
        ),
      );
      final repository = PurchaseInvoicesRepositoryImpl(
        PurchaseInvoicesRemoteDataSourceImpl(api, writes: MemoryWrites().open(), canReadCosts: () => true),
      );

      final result = await repository.createDraft(_draft());
      final failure = result.fold(
        (value) => value,
        (_) => fail('Expected failure'),
      );

      expect(failure, isA<ValidationFailure>());
      expect(
        failure.messageKey,
        ServerErrorKeys.duplicateSupplierInvoiceNumber,
      );
    },
  );
}
