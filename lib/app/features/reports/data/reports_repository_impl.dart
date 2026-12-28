import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/reports/domain/report_query.dart';
import 'package:accounting_software/app/features/reports/domain/report_row.dart';
import 'package:accounting_software/app/features/reports/domain/reports_repository.dart';
import 'package:accounting_software/app/features/reports/data/report_mapping.dart';

class ReportsRepositoryImpl implements ReportsRepository {
  const ReportsRepositoryImpl(this.api);
  final IApiClient api;

  @override
  Future<Either<Failure, ReportPageResult>> read(ReportQuery query) async {
    if (!query.valid) return const Left(ValidationFailure());
    final result = await api.post<ReportPageResult>(
      const AppEndpoint('/rest/v1/rpc/get_d1_report'),
      data: ReportMapping.request(query),
      fromJson: (json) => ReportMapping.page(json, query),
    );
    return result.toEither();
  }
}
