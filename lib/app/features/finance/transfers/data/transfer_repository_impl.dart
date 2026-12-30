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
import 'package:accounting_software/app/features/finance/transfers/data/transfer_mapping.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_draft.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_failure.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_repository.dart';

class TransferRepositoryImpl implements TransferRepository {
  const TransferRepositoryImpl(this.api);
  final IApiClient api;

  static const endpoint = AppEndpoint('/rest/v1/money_transfers');

  @override
  Future<Either<Failure, PaginatedResult<MoneyTransfer>>> list(TransferQuery query) async =>
      (await api.getPaginated(
        endpoint,
        fromJson: TransferMapping.decode,
        queryParameters: TransferMapping.listParameters(query),
        parser: PaginatedParserPresets.supabase,
        page: query.page,
        limit: query.pageSize,
      )).toEither();

  Future<Either<Failure, List<MoneyTransfer>>> _lookup(Map<String, Object?> where) async =>
      (await api.get<List<MoneyTransfer>>(
        endpoint,
        queryParameters: {'select': TransferMapping.fields, ...where},
        fromJsonList: (rows) => [
          for (final row in rows) TransferMapping.decode(row as Map<String, dynamic>),
        ],
      )).toEither();

  @override
  Future<Either<Failure, MoneyTransfer>> detail(int id) async =>
      (await _lookup({'id': 'eq.$id'})).fold(
        Left.new,
        (rows) => rows.length == 1
            ? Right(rows.single)
            : const Left(NotFoundFailure()),
      );

  @override
  Future<Either<Failure, MoneyTransfer?>> reversal(int originalId) async =>
      (await _lookup({'reversal_of_id': 'eq.$originalId'})).fold(
        Left.new,
        (rows) => rows.length <= 1
            ? Right(rows.firstOrNull)
            : const Left(UnexpectedFailure()),
      );

  @override
  Future<Either<Failure, PaginatedResult<TransferAccount>>> accounts(
    String search, int page, {
    bool activeOnly = true,
    bool readBalances = false,
  }) async {
    final term = PostgrestValue.escapeLike(search.trim());
    final response = await api.getPaginated(
      const AppEndpoint('/rest/v1/financial_accounts'),
      fromJson: TransferMapping.decodeAccount,
      queryParameters: {
        'select': TransferMapping.accountFields,
        'order': 'name.asc,id.asc',
        if (activeOnly) 'is_active': 'eq.true',
        if (term.isNotEmpty) 'name': 'ilike."*$term*"',
      },
      parser: PaginatedParserPresets.supabase,
      page: page,
      limit: 25,
    );
    final rows = response.toEither();
    if (!readBalances) return rows;
    return rows.fold((failure) async => Left(failure), (result) async {
      if (result.items.isEmpty) return Right(result);
      final ids = result.items.map((account) => account.id).join(',');
      final balances = await api.get<Map<int, Object?>>(
        const AppEndpoint('/rest/v1/v_financial_account_balances'),
        queryParameters: {
          'select': 'financial_account_id,balance',
          'financial_account_id': 'in.($ids)',
        },
        fromJsonList: (rows) => {
          for (final row in rows.cast<Map<String, dynamic>>())
            row['financial_account_id'] as int: row['balance'],
        },
      );
      // Keep accounts discoverable if separate RLS blocks balance retrieval.
      return balances.toEither().fold(
        (_) => Right(result),
        (values) => Right(result.copyWith(items: [
          for (final account in result.items)
            TransferMapping.withBalance(account, values[account.id]),
        ])),
      );
    });
  }

  static bool _ambiguous(ApiException exception) => switch (exception.type) {
    ApiExceptionType.timeout || ApiExceptionType.cancelled ||
    ApiExceptionType.serverError || ApiExceptionType.unknown => true,
    _ => false,
  };

  @override
  Future<Either<Failure, MoneyTransfer>> saveDraft(
    TransferDraft draft, {MoneyTransfer? original}
  ) async {
    if (!draft.isValid || (original != null && original.status != TransferStatus.draft)) {
      return const Left(ValidationFailure(messageKey: ErpErrorKeys.invalidState));
    }
    final options = Options(headers: {'Prefer': 'return=representation'});
    List<MoneyTransfer> parse(List<dynamic> rows) => [
      for (final row in rows) TransferMapping.decode(row as Map<String, dynamic>),
    ];
    final body = TransferMapping.draftBody(draft, create: original == null);
    final response = original == null
        ? await api.post<List<MoneyTransfer>>(
            endpoint, data: body, options: options,
            queryParameters: {'select': TransferMapping.fields},
            fromJsonList: parse,
          )
        : await api.patch<List<MoneyTransfer>>(
            endpoint, data: body, options: options,
            queryParameters: {
              'select': TransferMapping.fields,
              'id': 'eq.${original.id}',
              'status': 'eq.DRAFT',
              'updated_at': 'eq.${original.updatedAt}',
            },
            fromJsonList: parse,
          );
    if (response case ApiFailure<List<MoneyTransfer>>(:final exception)) {
      if (exception is ApiException && _ambiguous(exception)) {
        // Unknown id cannot be recovered by guessing from date and amounts.
        if (original != null) await detail(original.id);
        return Left(TransferWritePending(original?.id));
      }
      return Left(ExceptionMapper.map(exception));
    }
    return response.toEither().fold(
      Left.new,
      (rows) => rows.length == 1
          ? Right(rows.single)
          : const Left(ValidationFailure(messageKey: ErpErrorKeys.docBadTransition)),
    );
  }

  @override
  Future<Either<Failure, TransferPostReceipt>> post(int id, {required bool Function() canContinue}) async {
    if (!canContinue()) return const Left(PermissionFailure());
    // Re-read before any posting attempt, including a retry after lost reply.
    final before = await detail(id);
    return before.fold((failure) async => Left(failure), (transfer) async {
      if (transfer.status != TransferStatus.draft) {
        return const Left(ValidationFailure(messageKey: ErpErrorKeys.docBadTransition));
      }
      if (!canContinue()) return const Left(PermissionFailure());
      final response = await api.post<TransferPostReceipt>(
        const AppEndpoint('/rest/v1/rpc/post_money_transfer'),
        data: {'p_transfer_id': id},
        fromJson: (json) => TransferPostReceipt(
          id: json['transfer_id'] as int,
          fxDifferenceBase: Decimal.tryParse(json['fx_difference_base'].toString()),
          journalId: json['journal_id'] as int?,
        ),
      );
      if (response case ApiFailure<TransferPostReceipt>(:final exception)) {
        if (exception is ApiException && _ambiguous(exception)) {
          final after = await detail(id);
          return after.fold(
            (_) => Left(TransferWritePending(id)),
            (row) => row.status == TransferStatus.posted
                ? Right(TransferPostReceipt(id: id, reconciled: true))
                : Left(TransferWritePending(id)),
          );
        }
        return Left(ExceptionMapper.map(exception));
      }
      return response.toEither();
    });
  }

  @override
  Future<Either<Failure, int>> reverse(
    int id,
    String reason, {
    required bool Function() canContinue,
  }) async {
    if (!canContinue()) return const Left(PermissionFailure());
    final before = await detail(id);
    return before.fold((failure) async => Left(failure), (transfer) async {
      if (!canContinue()) return const Left(PermissionFailure());
      if (transfer.status != TransferStatus.posted ||
          transfer.reversalOfId != null) {
        return const Left(
          ValidationFailure(messageKey: ErpErrorKeys.docBadTransition),
        );
      }
      final response = await api.post<int>(
        const AppEndpoint('/rest/v1/rpc/reverse_money_transfer'),
        data: {'p_transfer_id': id, 'p_reason': reason.trim()},
        fromJson: (json) => json['reversal_transfer_id'] as int,
      );
      if (response case ApiFailure<int>(:final exception)) {
        if (exception is ApiException &&
            (_ambiguous(exception) ||
                exception.type == ApiExceptionType.noInternet)) {
          if (!canContinue()) return Left(TransferWritePending(id));
          final after = await reversal(id);
          final row = after.fold((_) => null, (value) => value);
          return row == null ? Left(TransferWritePending(id)) : Right(row.id);
        }
        return Left(ExceptionMapper.map(exception));
      }
      return response.toEither();
    });
  }
}
