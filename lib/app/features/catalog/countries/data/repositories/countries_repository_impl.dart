import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/features/catalog/countries/data/datasources/countries_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/countries/data/models/country_model.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country_draft.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country_list_query.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/repositories/countries_repository.dart';

class CountriesRepositoryImpl
    with RepositoryExecutor
    implements CountriesRepository {
  const CountriesRepositoryImpl(this._remote);
  final CountriesRemoteDataSource _remote;

  @override
  Future<Either<Failure, PaginatedResult<Country>>> getCountries(
    CountryListQuery query,
  ) => execute(() async {
    final result = await _remote.getCountries(query);
    return switch (result) {
      ApiSuccess<PaginatedResult<CountryModel>>(:final data) => Right(
        PaginatedResult<Country>(
          items: data.items.map((item) => item.toEntity()).toList(),
          totalCount: data.totalCount,
          currentPage: data.currentPage,
          totalPages: data.totalPages,
          isFromCache: data.isFromCache,
        ),
      ),
      ApiFailure<PaginatedResult<CountryModel>>(:final exception) => Left(
        ExceptionMapper.map(exception),
      ),
    };
  });

  @override
  Future<Either<Failure, Country>> createCountry(CountryDraft draft) =>
      execute(() async {
        final result = await _remote.createCountry(draft);
        return switch (result) {
          ApiSuccess<CountryModel>(:final data) => Right(data.toEntity()),
          ApiFailure<CountryModel>(:final exception) => Left(
            _mapWriteFailure(exception),
          ),
        };
      });

  @override
  Future<Either<Failure, Country>> updateCountry({
    required int id,
    required CountryDraft draft,
  }) => execute(() async {
    final result = await _remote.updateCountry(id: id, draft: draft);
    return switch (result) {
      ApiSuccess<CountryModel>(:final data) => Right(data.toEntity()),
      ApiFailure<CountryModel>(:final exception) => Left(
        _mapWriteFailure(exception),
      ),
    };
  });

  @override
  Future<Either<Failure, Unit>> deleteCountry(int id) => execute(() async {
    final result = await _remote.deleteCountry(id);
    return switch (result) {
      ApiSuccess<Unit>() => const Right(unit),
      ApiFailure<Unit>(:final exception) => Left(
        ExceptionMapper.map(exception),
      ),
    };
  });

  @override
  Future<Either<Failure, Unit>> setCountryActive({
    required int id,
    required bool isActive,
  }) => execute(() async {
    final result = await _remote.setCountryActive(id: id, isActive: isActive);
    return switch (result) {
      ApiSuccess<Unit>() => const Right(unit),
      ApiFailure<Unit>(:final exception) => Left(
        ExceptionMapper.map(exception),
      ),
    };
  });

  Failure _mapWriteFailure(AppException exception) =>
      exception is ApiException && exception.errorCode == '23505'
      ? const ValidationFailure(messageKey: ErrorKeys.conflict, statusCode: 409)
      : ExceptionMapper.map(exception);
}
