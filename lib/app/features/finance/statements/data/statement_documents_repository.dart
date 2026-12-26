import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../domain/statement_documents.dart';

/// ERP22 has translated text. Retain only validated monetary details, not raw
/// backend error messages, so the UI can render the amounts explicitly.
class AdvanceApplicationFailure extends Failure {
  const AdvanceApplicationFailure({
    required this.available,
    required this.requested,
    required super.messageKey,
  });

  final Money available, requested;

  @override
  List<Object?> get props => [...super.props, available, requested];
}

class StatementDocumentsRepository {
  const StatementDocumentsRepository(this.api);
  final IApiClient api;

  Future<Either<Failure, List<StatementOpenDocument>>> openDocuments(
    int party,
    int currency, {
    CancelToken? cancelToken,
  }) async {
    final documents = <StatementOpenDocument>[];
    for (var page = 1; ; page++) {
      final response = await api.getPaginated<StatementOpenDocument>(
        const AppEndpoint('/rest/v1/v_open_documents'),
        fromJson: (row) => StatementOpenDocument(
          id: row['doc_id'] as int,
          kind: row['doc_type'] as String,
          partyId: row['party_id'] as int,
          branchId: row['branch_id'] as int,
          number: row['doc_number'] as String? ?? '',
          remaining: Money.fromRaw(row['remaining_amount'], currency),
          overdueDays: row['days_overdue'] as int? ?? 0,
          due: DateTime.tryParse(row['due_date']?.toString() ?? ''),
        ),
        queryParameters: {
          'select':
              'doc_id,doc_type,party_id,branch_id,doc_number,'
              'remaining_amount:remaining_amount::text,days_overdue,due_date',
          'party_id': 'eq.$party',
          'currency_id': 'eq.$currency',
          'remaining_amount': 'gt.0',
          'order': 'doc_type.asc,doc_id.asc',
        },
        parser: PaginatedParserPresets.supabase,
        page: page,
        limit: 100,
        cancelToken: cancelToken,
      );
      final result = response.toEither();
      if (result.isLeft()) return result.map((_) => documents);
      final data = result.fold((_) => null, (page) => page)!;
      documents.addAll(data.items);
      if (!data.hasNextPage && (data.totalIsExact || data.items.length < 100)) {
        return Right(List.unmodifiable(documents));
      }
    }
  }

  Future<Either<Failure, List<StatementAdvance>>> advances(
    int party,
    int currency, {
    CancelToken? cancelToken,
  }) async {
    final advances = <StatementAdvance>[];
    for (var page = 1; ; page++) {
      final result = await api.postPaginated<StatementAdvance>(
        const AppEndpoint('/rest/v1/rpc/list_party_advances'),
        data: {'p_party_id': party, 'p_currency_id': currency},
        queryParameters: {
          'select':
              'advance_allocation_id,payment_id,payment_number,'
              'payment_date,original_amount:original_amount::text,'
              'applied_amount:applied_amount::text,remaining_amount:remaining_amount::text',
          'order': 'payment_date.asc,advance_allocation_id.asc',
          'limit': 100,
          'offset': (page - 1) * 100,
        },
        fromJson: (row) => StatementAdvance(
          id: row['advance_allocation_id'] as int,
          paymentId: row['payment_id'] as int,
          date: DateTime.parse(row['payment_date'] as String).toLocal(),
          number: row['payment_number'] as String?,
          original: Money.fromRaw(row['original_amount'], currency),
          applied: Money.fromRaw(row['applied_amount'], currency),
          remaining: Money.fromRaw(row['remaining_amount'], currency),
        ),
        parser: PaginatedParserPresets.supabase,
        cancelToken: cancelToken,
      );
      final either = result.toEither();
      if (either.isLeft()) return either.map((_) => advances);
      final items = either.fold((_) => <StatementAdvance>[], (r) => r.items);
      advances.addAll(items);
      if (items.length < 100) return Right(List.unmodifiable(advances));
    }
  }

  Future<Either<Failure, int>> apply(
    StatementAdvanceApplication draft,
    Set<int> operableBranches,
  ) async {
    if (!draft.isValid(operableBranches))
      return const Left(ValidationFailure());
    final date = draft.date.toIso8601String().split('T').first;
    final result = await api.post<int>(
      const AppEndpoint('/rest/v1/rpc/apply_advance'),
      data: {
        'p_party_id': draft.partyId,
        'p_currency_id': draft.currencyId,
        'p_date': date,
        'p_allocations': [
          for (final allocation in draft.allocations)
            {
              (allocation.document.kind == 'SALE'
                      ? 'sale_id'
                      : 'purchase_invoice_id'):
                  allocation.document.id,
              'amount': allocation.amount.toPlainString(),
            },
        ],
      },
      fromJson: (row) => row['payment_id'] as int,
    );
    if (result case ApiFailure<int>(:final exception)) {
      if (exception is ApiException && exception.errorCode == 'ERP22') {
        final details = exception.details ?? '';
        Money? read(String field) {
          final match = RegExp(
            '(?:^|[;,\\s])$field\\s*[=:]\\s*'
            '([0-9]+(?:\\.[0-9]+)?)(?=\$|[;,\\s])',
          ).firstMatch(details);
          return match == null
              ? null
              : Money.parse(match.group(1)!, draft.currencyId);
        }

        final available = read('available');
        final requested = read('requested');
        if (available != null && requested != null) {
          return Left(
            AdvanceApplicationFailure(
              available: available,
              requested: requested,
              messageKey: ErpErrorKeys.fromCode('ERP22'),
            ),
          );
        }
      }
    }
    return result.toEither();
  }
}
