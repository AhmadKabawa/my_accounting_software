import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/storage/pending_write.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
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

class TransferRepositoryImpl implements TransferRepository, TransferCancellation, TransferRecovery {
  const TransferRepositoryImpl(this.api, {this.writes});
  final PendingWrites? writes;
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
  Future<Either<Failure, TransferDraft?>> pendingTransfer() async {
    try {
      final stored = await writes?.read('transfer');
      if (stored == null) return const Right(null);
      final body = stored['body'] as Map<String, dynamic>;
      final from = body['p_from_account_id'] as int;
      final to = body['p_to_account_id'] as int;
      final result = await api.get<List<TransferAccount>>(
        const AppEndpoint('/rest/v1/financial_accounts'),
        queryParameters: {'select': TransferMapping.accountFields, 'id': 'in.($from,$to)'},
        fromJsonList: (rows) => rows.cast<Map<String, dynamic>>().map(TransferMapping.decodeAccount).toList(),
      );
      return result.toEither().fold(Left.new, (accounts) {
        final source = accounts.where((a) => a.id == from).firstOrNull;
        final destination = accounts.where((a) => a.id == to).firstOrNull;
        if (source == null || destination == null) return const Left(PermissionFailure());
        return Right(TransferDraft(
          fromAccount: source, toAccount: destination,
          sent: Money.parse(body['p_from_amount'] as String, source.currencyId),
          received: Money.parse(body['p_to_amount'] as String, destination.currencyId),
          date: DateTime.parse(body['p_transfer_date'] as String).toLocal(),
          partyId: body['p_related_party_id'] as int?, notes: body['p_notes'] as String?,
        ));
      });
    } on AppException catch (error) {
      return Left(ExceptionMapper.map(error));
    }
  }

  Future<Either<Failure, MoneyTransfer>> _create(Map<String, Object?> fields) async {
    final ledger = writes;
    if (ledger == null) return const Left(TransferWritePending(null));
    final body = <String, dynamic>{
      for (final entry in fields.entries)
        if (entry.key != 'status' && entry.key != 'exchange_rate')
          'p_${entry.key}': entry.value,
    };
    try {
      return await ledger.run<Either<Failure, MoneyTransfer>>('transfer', body, (op) async {
        Map<String, dynamic>? receipt;
        if (op.resuming) {
          receipt = (await api.post<Map<String, dynamic>?>(
            const AppEndpoint('/rest/v1/rpc/get_money_transfer_draft_receipt'),
            data: {'p_request_id': op.id},
          )).when(success: (row) => row, failure: (e) => throw e);
          op.ensureCurrent();
        }
        if (receipt == null && !op.matches(body)) throw const TransferWritePending(null);
        final Map<String, dynamic> row = receipt ?? (await api.post<Map<String, dynamic>>(
          const AppEndpoint('/rest/v1/rpc/save_money_transfer_draft'),
          data: {...op.body, 'p_request_id': op.id}, fromJson: (row) => row,
        )).when<Map<String, dynamic>>(success: (row) => row, failure: (e) => throw e);
        op.ensureCurrent();
        final id = row['transfer_id'] as int;
        final result = await detail(id);
        if (result.isLeft()) throw TransferWritePending(id);
        // Recovered transfers require review, never post as a new form.
        if (op.resuming || row['status'] != 'DRAFT') return Left(TransferWritePending(id));
        return result;
      });
    } on TransferWritePending catch (pending) {
      return Left(pending);
    } on AppException catch (e) {
      return Left(e is ApiException && _ambiguous(e)
          ? const TransferWritePending(null) : ExceptionMapper.map(e));
    }
  }

  @override
  Future<Either<Failure, int>> cancelDraft(MoneyTransfer draft) async {
    final ledger = writes;
    if (draft.uuid == null || draft.status != TransferStatus.draft || ledger == null) {
      return const Left(ValidationFailure());
    }
    final body = <String, dynamic>{
      'p_transfer_id': draft.id, 'p_transfer_uuid': draft.uuid,
      'p_expected_updated_at': draft.updatedAt,
    };
    try {
      final id = await ledger.run('cancel.${draft.uuid}.${draft.updatedAt}', body, (op) async {
        final result = await api.post<int>(
          const AppEndpoint('/rest/v1/rpc/cancel_money_transfer_draft'),
          data: {...op.body, 'p_request_id': op.id},
          fromJson: (row) {
            if (row['transfer_id'] != draft.id || row['status'] != 'CANCELLED') {
              throw const FormatException();
            }
            return draft.id;
          },
        );
        return result.when(success: (id) => id, failure: (e) => throw e);
      });
      return Right(id);
    } on AppException catch (e) {
      return Left(ExceptionMapper.map(e));
    }
  }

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
    if (original == null) return _create(body);
    final response = await api.patch<List<MoneyTransfer>>(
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
        await detail(original.id);
        return Left(TransferWritePending(original.id));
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
