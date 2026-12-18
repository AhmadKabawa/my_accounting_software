import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/data/models/exchange_rate_model.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_draft.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_list_query.dart';

abstract interface class ExchangeRatesRemoteDataSource {
  Future<ApiResult<PaginatedResult<ExchangeRateModel>>> getRates(
    ExchangeRateListQuery q,
  );
  Future<ApiResult<List<ExchangeRateModel>>> getLatestApproved();
  Future<ApiResult<ExchangeRateModel>> create(ExchangeRateDraft d);
  Future<ApiResult<Unit>> setApproved(int id, bool approved);
}
