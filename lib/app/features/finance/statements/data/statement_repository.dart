import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/shared/data/finance_keyset_reader.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../domain/party_statement.dart';

class StatementRepository {
  const StatementRepository(this.api);
  final IApiClient api;

  Future<Either<Failure, StatementParty>> party(
    int id, {
    CancelToken? cancelToken,
  }) async {
    final result = await api.get<List<StatementParty>>(
      const AppEndpoint('/rest/v1/parties'),
      queryParameters: {
        'select':
            'id,name,phone,customer:customers(is_active),'
            'supplier:suppliers(is_active),employee:employees(is_active)',
        'id': 'eq.$id',
      },
      cancelToken: cancelToken,
      fromJsonList: (rows) => rows.map((raw) {
        final row = raw as Map<String, dynamic>;
        bool active(Object? role) => switch (role) {
          Map data => data['is_active'] == true,
          [final Map data] => data['is_active'] == true,
          _ => false,
        };
        return StatementParty(
          id: row['id'] as int,
          name: row['name'] as String,
          phone: row['phone'] as String?,
          customer: active(row['customer']),
          supplier: active(row['supplier']),
          employee: active(row['employee']),
        );
      }).toList(),
    );
    return result.toEither().flatMap(
      (rows) =>
          rows.length == 1 ? Right(rows.single) : const Left(NotFoundFailure()),
    );
  }

  Future<Either<Failure, List<StatementCurrency>>> currencies(
    int partyId, {
    CancelToken? cancelToken,
  }) =>
      readFinanceKeyset(
        api,
        const AppEndpoint('/rest/v1/v_party_balances'),
        parameters: {
          'select': 'currency_id,currency_code',
          'party_id': 'eq.$partyId',
        },
        decode: (row) => (
          id: row['currency_id'] as int,
          code: row['currency_code'] as String,
        ),
        id: (row) => row.id,
        idColumn: 'currency_id',
        cancelToken: cancelToken,
      ).then((result) async {
        final error = result.fold((failure) => failure, (_) => null);
        if (error != null) return Left(error);
        final ids = result.fold(
          (_) => <int>[],
          (rows) => rows.map((r) => r.id).toList(),
        );
        if (ids.isEmpty) return const Right([]);
        return readFinanceKeyset(
          api,
          const AppEndpoint('/rest/v1/currencies'),
          parameters: {
            'select': 'id,code,decimal_places',
            'id': 'in.(${ids.join(',')})',
          },
          decode: (row) => StatementCurrency(
            row['id'] as int,
            row['code'] as String,
            row['decimal_places'] as int,
          ),
          id: (row) => row.id,
          cancelToken: cancelToken,
        );
      });

  static StatementTotals decodeStatement(Map<String, dynamic> row) {
    final currency = row['currency_id'] as int;
    Money amount(String key) => Money.fromRaw(row[key], currency);
    return StatementTotals(
      opening: amount('opening'),
      debit: amount('total_debit'),
      credit: amount('total_credit'),
      closing: amount('closing'),
      movements: List.unmodifiable([
        for (final movement
            in (row['movements'] as List).cast<Map<String, dynamic>>())
          StatementMovement(
            LedgerEntry(
              id: movement['id'] as int,
              date: DateTime.parse(movement['entry_date'] as String).toLocal(),
              type: movement['entry_type'] as String,
              debit: Money.fromRaw(movement['debit'], currency),
              credit: Money.fromRaw(movement['credit'], currency),
              sourceType: movement['source_type'] as String?,
              sourceId: movement['source_id'] as int?,
            ),
            Money.fromRaw(movement['running'], currency),
          ),
      ]),
    );
  }

  Future<Either<Failure, StatementTotals>> statement(
    int partyId,
    int currencyId,
    StatementPeriod period, {
    CancelToken? cancelToken,
  }) async {
    final result = await api.post<StatementTotals>(
      const AppEndpoint('/rest/v1/rpc/party_statement'),
      data: {
        'p_party_id': partyId,
        'p_currency_id': currencyId,
        'p_from': period.start.toUtc().toIso8601String(),
        'p_until': period.until.toUtc().toIso8601String(),
      },
      fromJson: decodeStatement,
      cancelToken: cancelToken,
    );
    return result.toEither().fold((failure) async => Left(failure), (
      totals,
    ) async {
      if (totals.opening.currencyId != currencyId) {
        return const Left(UnexpectedFailure());
      }
      final numbers = await _documentNumbers(
        totals.movements.map((row) => row.entry),
        cancelToken,
      );
      return numbers.map(
        (values) => StatementTotals(
          opening: totals.opening,
          debit: totals.debit,
          credit: totals.credit,
          closing: totals.closing,
          movements: List.unmodifiable([
            for (final row in totals.movements)
              StatementMovement(
                row.entry.withDocument(
                  values[(row.entry.sourceType, row.entry.sourceId)],
                ),
                row.running,
              ),
          ]),
        ),
      );
    });
  }

  static const sources = <String, (String, String)>{
    'SALE': ('sales', 'invoice_number'),
    'SALES_RETURN': ('sales_returns', 'return_number'),
    'PURCHASE': ('purchase_invoices', 'invoice_number'),
    'PURCHASE_RETURN': ('purchase_returns', 'return_number'),
    'PAYMENT': ('payments', 'reference_number'),
    'BALANCE_ADJUSTMENT': ('balance_adjustments', 'adjustment_number'),
  };

  Future<Either<Failure, Map<(String?, int?), String>>> _documentNumbers(
    Iterable<LedgerEntry> entries,
    CancelToken? cancelToken,
  ) async {
    final numbers = <(String?, int?), String>{};
    for (final source in sources.entries) {
      final ids = entries
          .where((r) => r.sourceType == source.key)
          .map((r) => r.sourceId)
          .whereType<int>()
          .toSet()
          .toList();
      for (var offset = 0; offset < ids.length; offset += 50) {
        final batch = ids.skip(offset).take(50);
        final page = await api.get<List<Map<String, dynamic>>>(
          AppEndpoint('/rest/v1/${source.value.$1}'),
          queryParameters: {
            'select': 'id,${source.value.$2}',
            'id': 'in.(${batch.join(',')})',
          },
          fromJsonList: (rows) => rows.cast<Map<String, dynamic>>(),
          cancelToken: cancelToken,
        );
        final result = page.toEither();
        final error = result.fold((failure) => failure, (_) => null);
        // A ledger may be readable even if a source document is not.
        if (error is PermissionFailure) continue;
        if (error != null) return Left(error);
        for (final row in result.fold(
          (_) => <Map<String, dynamic>>[],
          (r) => r,
        )) {
          final number = row[source.value.$2] as String?;
          if (number != null) numbers[(source.key, row['id'] as int)] = number;
        }
      }
    }
    return Right(numbers);
  }
}
