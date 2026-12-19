import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/currencies/data/models/currency_model.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_draft.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_list_query.dart';

abstract interface class CurrenciesRemoteDataSource {
  Future<ApiResult<PaginatedResult<CurrencyModel>>> getCurrencies(
    CurrencyListQuery q,
  );
  Future<ApiResult<CurrencyModel>> createCurrency(CurrencyDraft d);
  Future<ApiResult<CurrencyModel>> updateCurrency(int id, CurrencyDraft d);
  Future<ApiResult<bool>> hasActivePriceLists(int id);
  Future<ApiResult<Unit>> setActive(int id, bool active);
}
