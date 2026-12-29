import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import '../domain/revaluation_query.dart';
import '../domain/revaluation_repository.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import '../domain/revaluation.dart';
import 'revaluation_mapping.dart';

class RevaluationRemote implements RevaluationRepository {
  const RevaluationRemote(this.api);
  final IApiClient api;

  @override
  Future<Either<Failure, RevaluationData>> read(int branch, int? period) async =>
      (await api.post<RevaluationData>(
        const AppEndpoint('/rest/v1/rpc/get_fx_period_revaluation'),
        data: {'p_branch': branch, 'p_period': period},
        fromJson: decodeRevaluationData,
      )).toEither();

  @override
  Future<Either<Failure, RevaluationData>> page(
    int branch,
    RevaluationQuery query,
  ) async {
    final result = await api.post(
      const AppEndpoint('/rest/v1/rpc/get_fx_revaluation_page'),
      data: {'p_branch': branch, ...query.parameters},
      fromJson: decodeRevaluationData,
    );
    if (result case ApiFailure<RevaluationData>(
      exception: final ApiException error,
    ) when error.statusCode == 404) {
      return read(branch, null);
    }
    return result.toEither();
  }

  @override
  Future<Either<Failure, int>> run(
    RevaluationAction action,
    int branch,
    int period,
  ) async {
    final rpc = switch (action) {
      RevaluationAction.draft => 'save_fx_period_revaluation',
      RevaluationAction.post => 'post_fx_period_revaluation',
      RevaluationAction.reverse => 'reverse_fx_period_revaluation',
    };
    return (await api.post<int>(
      AppEndpoint('/rest/v1/rpc/$rpc'),
      data: {'p_branch': branch, 'p_period': period},
    )).toEither();
  }
}
