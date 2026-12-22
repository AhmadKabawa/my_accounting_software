import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/repository_executor.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';

import '../domain/allowed_price_list.dart';

class AllowedPriceListsRemote
    with RepositoryExecutor
    implements AllowedPriceListsRepository {
  const AllowedPriceListsRemote(this._api);
  final IApiClient _api;
  static const _endpoint = AppEndpoint('/rest/v1/rpc/get_allowed_price_lists');
  @override
  Future<Either<Failure, List<AllowedPriceList>>> load({
    required int? branchId,
    int? terminalId,
    int? customerId,
  }) => execute(
    () async => (await _api.post<List<AllowedPriceList>>(
      _endpoint,
      data: {
        'p_branch': branchId,
        'p_terminal': terminalId,
        'p_customer': customerId,
      },
      fromJsonList: (rows) => [
        for (final row in rows.cast<Map<String, dynamic>>())
          AllowedPriceList(
            id: row['price_list_id'] as int,
            name: row['name'] as String,
            code: row['code'] as String,
            currencyId: row['currency_id'] as int,
            isDefault: row['is_default'] as bool,
          ),
      ],
    )).toEither(),
  );
}
