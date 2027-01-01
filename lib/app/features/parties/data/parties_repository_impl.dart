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

class PartiesRepositoryImpl implements PartiesRepository, PartyCodeSuggestions {
  const PartiesRepositoryImpl(this.remote);
  final PartiesRemote remote;

  @override
  Future<Either<Failure, String>> suggestCode(PartyKind kind) async =>
      (await remote.suggestCode(kind)).toEither();

  Failure _map(AppException error) =>
      error is ApiException && error.errorCode == '23505'
      ? ValidationFailure(messageKey: RegExp(
          r'customers_customer_code_key|suppliers_supplier_code_key',
        ).hasMatch('${error.message} ${error.details}') ? PartyFailureKeys.codeTaken : PartyFailureKeys.duplicate)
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
    final saved = await remote.savePartyRole(request);
    if (saved is ApiFailure<PartySaveReceipt>) {
      return Left(_saveFailure(saved.exception));
    }
    final receipt = (saved as ApiSuccess<PartySaveReceipt>).data;
    final result = await role(request.role.kind, receipt.roleId);
    return result.fold(
      (_) => Left(PartySaveVerificationFailure(committedRoleId: receipt.roleId)),
      Right.new,
    );
  }

  Failure _saveFailure(AppException error) {
    if (error is! ApiException || {
      ApiExceptionType.timeout, ApiExceptionType.noInternet,
      ApiExceptionType.cancelled, ApiExceptionType.serverError,
      ApiExceptionType.unknown,
    }.contains(error.type)) {
      return const PartySaveVerificationFailure();
    }
    return _map(error);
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
      if (!data.hasNextPage && (data.totalIsExact || data.items.length < 100)) {
        return Right(List.unmodifiable(result));
      }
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
    final current = await role(PartyKind.customer, customerId);
    final row = current.fold<PartyRole?>((_) => null, (value) => value);
    if (row == null) return current.fold(Left.new, (_) => const Left(NotFoundFailure()));
    // The receipt contains every address, not just the changed row. Read
    // existing IDs before insertion; never guess when the result is ambiguous.
    final existingIds = <int>{};
    if (addressId == null) {
      var page = 1;
      while (true) {
        final response = await _read(remote.addresses(customerId, page));
        final rows = response.fold<PaginatedResult<CustomerAddress>?>(
          (_) => null, (value) => value,
        );
        if (rows == null) return response.fold(Left.new, (_) => const Left(UnexpectedFailure()));
        existingIds.addAll(rows.items.map((a) => a.id));
        if (!rows.hasNextPage) break;
        if (rows.items.isEmpty) return const Left(UnexpectedFailure());
        page++;
      }
    }
    final result = await remote.saveAddressAtomic(row, draft, addressId);
    if (result is ApiFailure<PartySaveReceipt>) {
      return Left(_saveFailure(result.exception));
    }
    final receipt = (result as ApiSuccess<PartySaveReceipt>).data;
    final matches = receipt.addresses.where((a) => addressId != null
        ? a.id == addressId
        : !existingIds.contains(a.id)).toList();
    return matches.length == 1 ? Right(matches.single) :
        Left(PartySaveVerificationFailure(committedRoleId: customerId));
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
