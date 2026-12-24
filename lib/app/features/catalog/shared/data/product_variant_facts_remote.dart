import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import '../domain/product_variant_facts_repository.dart';

class ProductVariantFactsRemote implements ProductVariantFactsRepository {
  const ProductVariantFactsRemote(this._api);
  final IApiClient _api;

  @override
  Future<Either<Failure, Map<int, ProductVariantFacts>>> load(
    int productId, {
    required int? branchId,
    int? priceListId,
  }) async => (await _api.post<Map<int, ProductVariantFacts>>(
    const AppEndpoint('/rest/v1/rpc/get_product_variant_facts_with_currency'),
    data: {
      'p_product': productId,
      'p_branch': branchId,
      'p_price_list': ?priceListId,
    },
    fromJsonList: (rows) => Map.unmodifiable({
      for (final row in rows.cast<Map<String, dynamic>>())
        row['variant_id'] as int: ProductVariantFacts(
          price: _amount(row['price']),
          priceCurrencyId: row['price_currency_id'] as int?,
          priceCurrencyCode: row['price_currency_code'] as String?,
          quantity: _amount(row['quantity']),
          unitId: row['unit_id'] as int?,
          averageCost: _amount(row['average_cost']),
          lastPurchaseCost: _amount(row['last_purchase_cost']),
          costCurrencyId: row['cost_currency_id'] as int?,
          costCurrencyCode: row['cost_currency_code'] as String?,
        ),
    }),
    requiresAuth: true,
  )).toEither();

  static Decimal? _amount(Object? value) =>
      value == null ? null : Decimal.tryParse(value.toString());
}
