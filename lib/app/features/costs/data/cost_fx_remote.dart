import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import '../domain/cost_fx_quote.dart';
import 'costs_endpoints.dart';

class CostFxRemote implements CostFxRepository {
  const CostFxRemote(this.api);
  final IApiClient api;

  @override
  Future<Either<Failure, CostFxQuote>> load(int currencyId) async =>
      (await api.post<CostFxQuote>(
        const AppEndpoint('/rest/v1/rpc/get_cost_fx_quote'),
        data: {'p_currency': currencyId},
        fromJson: (json) => CostFxQuote.fromJson(currencyId, json),
      )).toEither();

  @override
  Future<Either<Failure, Unit>> save({
    required int id,
    required bool model,
    required String cost,
    required String reason,
    required CostFxQuote quote,
  }) async => (await api.post<Unit>(
    model ? CostsEndpoints.setModelCost : CostsEndpoints.setVariantCost,
    data: {
      (model ? 'p_product' : 'p_variant'): id,
      'p_cost': cost,
      'p_currency': quote.currencyId,
      'p_reason': reason,
      'p_fx_quote': quote.quote.toString(),
      'p_fx_side': quote.side,
      'p_fx_reason': quote.manualReason,
    },
    fromJson: (_) => unit,
  )).toEither();
}
