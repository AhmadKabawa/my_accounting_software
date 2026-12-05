import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_models.dart';

abstract interface class QuickCreateContract {
  Future<Either<Failure, QuickCreateResult>> create(QuickCreateDraft draft);
}
