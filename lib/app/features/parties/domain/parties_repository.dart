import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/domain/party_children.dart';
import 'package:accounting_software/app/features/parties/domain/party_failure_keys.dart';

class PartyPartialFailure extends Failure {
  const PartyPartialFailure({
    required this.partyId,
    required this.cause,
    this.serverParty,
    this.serverRole,
  }) : super(messageKey: PartyFailureKeys.partialSave);
  final int partyId;
  final Failure cause;
  final PartyIdentity? serverParty;
  final PartyRole? serverRole;
  @override
  List<Object?> get props => [
    ...super.props, partyId, cause, serverParty, serverRole,
  ];
}

abstract interface class PartiesRepository {
  Future<Either<Failure, PaginatedResult<PartyRole>>> roles(
    PartyKind kind, PartyQuery query,
  );
  Future<Either<Failure, PartyRole>> role(PartyKind kind, int id);
  Future<Either<Failure, PaginatedResult<PartyIdentity>>> parties(
    String search, int page,
  );
  Future<Either<Failure, PaginatedResult<PartyReference>>> references(
    PartyReferenceKind kind, String search, int page, {int? supplierId}
  );
  Future<Either<Failure, PartyRole>> save(PartySaveRequest request);
  Future<Either<Failure, PartyRole>> setActive(
    PartyKind kind, int roleId, bool active,
  );
  Future<Either<Failure, List<PartyBalance>>> balances(List<int> partyIds);
  Future<Either<Failure, PaginatedResult<CustomerAddress>>> addresses(
    int customerId, int page, {int pageSize = 25}
  );
  Future<Either<Failure, CustomerAddress>> saveAddress(
    int customerId, CustomerAddressDraft draft, {int? addressId}
  );
  Future<Either<Failure, PaginatedResult<SupplierNote>>> notes(
    int supplierId, SupplierNoteStatus? status, int page, {int pageSize = 25}
  );
  Future<Either<Failure, SupplierNote>> saveNote(
    int supplierId, SupplierNoteDraft draft, {int? noteId}
  );
  Future<Either<Failure, SupplierNote>> setNoteStatus(
    int supplierId, int noteId, SupplierNoteStatus status,
  );
}
