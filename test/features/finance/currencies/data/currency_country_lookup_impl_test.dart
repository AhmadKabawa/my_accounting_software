import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/currencies/data/repositories/currency_country_lookup_impl.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/repositories/currency_country_lookup.dart';

class _Api extends Fake implements IApiClient {
  Map<String, dynamic>? parameters;
  bool fail = false;
  List<dynamic> rows = [
    {'id': '2', 'name': 'Canada', 'code': 'CA', 'is_active': false},
  ];

  @override
  Future<ApiResult<T>> get<T>(
    AppEndpoint path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool? requiresAuth,
  }) async {
    expect(path.path, '/rest/v1/countries');
    parameters = queryParameters;
    if (fail) return ApiFailure(ApiException.unknown());
    return ApiSuccess(fromJsonList!(rows));
  }
}

void main() {
  test('country search preserves the server filter, stable order and inactive label', () async {
    final api = _Api();
    final lookup = CurrencyCountryLookupImpl(api);
    expect((await lookup.search(' CA ')).getOrElse(() => []), const [CountryOption(2, 'Canada', 'CA', false)]);
    expect(api.parameters, {
      'select': 'id,name,code,is_active',
      'order': 'name.asc,id.asc',
      'limit': '250',
      'or': '(name.ilike."*CA*",code.ilike."*CA*")',
    });
    await lookup.search('');
    expect(api.parameters!.containsKey('or'), isFalse);
  });

  test('country rehydration uses exact ID and distinguishes missing from failure', () async {
    final api = _Api();
    final lookup = CurrencyCountryLookupImpl(api);
    expect((await lookup.byId(2)).getOrElse(() => null), const CountryOption(2, 'Canada', 'CA', false));
    expect(api.parameters!['id'], 'eq.2');
    expect(api.parameters!['limit'], '1');
    api.rows = [];
    final missing = await lookup.byId(2);
    expect(missing.isRight(), isTrue);
    expect(missing.getOrElse(() => null), isNull);
    api.fail = true;
    expect((await lookup.byId(2)).isLeft(), isTrue);
    expect((await lookup.search('CA')).isLeft(), isTrue);
  });
}
