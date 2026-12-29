import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';

import 'revaluation.dart';
import 'revaluation_query.dart';

enum RevaluationAction { draft, post, reverse }

abstract interface class RevaluationRepository {
  Future<Either<Failure, RevaluationData>> read(int branch, int? period);
  Future<Either<Failure, RevaluationData>> page(int branch, RevaluationQuery query);
  Future<Either<Failure, int>> run(RevaluationAction action, int branch, int period);
}
