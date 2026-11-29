import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/catalog/countries/data/models/country_model.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country_draft.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country_list_query.dart';

abstract interface class CountriesRemoteDataSource {
  Future<ApiResult<PaginatedResult<CountryModel>>> getCountries(
    CountryListQuery query,
  );
  Future<ApiResult<CountryModel>> createCountry(CountryDraft draft);
  Future<ApiResult<CountryModel>> updateCountry({
    required int id,
    required CountryDraft draft,
  });
  Future<ApiResult<Unit>> deleteCountry(int id);
  Future<ApiResult<Unit>> setCountryActive({
    required int id,
    required bool isActive,
  });
}
