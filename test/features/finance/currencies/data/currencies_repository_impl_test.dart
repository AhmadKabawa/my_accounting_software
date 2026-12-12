import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/currencies/data/datasources/currencies_remote_data_source.dart';
import 'package:accounting_software/app/features/finance/currencies/data/models/currency_model.dart';
import 'package:accounting_software/app/features/finance/currencies/data/repositories/currencies_repository_impl.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_draft.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_list_query.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/failures/currency_failures.dart';

class _CurrenciesRemote implements CurrenciesRemoteDataSource {
  ApiResult<PaginatedResult<CurrencyModel>> listResult =
      ApiFailure(ApiException.unknown());
  ApiResult<CurrencyModel> writeResult = ApiFailure(ApiException.unknown());

  @override
  Future<ApiResult<PaginatedResult<CurrencyModel>>> getCurrencies(
    CurrencyListQuery query,
  ) async => listResult;

  @override
  Future<ApiResult<CurrencyModel>> createCurrency(CurrencyDraft draft) async =>
      writeResult;

  @override
  Future<ApiResult<CurrencyModel>> updateCurrency(
    int id,
    CurrencyDraft draft,
  ) async => writeResult;

  @override
  Future<ApiResult<bool>> hasActivePriceLists(int id) async =>
      const ApiSuccess(false);

  @override
  Future<ApiResult<Unit>> setActive(int id, bool active) async =>
      const ApiSuccess(unit);
}

void main() {
  late _CurrenciesRemote remote;
  late CurrenciesRepositoryImpl repository;

  const draft = CurrencyDraft(
    code: 'EUR',
    name: 'Euro',
    decimalPlaces: 2,
    roundingIncrement: '0',
    roundingMethod: 'HALF_UP',
    isActive: true,
  );

  setUp(() {
    remote = _CurrenciesRemote();
    repository = CurrenciesRepositoryImpl(remote);
  });

  for (final code in ['42703', 'PGRST205']) {
    test('$code maps to CurrencySchemaOutdatedFailure', () async {
      remote.listResult = ApiFailure(
        ApiException.badRequest(errorCode: code),
      );

      final result = await repository.getCurrencies(const CurrencyListQuery());

      result.fold(
        (failure) => expect(failure, isA<CurrencySchemaOutdatedFailure>()),
        (_) => fail('Expected schema-outdated failure'),
      );
    });
  }

  test('23505 maps to CurrencyDuplicateFailure', () async {
    remote.writeResult = ApiFailure(
      ApiException.conflict(errorCode: '23505'),
    );

    final result = await repository.createCurrency(draft);

    result.fold(
      (failure) => expect(failure, isA<CurrencyDuplicateFailure>()),
      (_) => fail('Expected duplicate-currency failure'),
    );
  });
}
