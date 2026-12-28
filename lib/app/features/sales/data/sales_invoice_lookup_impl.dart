import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/sales/domain/sales_invoice_lookup.dart';
import 'package:accounting_software/app/features/sales/domain/sales_repository.dart';

final class SalesInvoiceLookupImpl implements SalesInvoiceLookup {
  const SalesInvoiceLookupImpl(this._client, this._sales);

  final IApiClient _client;
  final SalesRepository _sales;

  @override
  Future<Either<Failure, int>> find(
    String number, {
    required int branchId,
    int? sessionId,
  }) async {
    if (number.isEmpty ||
        number.trim() != number ||
        RegExp(r'[^\x20-\x7E]').hasMatch(number) ||
        branchId <= 0 ||
        (sessionId != null && sessionId <= 0)) {
      return const Left(ValidationFailure());
    }

    // Equality is handled by PostgREST under branch RLS, not by the paged,
    // substring-based history search. Only the matching ID/scope is read.
    final result = (await _client.get<List<Map<String, dynamic>>>(
      AppEndpoint('/rest/v1/sales'),
      queryParameters: {
        'select': 'id,invoice_number,branch_id,pos_session_id,doc_status',
        'invoice_number': 'eq.$number',
        'branch_id': 'eq.$branchId',
        if (sessionId != null) 'pos_session_id': 'eq.$sessionId',
        'doc_status': 'eq.POSTED',
        'limit': 2,
      },
      fromJsonList: (rows) => rows
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList(growable: false),
    )).toEither();

    return result.fold<Future<Either<Failure, int>>>(
      (failure) async => Left(failure),
      (rows) async {
        if (rows.isEmpty) return const Left(NotFoundFailure());
        if (rows.length != 1) return const Left(ValidationFailure());
        final row = rows.single;
        final id = row['id'];
        if (id is! int ||
            id <= 0 ||
            row['invoice_number'] != number ||
            row['branch_id'] != branchId ||
            row['doc_status'] != 'POSTED' ||
            (sessionId != null && row['pos_session_id'] != sessionId)) {
          return const Left(NotFoundFailure());
        }

        // The existing history-document RPC additionally requires sales.view
        // and enforces the history/blind-count visibility contract.
        final document = await _sales.document(id, returns: false);
        return document.fold(
          Left.new,
          (value) => value.row.id == id &&
                  value.row.invoiceNumber == number &&
                  value.row.branchId == branchId &&
                  (sessionId == null || value.row.sessionId == sessionId)
              ? Right(id)
              : const Left(NotFoundFailure()),
        );
      },
    );
  }
}
