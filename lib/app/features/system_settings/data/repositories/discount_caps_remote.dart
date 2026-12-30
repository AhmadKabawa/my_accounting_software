import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import '../../domain/repositories/discount_caps.dart';

class DiscountCapsRemote implements DiscountCaps {
  const DiscountCapsRemote(this.api);
  final IApiClient api;
  @override
  Future<void> set(int? branch, String? percent) async {
    (await api.post<dynamic>(
      const AppEndpoint('/rest/v1/rpc/set_discount_cap'),
      data: {'p_branch': branch, 'p_percent': percent},
    )).toEither().fold((f) => throw f, (_) {});
  }
}
