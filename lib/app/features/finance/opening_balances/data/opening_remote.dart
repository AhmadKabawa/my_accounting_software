import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'dart:async';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/finance/shared/data/finance_keyset_reader.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../domain/opening_command.dart';
import '../domain/opening_models.dart';
import '../domain/opening_repository.dart';
import 'opening_rpc.dart';

typedef OpeningCostPolicyRequest = Future<ApiResult<String>> Function(
  int? branch,
  bool enabled,
);

class OpeningRemote implements OpeningRepository, OpeningSignoff {
  const OpeningRemote(this.api, {required this.setCostPolicy});

  final IApiClient api;
  final OpeningCostPolicyRequest setCostPolicy;

  Future<void> _write<T>(Future<ApiResult<T>> request) async {
    final result = await request;
    if (result is ApiFailure<T>) {
      final error = result.exception;
      if (error is ApiException && error.details == 'OPENING_NOT_READY')
        throw OpeningNotReady();
    }
    result.toEither().fold((f) => throw f, (_) {});
  }

  @override
  Future<void> approve(int? branch, String snapshot, String evidence) => _write(
    api.post<dynamic>(
      const AppEndpoint('/rest/v1/rpc/approve_opening_readiness'),
      data: {
        'p_branch': branch,
        'p_snapshot': snapshot,
        'p_sellable_costs_reviewed': true,
        'p_accounts_and_parties_reconciled': true,
        'p_zero_balances_approved': true,
        'p_evidence_reference': evidence,
      },
    ),
  );

  @override
  Future<void> policy(int? branch, bool enabled) =>
      _write(setCostPolicy(branch, enabled));

  CancelToken _token(OpeningRead read) {
    final token = CancelToken();
    if (read.cancelled) {
      token.cancel();
    } else {
      unawaited(read.whenCancelled.then((_) => token.cancel()));
    }
    return token;
  }

  @override
  Future<Either<Failure, OpeningReadiness>> readiness(OpeningRead read) async {
    try {
      return (await api.post<OpeningReadiness>(
        const AppEndpoint('/rest/v1/rpc/opening_readiness'),
        data: <String, Object?>{
          if (read.branch != null) 'p_branch': read.branch,
        },
        fromJson: decodeOpeningReadiness,
        cancelToken: _token(read),
      )).toEither();
    } on FormatException {
      return const Left(UnexpectedFailure());
    }
  }

  @override
  Future<Either<Failure, OpeningLookups>> lookups(
    OpeningStep step,
    int? branchId,
    OpeningRead read,
  ) async {
    final token = _token(read);
    final scope = branchId == null
        ? '(branch_id.is.null)'
        : '(branch_id.is.null,branch_id.eq.$branchId)';
    final targets = switch (step) {
      OpeningStep.stock => _options('warehouses', {
        'select': 'id,name,branch_id',
        'is_active': 'eq.true',
        'or': scope,
      }, token),
      OpeningStep.cash => _options('financial_accounts', {
        'select': 'id,name,currency_id,branch_id',
        'is_active': 'eq.true',
        'gl_account_id': 'not.is.null',
        'type': 'in.(CASH,BANK)',
        'or': scope,
      }, token),
      OpeningStep.customers => _parties('customers', token),
      OpeningStep.suppliers => _parties('suppliers', token),
      OpeningStep.readiness => Future.value(
        const Right<Failure, List<OpeningOption>>([]),
      ),
    };
    final currencies = _rows('currencies', {
      'select': 'id,code,decimal_places',
      'is_active': 'eq.true',
    }, token);
    final products = step == OpeningStep.stock
        ? _options('products', {'select': 'id,name'}, token)
        : Future.value(const Right<Failure, List<OpeningOption>>([]));
    final (options, currencyRows, productRows) = await (
      targets,
      currencies,
      products,
    ).wait;
    return options.flatMap(
      (options) => currencyRows.flatMap(
        (rows) => productRows.map(
          (products) => OpeningLookups(options, [
            for (final row in rows)
              OpeningCurrency(
                row['id'] as int,
                row['code'] as String,
                row['decimal_places'] as int,
              ),
          ], products: products),
        ),
      ),
    );
  }

  Future<Either<Failure, List<OpeningOption>>> _parties(
    String role,
    CancelToken token,
  ) => _options('parties', {
    'select': 'id,name,$role!inner(is_active)',
    'is_active': 'eq.true',
    '$role.is_active': 'eq.true',
  }, token);

  Future<Either<Failure, List<OpeningOption>>> _options(
    String table,
    Map<String, dynamic> query,
    CancelToken token,
  ) => readFinanceKeyset(
    api,
    AppEndpoint('/rest/v1/$table'),
    parameters: query,
    cancelToken: token,
    id: (option) => option.id,
    decode: (row) => OpeningOption(
      row['id'] as int,
      row['name'] as String,
      branchId: row['branch_id'] as int?,
      currencyId: row['currency_id'] as int?,
    ),
  );

  Future<Either<Failure, List<Map<String, dynamic>>>> _rows(
    String table,
    Map<String, dynamic> query,
    CancelToken token,
  ) => readFinanceKeyset(
    api,
    AppEndpoint('/rest/v1/$table'),
    parameters: query,
    cancelToken: token,
    decode: (row) => row,
    id: (row) => row['id'] as int,
  );

  @override
  Future<Either<Failure, List<OpeningVariant>>> variants(
    int productId,
    OpeningRead read,
  ) async {
    final rows = await _rows('product_variants', {
      'select':
          'id,sku,variant_name,product_color_id,size_id,color:product_colors(name),size:sizes(name)',
      'product_id': 'eq.$productId',
      'is_active': 'eq.true',
    }, _token(read));
    return rows.map(
      (rows) => [
        for (final row in rows)
          OpeningVariant(
            row['id'] as int,
            (row['variant_name'] as String?)?.trim().isNotEmpty == true
                ? row['variant_name'] as String
                : row['sku'] as String,
            row['product_color_id'] as int?,
            (row['color'] as Map?)?['name'] as String?,
            row['size_id'] as int?,
            (row['size'] as Map?)?['name'] as String?,
          ),
      ],
    );
  }

  @override
  Future<OpeningEvidence> evidence(
    OpeningCommand command,
    OpeningRead read,
  ) async {
    final token = _token(read);
    switch (command) {
      case OpeningStock(:final target, :final lines):
        var found = 0;
        for (final line in lines) {
          if (read.cancelled) return OpeningEvidence.inconclusive;
          if (await _exists('v_stock_movements_costs', {
            'warehouse_id': 'eq.${target.id}',
            'variant_id': 'eq.${line.variant.id}',
            'movement_type': 'eq.OPENING',
          }, token)) {
            found++;
          }
        }
        if (found == 0) return OpeningEvidence.inconclusive;
        return found == lines.length
            ? OpeningEvidence.found
            : OpeningEvidence.partial;
      case OpeningCash(:final target):
        return await _exists('financial_transactions', {
              'financial_account_id': 'eq.${target.id}',
              'transaction_type': 'eq.OPENING',
            }, token)
            ? OpeningEvidence.found
            : OpeningEvidence.inconclusive;
      case OpeningParty(:final target, :final currency, :final kind):
        return await _exists('party_ledger_entries', {
              'party_id': 'eq.${target.id}',
              'currency_id': 'eq.${currency.id}',
              'source_type': 'eq.${kind.code}',
              'entry_type': 'eq.OPENING',
            }, token)
            ? OpeningEvidence.found
            : OpeningEvidence.inconclusive;
    }
  }

  Future<bool> _exists(
    String source,
    Map<String, dynamic> query,
    CancelToken token,
  ) async {
    final result = await api.get<bool>(
      AppEndpoint('/rest/v1/$source'),
      queryParameters: {'select': 'id', 'limit': 1, ...query},
      fromJsonList: (rows) => rows.isNotEmpty,
      cancelToken: token,
    );
    return result.when(success: (found) => found, failure: (_) => false);
  }
}
