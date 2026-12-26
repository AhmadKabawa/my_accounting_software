import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import '../domain/revaluation_query.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/revaluation/domain/revaluation.dart';

enum RevaluationAction {
  draft('save_fx_period_revaluation'),
  post('post_fx_period_revaluation'),
  reverse('reverse_fx_period_revaluation');

  const RevaluationAction(this.rpc);
  final String rpc;
}

class RevaluationRemote {
  const RevaluationRemote(this.api);
  final IApiClient api;

  Future<ApiResult<RevaluationData>> read(int branch, int? period) => api.post(
    const AppEndpoint('/rest/v1/rpc/get_fx_period_revaluation'),
    data: {'p_branch': branch, 'p_period': period},
    fromJson: RevaluationData.fromJson,
  );

  Future<ApiResult<RevaluationData>> page(
    int branch,
    RevaluationQuery query,
  ) async {
    final result = await api.post(
      const AppEndpoint('/rest/v1/rpc/get_fx_revaluation_page'),
      data: {'p_branch': branch, ...query.parameters},
      fromJson: RevaluationData.fromJson,
    );
    if (result case ApiFailure<RevaluationData>(
      exception: final ApiException error,
    ) when error.statusCode == 404) {
      return read(branch, null);
    }
    return result;
  }

  Future<ApiResult<int>> run(
    RevaluationAction action,
    int branch,
    int period,
  ) => api.post(
    AppEndpoint('/rest/v1/rpc/${action.rpc}'),
    data: {'p_branch': branch, 'p_period': period},
  );
}
