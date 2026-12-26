import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/storage/storage_key.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';
import 'package:accounting_software/app/features/finance/shared/data/finance_keyset_reader.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../domain/balance_adjustment.dart';

class AdjustmentLookups {
  const AdjustmentLookups(this.api, {this.preferences});
  final IApiClient api;
  final StorageService? preferences;

  Future<Either<Failure, List<AdjustmentOption>>> parties({
    CancelToken? cancelToken,
    bool activeOnly = false,
  }) => readFinanceKeyset(
    api,
    const AppEndpoint('/rest/v1/parties'),
    parameters: {'select': 'id,name', if (activeOnly) 'is_active': 'eq.true'},
    decode: (row) => AdjustmentOption(row['id'] as int, row['name'] as String),
    id: (row) => row.id,
    cancelToken: cancelToken,
  );

  Future<Either<Failure, List<AdjustmentCurrency>>> currencies({
    CancelToken? cancelToken,
    bool activeOnly = false,
  }) => readFinanceKeyset(
    api,
    const AppEndpoint('/rest/v1/currencies'),
    parameters: {
      'select': 'id,code,decimal_places',
      if (activeOnly) 'is_active': 'eq.true',
    },
    decode: (row) => AdjustmentCurrency(
      row['id'] as int,
      row['code'] as String,
      row['decimal_places'] as int,
    ),
    id: (row) => row.id,
    cancelToken: cancelToken,
  );

  Future<Either<Failure, List<AdjustmentOption>>> reasons({
    CancelToken? cancelToken,
  }) => readFinanceKeyset(
    api,
    const AppEndpoint('/rest/v1/payment_reasons'),
    parameters: {
      'select': 'id,name',
      'applies_to': 'eq.ADJUSTMENT',
      'is_active': 'eq.true',
    },
    decode: (row) => AdjustmentOption(row['id'] as int, row['name'] as String),
    id: (row) => row.id,
    cancelToken: cancelToken,
  );

  Future<Either<Failure, Money?>> balance(
    int party,
    int currency, {
    CancelToken? cancelToken,
  }) async => (await api.get<List<Money>>(
    const AppEndpoint('/rest/v1/v_party_balances'),
    queryParameters: {
      'select': 'balance:balance::text',
      'party_id': 'eq.$party',
      'currency_id': 'eq.$currency',
    },
    fromJsonList: (rows) => rows
        .map((row) => Money.fromRaw((row as Map)['balance'], currency))
        .toList(),
    cancelToken: cancelToken,
  )).toEither().map((rows) => rows.singleOrNull);

  StorageKey _reasonKey(String user) =>
      StorageKey('finance.adjustment.reason.$user');

  Future<int?> lastReason(String user) async {
    try {
      return await preferences?.read<int>(_reasonKey(user));
    } catch (_) {
      return null;
    }
  }

  Future<void> rememberReason(String user, int reason) async {
    try {
      await preferences?.write<int>(_reasonKey(user), reason);
    } catch (_) {
      // Local preference failure cannot change a durable save.
    }
  }

  static int? defaultReason(List<AdjustmentOption> reasons, int? last) =>
      reasons.any((reason) => reason.id == last)
      ? last
      : reasons.length == 1
      ? reasons.single.id
      : null;
}
