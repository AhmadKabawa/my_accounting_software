import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:dartz/dartz.dart';

import 'opening_command.dart';
import 'opening_models.dart';

abstract interface class OpeningRepository {
  Future<Either<Failure, OpeningLookups>> lookups(
    OpeningStep step,
    int? branchId,
    OpeningRead read,
  );
  Future<Either<Failure, List<OpeningVariant>>> variants(
    int productId,
    OpeningRead read,
  );
  Future<Either<Failure, OpeningReadiness>> readiness(OpeningRead read);
  Future<OpeningEvidence> evidence(OpeningCommand command, OpeningRead read);
}

/// The live composition supplies no implementation until server-side
/// uniqueness and reconciliation have been verified.
typedef OpeningWriter = Future<OpeningResult> Function(OpeningCommand command);

abstract interface class OpeningSignoff {
  Future<void> approve(int? branch, String snapshot, String evidence);
  Future<void> policy(int? branch, bool enabled);
}

class OpeningNotReady implements Exception {}
