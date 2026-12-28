import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_movement.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_payment.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_payment_repository.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_repository.dart';

class OwnerPaymentRepositoryImpl implements OwnerPaymentRepository {
  const OwnerPaymentRepositoryImpl(this.api, this.owners);
  final IApiClient api;
  final OwnerRepository owners;
  static const _payments = AppEndpoint('/rest/v1/payments');
  static const _lines = AppEndpoint('/rest/v1/payment_lines');
  static const _accounts = AppEndpoint('/rest/v1/financial_accounts');
  static const _reasons = AppEndpoint('/rest/v1/payment_reasons');
  static const _accountFields = 'id,name,currency_id,branch_id,gl_account_id,currency:currencies(code,decimal_places)';
  static const _reasonFields = 'id,name,payment_type,gl_account_id';

  Map<String, Object?> _accountQuery(int branchId) => {
    'select': _accountFields, 'type': 'eq.BANK', 'is_active': 'eq.true',
    'bank_account_id': 'not.is.null', 'gl_account_id': 'not.is.null',
    'or': '(branch_id.is.null,branch_id.eq.$branchId)', 'order': 'name.asc,id.asc',
  };
  Map<String, Object?> _reasonQuery(OwnerMovementKind kind) => {
    'select': _reasonFields, 'applies_to': 'eq.PAYMENT', 'is_active': 'eq.true',
    'payment_type': 'eq.${kind.code}', 'gl_account_id': 'not.is.null', 'order': 'name.asc,id.asc',
  };
  OwnerBankAccount _account(Map<String, dynamic> row) {
    final currency = row['currency'] as Map<String, dynamic>;
    return OwnerBankAccount(row['id'] as int, row['name'] as String,
      row['currency_id'] as int, currency['code'] as String, currency['decimal_places'] as int,
      row['branch_id'] as int?, row['gl_account_id'] as int);
  }
  OwnerPaymentReason _reason(Map<String, dynamic> row) => OwnerPaymentReason(
    row['id'] as int, row['name'] as String,
    OwnerMovementKind.values.firstWhere((kind) => kind.code == row['payment_type']),
    row['gl_account_id'] as int,
  );

  @override
  Future<Either<Failure, PaginatedResult<OwnerPaymentReason>>> reasons(OwnerMovementKind kind, String search, int page) async =>
    (await api.getPaginated(_reasons, queryParameters: {
      ..._reasonQuery(kind),
      if (search.trim().isNotEmpty) 'name': 'ilike."*${PostgrestValue.escapeLike(search.trim())}*"',
    }, fromJson: _reason, parser: PaginatedParserPresets.supabase, page: page, limit: 25)).toEither();

  @override
  Future<Either<Failure, PaginatedResult<OwnerBankAccount>>> accounts(int branchId, String search, int page) async =>
    (await api.getPaginated(_accounts, queryParameters: {
      ..._accountQuery(branchId),
      if (search.trim().isNotEmpty) 'name': 'ilike."*${PostgrestValue.escapeLike(search.trim())}*"',
    }, fromJson: _account, parser: PaginatedParserPresets.supabase, page: page, limit: 25)).toEither();

  static Map<String, Object?> header(OwnerPaymentDraft draft) => {
    'party_id': draft.partyId, 'branch_id': draft.branchId, 'reason_id': draft.reason.id,
    'payment_type': draft.kind.code, 'payment_context': 'REGULAR_PAYMENT', 'status': 'DRAFT',
    'payment_date': draft.date.toUtc().toIso8601String(),
    'reference_number': PostgrestValue.nullableTrim(draft.reference),
    'notes': PostgrestValue.nullableTrim(draft.notes),
  };
  static Map<String, Object?> line(int payment, OwnerPaymentDraft draft) => {
    'payment_id': payment, 'financial_account_id': draft.account.id, 'currency_id': draft.amount.currencyId,
    'amount': draft.amount.toPlainString(), 'direction': draft.direction, 'line_type': 'PAYMENT',
    'payment_method': draft.method.code,
  };

  Future<Either<Failure, String>> _status(int id) async =>
      (await api.get<String>(_payments,
        queryParameters: {'select': 'id,status,payment_type', 'id': 'eq.$id',
          'payment_type': 'in.(OWNER_WITHDRAWAL,OWNER_CONTRIBUTION)'},
        fromJsonList: (rows) => PostgrestValue.single(rows, (row) => row['status'] as String, what: 'owner payment'),
      )).toEither();

  bool _uncertain(Object exception) => exception is ApiException && (
    exception.type == ApiExceptionType.timeout || exception.type == ApiExceptionType.cancelled ||
    exception.type == ApiExceptionType.serverError || exception.type == ApiExceptionType.unknown
  );

  @override
  Future<Either<Failure, int>> createAndPost(OwnerPaymentDraft draft, {required bool Function() canContinue}) async {
    if (!canContinue()) return const Left(PermissionFailure());
    if (!draft.isValid) return const Left(ValidationFailure());
    final owner = await owners.detail(draft.ownerId);
    final validOwner = owner.fold((_) => false, (row) => row.draft.active &&
      row.draft.partyId == draft.partyId && row.party?.active == true);
    if (!canContinue() || !validOwner) return const Left(PermissionFailure());
    // Revalidate the selected bank/reason against the same authoritative filters.
    final reason = await api.get<List<OwnerPaymentReason>>(_reasons,
      queryParameters: {..._reasonQuery(draft.kind), 'id': 'eq.${draft.reason.id}'},
      fromJsonList: (rows) => rows.cast<Map<String, dynamic>>().map(_reason).toList());
    if (!reason.toEither().fold((_) => false, (rows) => rows.length == 1 && rows.single == draft.reason)) {
      return const Left(ValidationFailure(messageKey: ErpErrorKeys.reasonMismatch));
    }
    if (!canContinue()) return const Left(PermissionFailure());
    final account = await api.get<List<OwnerBankAccount>>(_accounts,
      queryParameters: {..._accountQuery(draft.branchId), 'id': 'eq.${draft.account.id}'},
      fromJsonList: (rows) => rows.cast<Map<String, dynamic>>().map(_account).toList());
    if (!account.toEither().fold((_) => false, (rows) => rows.length == 1 && rows.single == draft.account)) {
      return const Left(ValidationFailure());
    }
    if (!canContinue()) return const Left(PermissionFailure());
    final inserted = await api.post<int>(_payments, data: header(draft),
      options: Options(headers: {'Prefer': 'return=representation'}),
      fromJsonList: (rows) => PostgrestValue.single(rows, (row) => row['id'] as int, what: 'owner payment'));
    if (inserted case ApiFailure<int>(:final exception)) {
      return Left(_uncertain(exception)
        ? const OwnerPaymentPending(message: ErrorKeys.timeout)
        : ExceptionMapper.map(exception));
    }
    final id = (inserted as ApiSuccess<int>).data;
    if (!canContinue()) return Left(OwnerPaymentPending(id: id, message: ErrorKeys.permission));
    final insertedLine = await api.post<Unit>(_lines, data: line(id, draft),
      options: Options(headers: {'Prefer': 'return=minimal'}), fromJson: (_) => unit);
    if (insertedLine case ApiFailure<Unit>(:final exception)) {
      await _status(id);
      // Header is durable; do not retry an insert from this operation.
      return Left(OwnerPaymentPending(id: id, message: ExceptionMapper.map(exception).messageKey));
    }
    final before = await _status(id);
    if (before.fold((_) => false, (status) => status == 'DRAFT') == false) {
      return Left(OwnerPaymentPending(id: id, message: ErrorKeys.conflict));
    }
    if (!canContinue()) return Left(OwnerPaymentPending(id: id, message: ErrorKeys.permission));
    final posted = await api.post<Map<String, dynamic>>(
      const AppEndpoint('/rest/v1/rpc/post_payment'), data: {'p_payment_id': id}, fromJson: (row) => row);
    if (posted case ApiFailure<Map<String, dynamic>>(:final exception)) {
      final status = await _status(id);
      if (status.fold((_) => false, (value) => value == 'POSTED')) return Right(id);
      return Left(OwnerPaymentPending(id: id, message: ExceptionMapper.map(exception).messageKey));
    }
    return Right(id);
  }

  @override
  Future<Either<Failure, Unit>> reverse(int paymentId, String reason, {required bool Function() canContinue}) async {
    if (!canContinue()) return const Left(PermissionFailure());
    if (reason.trim().isEmpty) return const Left(ValidationFailure());
    final before = await _status(paymentId);
    if (!before.fold((_) => false, (status) => status == 'POSTED')) {
      return const Left(ValidationFailure());
    }
    if (!canContinue()) return const Left(PermissionFailure());
    final result = await api.post<Map<String, dynamic>>(
      const AppEndpoint('/rest/v1/rpc/reverse_payment'),
      data: {'p_payment_id': paymentId, 'p_reason': reason.trim()}, fromJson: (row) => row);
    if (result case ApiFailure<Map<String, dynamic>>(:final exception)) {
      final after = await _status(paymentId);
      if (after.fold((_) => false, (status) => status == 'REVERSED')) return const Right(unit);
      return Left(OwnerPaymentPending(id: paymentId, message: ExceptionMapper.map(exception).messageKey));
    }
    return const Right(unit);
  }
}
