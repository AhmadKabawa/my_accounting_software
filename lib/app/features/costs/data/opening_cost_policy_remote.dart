import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';

import 'costs_endpoints.dart';

class OpeningCostPolicyRemote {
  const OpeningCostPolicyRemote(this.api);

  final IApiClient api;

  Future<ApiResult<String>> set(int? branch, bool enabled) => api.post<String>(
    CostsEndpoints.setOpeningCostPolicy,
    data: {'p_branch': branch, 'p_enabled': enabled},
  );
}
