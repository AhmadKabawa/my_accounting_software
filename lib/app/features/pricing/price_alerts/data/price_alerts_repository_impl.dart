import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';

import '../../shared/data/pricing_rule_failure_mapping.dart';
import '../domain/price_alerts_repository.dart';
import '../domain/product_price_alerts.dart';
import 'price_alerts_mapping.dart';

class PriceAlertsRepositoryImpl with RepositoryExecutor
    implements PriceAlertsRepository {
  PriceAlertsRepositoryImpl(this._api);

  final IApiClient _api;

  @override
  Future<Either<Failure, PriceAlertsPage>> readPage({
    required int priceListId,
    required String? type,
    required String search,
    required int offset,
    required int limit,
  }) => execute(() async {
    final result = await _api.post<PriceAlertsPage>(
      const AppEndpoint('/rest/v1/rpc/get_price_alerts_by_product'),
      data: {
        'p_price_list_id': priceListId,
        'p_alert_type': type,
        'p_search': search,
        'p_offset': offset,
        'p_limit': limit,
      },
      fromJson: decodePriceAlertsPage,
    );
    return result.when(
      success: Right.new,
      failure: (exception) => Left(mapPricingRuleFailure(exception)),
    );
  });
}
