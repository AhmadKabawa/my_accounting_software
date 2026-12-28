import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:dartz/dartz.dart';

import 'org_pos_models.dart';

enum OrgPosReferenceKind { cashbox, warehouse, bank, terminal }

typedef OrgPosCashboxLookup =
    Future<Either<Failure, PaginatedResult<OrgPosReference<int>>>> Function(
      int branch,
      String search,
      int page,
    );

abstract interface class OrgPosRepository {
  String newCreationRequest();

  Future<Either<Failure, OrgPosPage>> list(
    int branch,
    OrgPosTab tab,
    OrgPosQuery query,
  );

  Future<Either<Failure, PaginatedResult<OrgPosReference<int>>>> options(
    int branch,
    OrgPosReferenceKind kind,
    String search,
    int page,
  );

  Future<Either<Failure, PaginatedResult<OrgPosReference<String>>>>
  cashierOptions(int branch, String search, int page);

  Future<Either<Failure, int>> save(
    int branch,
    OrgPosDraft draft, {
    int? terminal,
    String? request,
  });

  Future<Either<Failure, Unit>> setStatus(
    int branch,
    int terminal,
    bool active,
  );

  Future<Either<Failure, Unit>> changeAssignment(
    int branch,
    int terminal,
    String user,
    OrgPosAssignment operation,
  );
}
