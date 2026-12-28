import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/parties/data/parties_remote.dart';
import 'package:accounting_software/app/features/parties/data/party_mapping.dart';
import 'package:accounting_software/app/features/parties/data/party_queries.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_failure.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_repository.dart';

import 'package:accounting_software/app/features/parties/owners/domain/owner_movement.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';

class OwnerRepositoryImpl implements OwnerRepository {
  const OwnerRepositoryImpl(this.api);
  final IApiClient api;

  static const endpoint = AppEndpoint('/rest/v1/owners');
  static const fields =
      'id,party_id,ownership_percentage,is_active,updated_at,'
      'party:parties(${PartyQueries.partyFields})';

  static Owner decode(Map<String, dynamic> json) {
    final party = json['party'];
    return Owner(
      id: json['id'] as int,
      draft: OwnerDraft(
        partyId: json['party_id'] as int,
        percentage: json['ownership_percentage'] == null
            ? null
            : Decimal.parse(json['ownership_percentage'].toString()),
        active: json['is_active'] as bool,
      ),
      updatedAt: json['updated_at'] as String,
      party: party is Map<String, dynamic> ? PartyMapping.party(party) : null,
    );
  }

  static Map<String, Object?> listParameters(OwnerQuery query) {
    final term = PostgrestValue.escapeLike(query.search.trim());
    final field = query.sort == OwnerSort.name
        ? 'party(name)'
        : 'ownership_percentage';
    final direction = query.ascending ? 'asc' : 'desc';
    return {
      'select': fields + (term.isEmpty ? '' : ',party_match:parties()'),
      'order': '$field.$direction.nullslast,id.asc',
      if (term.isNotEmpty) ...{
        'party_match.or': '(name.ilike."*$term*",phone.ilike."*$term*")',
        'party_match': 'not.is.null',
      },
      if (query.active != null) 'is_active': 'eq.${query.active}',
    };
  }

  @override
  Future<Either<Failure, Decimal?>> activeShare() async =>
      (await api.post<Decimal?>(const AppEndpoint('/rest/v1/rpc/owner_active_share'),
        data: const <String, dynamic>{}, fromJson: (row) =>
          row['missing_count'] == 0 && row['total_percentage'] != null
            ? Decimal.parse(row['total_percentage'].toString()) : null,
      )).toEither();

  @override
  Future<Either<Failure, PaginatedResult<OwnerMovement>>> movements(int partyId, int page, int pageSize) async =>
      (await api.getPaginated(const AppEndpoint('/rest/v1/payments'),
        queryParameters: {
          'select': 'id,branch_id,payment_date,payment_type,status,reason:payment_reasons(name),payment_lines(amount,currency_id,account:financial_accounts(name),currency:currencies(code,decimal_places))',
          'party_id': 'eq.$partyId',
          'payment_type': 'in.(OWNER_WITHDRAWAL,OWNER_CONTRIBUTION)',
          'order': 'payment_date.desc,id.desc',
        },
        page: page, limit: pageSize, parser: PaginatedParserPresets.supabase,
        fromJson: (row) => OwnerMovement(
          id: row['id'] as int, branchId: row['branch_id'] as int, date: DateTime.parse(row['payment_date'] as String),
          kind: OwnerMovementKind.values.firstWhere((kind) => kind.code == row['payment_type']),
          status: row['status'] as String,
          reason: (row['reason'] as Map<String, dynamic>?)?['name'] as String?,
          lines: [
            for (final line in (row['payment_lines'] as List).cast<Map<String, dynamic>>())
              OwnerMovementLine(
                Money.fromRaw(line['amount'], line['currency_id'] as int),
                (line['account'] as Map<String, dynamic>?)?['name'] as String?,
                (line['currency'] as Map<String, dynamic>?)?['code'] as String?,
                (line['currency'] as Map<String, dynamic>?)?['decimal_places'] as int?,
              ),
          ],
        ),
      )).toEither();

  @override
  Future<Either<Failure, PaginatedResult<Owner>>> list(OwnerQuery query) async =>
      (await api.getPaginated(
        endpoint,
        fromJson: decode,
        queryParameters: listParameters(query),
        parser: PaginatedParserPresets.supabase,
        page: query.page,
        limit: query.pageSize,
      )).toEither();

  Future<Either<Failure, List<Owner>>> _lookup(
    Map<String, Object?> where,
  ) async => (await api.get<List<Owner>>(
    endpoint,
    queryParameters: {'select': fields, ...where},
    fromJsonList: (rows) => [
      for (final row in rows) decode(row as Map<String, dynamic>),
    ],
  )).toEither();

  @override
  Future<Either<Failure, Owner>> detail(int id) async =>
      (await _lookup({'id': 'eq.$id'})).fold(
        Left.new,
        (rows) => rows.length == 1
            ? Right(rows.single)
            : const Left(NotFoundFailure()),
      );

  @override
  Future<Either<Failure, Owner?>> byParty(int partyId) async =>
      (await _lookup({'party_id': 'eq.$partyId'})).fold(
        Left.new,
        (rows) => rows.length <= 1
            ? Right(rows.firstOrNull)
            : const Left(UnexpectedFailure()),
      );

  @override
  Future<Either<Failure, PaginatedResult<PartyIdentity>>> parties(
    String search,
    int page,
  ) async => (await PartiesRemote(api).parties(search, page)).toEither();

  static Map<String, Object?> body(OwnerDraft draft, {required bool create}) => {
    if (create) 'party_id': draft.partyId,
    'ownership_percentage': draft.percentage?.toString(),
    'is_active': draft.active,
  };

  static bool _uncertain(ApiException e) =>
      e.type == ApiExceptionType.timeout ||
      e.type == ApiExceptionType.serverError ||
      e.type == ApiExceptionType.cancelled ||
      e.type == ApiExceptionType.unknown;

  @override
  Future<Either<Failure, Owner>> create(OwnerDraft draft, {required bool Function() canContinue}) async {
    if (!canContinue()) return const Left(PermissionFailure());
    if (!draft.isValid) return const Left(ValidationFailure());
    final existing = await byParty(draft.partyId);
    final check = existing.fold<Failure?>(
      (failure) => failure,
      (owner) => owner == null ? null : const OwnerAlreadyExists(),
    );
    if (check != null) return Left(check);
    if (!canContinue()) return const Left(PermissionFailure());
    final result = await api.post<Owner>(
      endpoint,
      data: body(draft, create: true),
      queryParameters: {'select': fields},
      options: Options(headers: {'Prefer': 'return=representation'}),
      fromJsonList: (rows) => PostgrestValue.single(rows, decode, what: 'owner'),
    );
    if (result case ApiFailure<Owner>(:final exception)) {
      if (exception is ApiException && exception.errorCode == '23505') {
        return const Left(OwnerAlreadyExists());
      }
      if (exception is ApiException && _uncertain(exception)) {
        // Unique party_id prevents duplicate owner rows. Re-read before any
        // subsequent attempt; a matching state is not proof of our response.
        await byParty(draft.partyId);
        return const Left(OwnerWritePending());
      }
      return Left(ExceptionMapper.map(exception));
    }
    return result.toEither();
  }

  @override
  Future<Either<Failure, Owner>> update(Owner original, OwnerDraft draft, {required bool Function() canContinue}) async {
    if (!canContinue()) return const Left(PermissionFailure());
    if (!draft.isValid || draft.partyId != original.draft.partyId) {
      return const Left(ValidationFailure());
    }
    final result = await api.patch<List<Owner>>(
      endpoint,
      data: body(draft, create: false),
      queryParameters: {
        'select': fields,
        'id': 'eq.${original.id}',
        'updated_at': 'eq.${original.updatedAt}',
      },
      options: Options(headers: {'Prefer': 'return=representation'}),
      fromJsonList: (rows) => [
        for (final row in rows) decode(row as Map<String, dynamic>),
      ],
    );
    if (result case ApiFailure<List<Owner>>(:final exception)) {
      if (exception is ApiException && _uncertain(exception)) {
        await detail(original.id);
        return const Left(OwnerWritePending());
      }
      return Left(ExceptionMapper.map(exception));
    }
    return result.toEither().fold(
      Left.new,
      (rows) => rows.length == 1
          ? Right(rows.single)
          : const Left(ValidationFailure(
              messageKey: ErpErrorKeys.partyVersionConflict,
            )),
    );
  }
}
