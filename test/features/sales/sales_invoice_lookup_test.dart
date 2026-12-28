import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/sales/data/sales_invoice_lookup_impl.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';

import 'sales_fixtures.dart';

const exactRow = {
  'id': 11,
  'invoice_number': 'INV-1234',
  'branch_id': 2,
  'pos_session_id': 4,
  'doc_status': 'POSTED',
};

void main() {
  test('exact posted invoice query and history authorization', () async {
    final api = _LookupApi();
    final sales = _History();
    final lookup = SalesInvoiceLookupImpl(api, sales);

    expect(
      await lookup.find('INV-1234', branchId: 2, sessionId: 4),
      const Right<Failure, int>(11),
    );
    expect(api.path, '/rest/v1/sales');
    expect(api.query, {
      'select': 'id,invoice_number,branch_id,pos_session_id,doc_status',
      'invoice_number': 'eq.INV-1234',
      'branch_id': 'eq.2',
      'pos_session_id': 'eq.4',
      'doc_status': 'eq.POSTED',
      'limit': 2,
    });
    expect(sales.calls, 1);
  });

  test('no shift scope for locating an older invoice in the same branch', () async {
    final api = _LookupApi();
    final lookup = SalesInvoiceLookupImpl(api, _History());
    await lookup.find('INV-1234', branchId: 2);
    expect(api.query, isNot(contains('pos_session_id')));
  });

  test('empty, ambiguous, wrong case, branch, shift and draft fail closed', () async {
    for (final rows in <List<Map<String, Object>>>[
      [],
      [exactRow, exactRow],
      [{...exactRow, 'invoice_number': 'INV-12345'}],
      [{...exactRow, 'invoice_number': 'inv-1234'}],
      [{...exactRow, 'branch_id': 3}],
      [{...exactRow, 'pos_session_id': 5}],
      [{...exactRow, 'doc_status': 'DRAFT'}],
    ]) {
      final api = _LookupApi()..rows = rows;
      final sales = _History();
      final result = await SalesInvoiceLookupImpl(api, sales).find(
        'INV-1234',
        branchId: 2,
        sessionId: 4,
      );
      expect(result.isLeft(), isTrue);
      expect(sales.calls, 0);
    }
  });

  test('invalid input never reaches the API', () async {
    final api = _LookupApi();
    final lookup = SalesInvoiceLookupImpl(api, _History());
    for (final number in ['', ' ', 'INV-1234 ', 'INV\n1234']) {
      expect((await lookup.find(number, branchId: 2)).isLeft(), isTrue);
    }
    expect((await lookup.find('INV-1234', branchId: 0)).isLeft(), isTrue);
    expect(api.path, isNull);
  });

  test('an exact table match does not bypass history RPC permission', () async {
    final history = _History()..deny = true;
    final result = await SalesInvoiceLookupImpl(_LookupApi(), history).find(
      'INV-1234',
      branchId: 2,
    );
    expect(result, const Left<Failure, int>(PermissionFailure()));
    expect(history.calls, 1);
  });
}

class _LookupApi extends Fake implements IApiClient {
  String? path;
  Map<String, dynamic>? query;
  List<Map<String, Object>> rows = [exactRow];

  @override
  Future<ApiResult<T>> get<T>(
    AppEndpoint path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    this.path = path.toStringPath();
    query = queryParameters;
    return ApiSuccess(fromJsonList!(rows));
  }
}

class _History extends TestSalesRepository {
  int calls = 0;
  bool deny = false;

  @override
  Future<Either<Failure, SalesHistoryDocument>> document(
    int id, {
    required bool returns,
  }) async {
    calls++;
    expect(id, 11);
    expect(returns, isFalse);
    return deny ? const Left(PermissionFailure()) : Right(documentFixture);
  }
}
