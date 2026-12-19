import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/base/use_case.dart';
import 'package:accounting_software/app/features/system_settings/domain/repositories/system_settings_repository.dart';

class GetOpeningReadinessUseCase
    extends UseCase<Map<String, dynamic>, NoParams> {
  GetOpeningReadinessUseCase(this._repository);

  final SystemSettingsRepository _repository;

  @override
  Future<Either<Failure, Map<String, dynamic>>> call(NoParams params) =>
      _repository.getOpeningReadiness();
}
