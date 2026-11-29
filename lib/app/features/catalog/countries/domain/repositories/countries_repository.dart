import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country_draft.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country_list_query.dart';

abstract interface class CountriesRepository {
  Future<Either<Failure, PaginatedResult<Country>>> getCountries(
    CountryListQuery query,
  );
  Future<Either<Failure, Country>> createCountry(CountryDraft draft);
  Future<Either<Failure, Country>> updateCountry({
    required int id,
    required CountryDraft draft,
  });
  Future<Either<Failure, Unit>> deleteCountry(int id);
  Future<Either<Failure, Unit>> setCountryActive({
    required int id,
    required bool isActive,
  });
}
