import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import '../domain/manual_prices.dart';

class ManualPricesRemote implements ManualPrices {
  const ManualPricesRemote(this.api);
  final IApiClient api;

  @override
  Future<Either<Failure, Map<int, PriceQuote>>> preview(
    Set<int> ids, int list, String amount, int currency,
  ) async {
    Decimal? number(Object? value) => value == null ? null : Decimal.parse(value as String);
    return (await api.post<Map<int, PriceQuote>>(
      const AppEndpoint('/rest/v1/rpc/preview_manual_variant_price'),
      queryParameters: const {
        'select': 'variant_id,currency_id,current_amount::text,proposed_amount::text,difference_amount::text,as_of',
      },
      data: {
        'p_variant_ids': ids.toList(), 'p_price_list_id': list,
        'p_amount': amount, 'p_currency_id': currency,
      },
      fromJsonList: (rows) => {
        for (final row in rows.cast<Map<String, dynamic>>())
          row['variant_id'] as int: (
            currency: row['currency_id'] as int,
            current: number(row['current_amount']),
            proposed: number(row['proposed_amount'])!,
            difference: number(row['difference_amount']),
            asOf: DateTime.parse(row['as_of'] as String),
          ),
      },
    )).toEither();
  }

  @override
  Future<Either<Failure, List<PriceChange>>> history(
    int product, {int? variant, int? list, int? before},
  ) async => (await api.post<List<PriceChange>>(
    const AppEndpoint('/rest/v1/rpc/list_variant_price_history'),
    data: {
      'p_product_id': product, 'p_variant_id': variant, 'p_price_list_id': list,
      'p_before_audit_id': before, 'p_limit': 25,
    },
    fromJsonList: (rows) => [
      for (final row in rows.cast<Map<String, dynamic>>())
        (
          auditId: row['audit_id'] as int,
          at: DateTime.parse(row['occurred_at'] as String),
          operation: row['operation'] as String, priceId: row['price_id'] as String,
          variant: row['variant_id'] as int, list: row['price_list_id'] as int,
          oldAmount: row['old_amount'] as String?, oldCurrency: row['old_currency_id'] as int?,
          newAmount: row['new_amount'] as String?, newCurrency: row['new_currency_id'] as int?,
          actor: row['actor_username'] as String?,
        ),
    ],
  )).toEither();
}
