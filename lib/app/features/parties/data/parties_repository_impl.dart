import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/parties/data/parties_remote.dart';
import 'package:accounting_software/app/features/parties/domain/party_children.dart';
import 'package:accounting_software/app/features/parties/domain/party_failure_keys.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/domain/parties_repository.dart';

class PartiesRepositoryImpl implements PartiesRepository {
  const PartiesRepositoryImpl(this.remote);
  final PartiesRemote remote;

  Failure _map(AppException error) =>
      error is ApiException && error.errorCode == '23505'
      ? const ValidationFailure(messageKey: PartyFailureKeys.duplicate)
      : ExceptionMapper.map(error);

  Future<Either<Failure, T>> _read<T>(
    Future<ApiResult<T>> request,
  ) async => (await request).when(
    success: (value) => Right<Failure, T>(value),
    failure: (error) => Left<Failure, T>(_map(error)),
  );

  @override
  Future<Either<Failure, PaginatedResult<PartyRole>>> roles(
    PartyKind kind, PartyQuery query,
  ) => _read(remote.roles(kind, query));

  @override
  Future<Either<Failure, PartyRole>> role(PartyKind kind, int id) async =>
      (await _read(remote.roles(
        kind, const PartyQuery(pageSize: 1), id: id,
      ))).fold(
        Left.new,
        (rows) => rows.items.length == 1
            ? Right(rows.items.single)
            : const Left(NotFoundFailure()),
      );

  @override
  Future<Either<Failure, PaginatedResult<PartyIdentity>>> parties(
    String search, int page,
  ) => _read(remote.parties(search, page));

  @override
  Future<Either<Failure, PaginatedResult<PartyReference>>> references(
    PartyReferenceKind kind, String search, int page, {int? supplierId}
  ) async {
    if (kind == PartyReferenceKind.invoice &&
        (supplierId == null || supplierId <= 0)) {
      return const Left(ValidationFailure());
    }
    return _read(remote.references(
      kind, search, page, supplierId: supplierId,
    ));
  }

  @override
  Future<Either<Failure, PartyRole>> save(PartySaveRequest request) async {
    if (!request.isValid) return const Left(ValidationFailure());
    var partyId = request.partyId;
    final kind = request.role.kind;
    if (partyId != null) {
      final existing = await remote.roles(
        kind, const PartyQuery(pageSize: 1), partyId: partyId,
      );
      if (existing is ApiFailure<PaginatedResult<PartyRole>>) {
        return Left(_map(existing.exception));
      }
      final rows = (existing as ApiSuccess<PaginatedResult<PartyRole>>).data;
      if (rows.items.isNotEmpty && rows.items.single.id != request.roleId) {
        return const Left(ValidationFailure(
          messageKey: PartyFailureKeys.existingRole,
        ));
      }
      if (rows.items.isEmpty && request.roleId != null) {
        return const Left(NotFoundFailure());
      }
    }

    final draft = request.party;
    if (draft != null) {
      final saved = await remote.saveParty(draft, partyId);
      if (saved is ApiFailure<PartyIdentity>) {
        return Left(_map(saved.exception));
      }
      partyId = (saved as ApiSuccess<PartyIdentity>).data.id;
    }
    if (partyId == null) return const Left(ValidationFailure());
    final savedRole = await remote.saveRole(
      request.role, partyId, request.roleId,
    );
    if (savedRole is ApiSuccess<PartyRole>) return Right(savedRole.data);

    final error = (savedRole as ApiFailure<PartyRole>).exception;
    // A party is not a draft document. Never delete it to compensate.
    // Even a failed role response could hide a committed role insert.
    return Left(await _partial(kind, partyId, _map(error)));
  }

  Future<PartyPartialFailure> _partial(
    PartyKind kind, int partyId, Failure cause,
  ) async {
    final party = await remote.parties('', 1, id: partyId);
    final role = await remote.roles(
      kind, const PartyQuery(pageSize: 1), partyId: partyId,
    );
    return PartyPartialFailure(
      partyId: partyId,
      cause: cause,
      serverParty: party.when(
        success: (rows) => rows.items.length == 1 ? rows.items.single : null,
        failure: (_) => null,
      ),
      serverRole: role.when(
        success: (rows) => rows.items.length == 1 ? rows.items.single : null,
        failure: (_) => null,
      ),
    );
  }

  @override
  Future<Either<Failure, PartyRole>> setActive(
    PartyKind kind, int roleId, bool active,
  ) => _read(remote.setActive(kind, roleId, active));

  @override
  Future<Either<Failure, List<PartyBalance>>> balances(
    List<int> partyIds,
  ) async {
    if (partyIds.isEmpty) return const Right([]);
    final result = <PartyBalance>[];
    var page = 1;
    while (true) {
      final response = await remote.balances(partyIds, page);
      if (response is ApiFailure<PaginatedResult<PartyBalance>>) {
        return Left(_map(response.exception));
      }
      final data =
          (response as ApiSuccess<PaginatedResult<PartyBalance>>).data;
      result.addAll(data.items);
      if (!data.hasNextPage) return Right(List.unmodifiable(result));
      if (data.items.isEmpty) return const Left(UnexpectedFailure());
      page++;
    }
  }

  @override
  Future<Either<Failure, PaginatedResult<CustomerAddress>>> addresses(
    int customerId, int page, {int pageSize = 25}
  ) => _read(remote.addresses(customerId, page, pageSize: pageSize));

  @override
  Future<Either<Failure, CustomerAddress>> saveAddress(
    int customerId, CustomerAddressDraft draft, {int? addressId}
  ) async {
    if (customerId <= 0 || !draft.isValid) {
      return const Left(ValidationFailure());
    }
    if (addressId != null) {
      final existing = await remote.addressById(customerId, addressId);
      if (existing is ApiFailure<PaginatedResult<CustomerAddress>>) {
        return Left(_map(existing.exception));
      }
      final rows =
          (existing as ApiSuccess<PaginatedResult<CustomerAddress>>).data;
      if (rows.items.length != 1) return const Left(NotFoundFailure());
    }
    if (draft.isDefault) {
      final cleared = await remote.clearOtherDefaults(customerId, addressId);
      if (cleared is ApiFailure<List<CustomerAddress>>) {
        return Left(_map(cleared.exception));
      }
    }
    final saved = await _read(
      remote.saveAddress(customerId, draft, addressId),
    );
    return saved.fold(
      (failure) => Left(draft.isDefault
          ? const ValidationFailure(
              messageKey: PartyFailureKeys.partialAddress,
            )
          : failure),
      Right.new,
    );
  }

  @override
  Future<Either<Failure, PaginatedResult<SupplierNote>>> notes(
    int supplierId, SupplierNoteStatus? status, int page, {int pageSize = 25}
  ) => _read(remote.notes(supplierId, status, page, pageSize: pageSize));

  @override
  Future<Either<Failure, SupplierNote>> saveNote(
    int supplierId, SupplierNoteDraft draft, {int? noteId}
  ) async {
    if (supplierId <= 0 || !draft.isValid) {
      return const Left(ValidationFailure());
    }
    final invoiceId = draft.invoiceId;
    if (invoiceId != null) {
      final invoice = await remote.invoiceById(supplierId, invoiceId);
      if (invoice is ApiFailure<PaginatedResult<PartyReference>>) {
        return Left(_map(invoice.exception));
      }
      final rows =
          (invoice as ApiSuccess<PaginatedResult<PartyReference>>).data;
      if (rows.items.length != 1) return const Left(NotFoundFailure());
    }
    return _read(remote.saveNote(supplierId, draft, noteId));
  }

  @override
  Future<Either<Failure, SupplierNote>> setNoteStatus(
    int supplierId, int noteId, SupplierNoteStatus status,
  ) => _read(remote.setNoteStatus(supplierId, noteId, status));
}
