import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:dartz/dartz.dart';

import '../../domain/repositories/currency_country_lookup.dart';

class CurrencyCountryLookupImpl implements CurrencyCountryLookup {
  const CurrencyCountryLookupImpl(this._api);
  final IApiClient _api;
  static const _endpoint = AppEndpoint('/rest/v1/countries');

  @override
  Future<Either<Failure, List<CountryOption>>> search(String query) async {
    final term = PostgrestValue.escapeLike(query.trim());
    final result = await _api.get<List<CountryOption>>(
      _endpoint,
      queryParameters: {
        'select': 'id,name,code,is_active',
        'order': 'name.asc,id.asc',
        'limit': '250',
        if (term.isNotEmpty)
          'or': '(name.ilike."*$term*",code.ilike."*$term*")',
      },
      fromJsonList: _parse,
    );
    return result.toEither();
  }

  @override
  Future<Either<Failure, CountryOption?>> byId(int id) async {
    final result = await _api.get<List<CountryOption>>(
      _endpoint,
      queryParameters: {
        'select': 'id,name,code,is_active',
        'id': 'eq.$id',
        'limit': '1',
      },
      fromJsonList: _parse,
    );
    return result.toEither().map((items) => items.firstOrNull);
  }

  List<CountryOption> _parse(List<dynamic> rows) => rows.map((raw) {
    final r = raw as Map<String, dynamic>;
    return CountryOption(
      int.parse(r['id'].toString()),
      r['name'] as String,
      r['code'] as String,
      r['is_active'] as bool? ?? true,
    );
  }).toList();
}
