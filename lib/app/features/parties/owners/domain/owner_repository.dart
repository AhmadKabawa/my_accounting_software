import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';

import 'package:accounting_software/app/features/parties/owners/domain/owner_movement.dart';

abstract interface class OwnerRepository {
  Future<Either<Failure, Decimal?>> activeShare();
  Future<Either<Failure, PaginatedResult<OwnerMovement>>> movements(int partyId, int page, int pageSize);
  Future<Either<Failure, PaginatedResult<Owner>>> list(OwnerQuery query);
  Future<Either<Failure, Owner>> detail(int id);
  Future<Either<Failure, Owner?>> byParty(int partyId);
  Future<Either<Failure, PaginatedResult<PartyIdentity>>> parties(
    String search,
    int page,
  );

  /// Creates only a role on an existing party; no implicit party creation.
  Future<Either<Failure, Owner>> create(OwnerDraft draft, {required bool Function() canContinue});

  /// Conditional update; the role never changes its party.
  Future<Either<Failure, Owner>> update(Owner original, OwnerDraft draft, {required bool Function() canContinue});
}
