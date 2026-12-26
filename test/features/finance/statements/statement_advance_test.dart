import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/statements/data/statement_documents_repository.dart';
import 'package:accounting_software/app/features/finance/statements/domain/statement_documents.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Api extends Fake implements IApiClient {
  int calls = 0;
  String? endpoint;
  Object? payload;
  ApiException? failure;

  @override
  Future<ApiResult<T>> post<T>(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    calls++;
    endpoint = path.toStringPath();
    payload = data;
    if (failure case final error?) return ApiFailure(error);
    return ApiSuccess(fromJson!({'payment_id': 123}));
  }
}

StatementOpenDocument _doc(
  int id, {
  int party = 7,
  int branch = 5,
  int currency = 1,
  String kind = 'SALE',
}) => StatementOpenDocument(
  id: id,
  kind: kind,
  partyId: party,
  branchId: branch,
  number: 'INV-$id',
  remaining: Money.parse('20.0001', currency),
  overdueDays: 0,
);

StatementAllocation _allocation(
  StatementOpenDocument doc,
  String amount, {
  int currency = 1,
}) => StatementAllocation(doc, Money.parse(amount, currency));

StatementAdvanceApplication _draft(List<StatementAllocation> allocations) =>
    StatementAdvanceApplication(
      partyId: 7,
      currencyId: 1,
      allocations: allocations,
      date: DateTime(2026, 12, 26),
    );

void main() {
  test(
    'two documents retain exact remainder and one atomic RPC request',
    () async {
      final api = _Api();
      final draft = _draft([
        _allocation(_doc(1), '10.0001'),
        _allocation(_doc(2), '2.3456'),
      ]);
      expect(draft.isValid({5}), isTrue);
      expect(draft.total, Money.parse('12.3457', 1));
      expect(draft.documentsRemainingAfter, Money.parse('27.6545', 1));
      final result = await StatementDocumentsRepository(api).apply(draft, {5});
      expect(result.fold((_) => null, (id) => id), 123);
      expect(api.calls, 1);
      expect(api.endpoint, '/rest/v1/rpc/apply_advance');
      expect(api.payload, {
        'p_party_id': 7,
        'p_currency_id': 1,
        'p_date': '2026-12-26',
        'p_allocations': [
          {'sale_id': 1, 'amount': '10.0001'},
          {'sale_id': 2, 'amount': '2.3456'},
        ],
      });
    },
  );

  test('supplier application uses purchase invoice IDs', () async {
    final api = _Api();
    final draft = _draft([_allocation(_doc(9, kind: 'PURCHASE'), '10')]);
    expect(
      (await StatementDocumentsRepository(api).apply(draft, {5})).isRight(),
      isTrue,
    );
    expect((api.payload as Map)['p_allocations'], [
      {'purchase_invoice_id': 9, 'amount': '10'},
    ]);
  });

  test('invalid or unauthorized allocations never call the server', () async {
    final api = _Api();
    final repository = StatementDocumentsRepository(api);
    final good = _allocation(_doc(1), '1');
    final invalid = [
      <StatementAllocation>[],
      [good, good],
      [good, _allocation(_doc(2, kind: 'PURCHASE'), '1')],
      [good, _allocation(_doc(2, branch: 6), '1')],
      [_allocation(_doc(2, party: 8), '1')],
      [_allocation(_doc(2, currency: 2), '1')],
      [_allocation(_doc(2), '1', currency: 2)],
      [_allocation(_doc(2), '20.0002')],
      [_allocation(_doc(2), '0')],
      [_allocation(_doc(2), '-1')],
      [_allocation(_doc(2), '0.00001')],
    ];
    for (final lines in invalid) {
      expect((await repository.apply(_draft(lines), {5, 6})).isLeft(), isTrue);
    }
    expect((await repository.apply(_draft([good]), {6})).isLeft(), isTrue);
    expect(api.calls, 0);
  });

  test(
    'ERP22 preserves actual server amounts instead of visible advances',
    () async {
      final api = _Api()
        ..failure = ApiException.erp(
          errorCode: 'ERP22',
          details: 'available=3.0001; requested=10.0001',
        );
      final draft = _draft([_allocation(_doc(1), '10.0001')]);
      final result = await StatementDocumentsRepository(api).apply(draft, {5});
      final failure = result.fold(
        (f) => f,
        (_) => throw StateError('Expected failure'),
      );
      expect(failure, isA<AdvanceApplicationFailure>());
      final amounts = failure as AdvanceApplicationFailure;
      expect(amounts.available, Money.parse('3.0001', 1));
      expect(amounts.requested, Money.parse('10.0001', 1));
      expect(api.calls, 1);
    },
  );

  test('malformed ERP22 details do not invent numerical balances', () async {
    final api = _Api()
      ..failure = ApiException.erp(
        errorCode: 'ERP22',
        details: 'available=3.0001abc; requested=10.0001',
      );
    final draft = _draft([_allocation(_doc(1), '10.0001')]);
    final result = await StatementDocumentsRepository(api).apply(draft, {5});
    final failure = result.fold(
      (f) => f,
      (_) => throw StateError('Expected failure'),
    );
    expect(failure, isNot(isA<AdvanceApplicationFailure>()));
  });
}
