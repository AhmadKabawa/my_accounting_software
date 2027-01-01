import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/shared/data/manual_prices_remote.dart';
import 'package:accounting_software/app/features/inventory/adjustments/data/count_repository.dart';
import 'package:accounting_software/app/features/inventory/adjustments/data/count_catalog_repository.dart';
import 'package:accounting_software/app/features/parties/data/parties_remote.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/pos/data/pos_repository.dart';
import 'package:accounting_software/app/features/purchasing/returns/data/return_repository.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/return_access.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'purchasing/returns/return_fixture.dart';

class _Client extends Fake implements IApiClient {
  final paths = <String>[];
  Map<String, dynamic> body = {};
  List<Map<String, dynamic>> rows = [];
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
    paths.add(path.toStringPath());
    body = Map<String, dynamic>.from(data as Map);
    if (T == String) return ApiSuccess('SUP-001' as T);
    return ApiSuccess(fromJsonList!(rows));
  }
}

void main() {
  test('124 resolves a creator receipt before ordinary document reads', () async {
    final api = _Client();
    final invoice = originalInvoice();
    api.rows = [{'id': 42, 'request_id': 'key', 'warehouse_id': 2}];
    final id = await ReturnRepository(api).findRequest(
      'key', invoice.option.branch, ReturnAccess(returnSnapshot()),
    );
    expect(id, 42);
    expect(api.paths.single, endsWith('/recover_purchase_return_drafts'));
    expect(api.body['p_request_id'], 'key');
    expect(api.body['p_branch_id'], invoice.option.branch);
  });

  test('127 carries warehouse, product and exclusive cursor and preserves unit', () async {
    final api = _Client();
    api.rows = [{
      'id': 101, 'product_id': 4, 'product_name': 'Item', 'sku': 'K',
      'unit_id': 3, 'is_active': true,
    }];
    final result = await CountRepository(api).searchVariants(7, ' K ', 100, 4, null, {3: 'pair'});
    expect(api.paths.single, endsWith('/search_inventory_picker_variants'));
    expect(api.body, {
      'p_warehouse_id': 7, 'p_product_id': 4, 'p_query': 'K', 'p_after_id': 100,
      'p_favorite_variant_ids': null, 'p_active_only': true, 'p_limit': 100,
    });
    expect(result.getOrElse(() => []).single.unit, 'pair');
  });

  test('128 requests one suggestion without saving a supplier', () async {
    final api = _Client();
    await PartiesRemote(api).suggestCode(PartyKind.supplier);
    expect(api.paths.single, endsWith('/suggest_party_role_code'));
    expect(api.body, {'p_kind': 'SUPPLIER'});
  });

  test('129 preserves the input and server currency, exact proposed and missing current', () async {
    final api = _Client();
    api.rows = [{
      'variant_id': 18, 'currency_id': 4, 'current_amount': null,
      'difference_amount': null, 'proposed_amount': '1234567890123456.1234',
      'as_of': '2026-12-30T12:00:00Z',
    }];
    final result = await ManualPricesRemote(api).preview({18}, 9, '17.23494', 2);
    expect(api.paths.single, endsWith('/preview_manual_variant_price'));
    expect(api.body['p_amount'], '17.23494');
    expect(api.body['p_currency_id'], 2);
    final quote = result.getOrElse(() => {})[18]!;
    expect(quote.currency, 4);
    expect(quote.proposed, Decimal.parse('1234567890123456.1234'));
    expect(quote.difference, isNull);
  });

  test('130 uses audit cursor and permits missing actor', () async {
    final api = _Client();
    api.rows = [{
      'audit_id': 29, 'occurred_at': '2026-12-30T12:00:00Z', 'operation': 'CREATE',
      'price_id': '77', 'variant_id': 4, 'price_list_id': 9,
      'new_amount': '12.3456', 'new_currency_id': 2,
    }];
    final result = await ManualPricesRemote(api).history(3, variant: 4, list: 9, before: 30);
    expect(api.paths.single, endsWith('/list_variant_price_history'));
    expect(api.body['p_before_audit_id'], 30);
    expect(result.getOrElse(() => []).single.actor, isNull);
  });

  test('131 filters favorites before pagination without calling ordinary endpoint', () async {
    final api = _Client();
    final repo = PosRepository(api);
    expect(await repo.catalogPage(1, 2, 3, favorites: []), isEmpty);
    expect(api.paths, isEmpty);
    await repo.catalogPage(1, 2, 3, favorites: [88, 125], offset: 60, query: 'x');
    expect(api.paths.single, endsWith('/pos_catalog_favorite_products'));
    expect(api.body['p_favorite_product_ids'], [88, 125]);
    expect(api.body['p_offset'], 60);
    expect(api.body['p_query'], 'x');
    await repo.catalogPage(1, 2, 3, favorites: null);
    expect(api.paths.last, endsWith('/pos_catalog_products'));
  });
}
