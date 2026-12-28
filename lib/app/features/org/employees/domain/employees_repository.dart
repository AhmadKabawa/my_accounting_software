import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';

import 'employee.dart';

abstract interface class EmployeesRepository {
  Future<Either<Failure, PaginatedResult<Employee>>> list(
    EmployeeQuery query,
    List<int> branches,
  );

  Future<Either<Failure, List<EmployeeParty>>> availableParties();

  Future<EmployeeSaveResult> save(
    EmployeeDraft draft, {
    Employee? original,
    required bool Function() authorized,
  });
}
