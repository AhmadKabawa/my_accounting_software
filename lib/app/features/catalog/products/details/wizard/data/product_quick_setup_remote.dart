import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import '../domain/product_quick_setup.dart';

class ProductQuickSetupRemote implements ProductQuickSetupRepository {
  const ProductQuickSetupRemote(this._api);

  final IApiClient _api;
  static const _read = AppEndpoint('/rest/v1/rpc/get_product_quick_setup');
  static const _finish = AppEndpoint('/rest/v1/rpc/finish_product_quick_setup');

  @override
  Future<Either<Failure, ProductQuickSetup>> load(
    int productId,
    int branchId,
  ) => _call(_read, {'p_product': productId, 'p_branch': branchId});

  @override
  Future<Either<Failure, ProductQuickSetup>> finish({
    required int productId,
    required int branchId,
    required List<int> variantIds,
    required int priceListId,
    required Decimal price,
    required Decimal cost,
    required String reason,
  }) => _call(_finish, {
    'p_product': productId,
    'p_branch': branchId,
    'p_variant_ids': variantIds,
    'p_price_list': priceListId,
    'p_price': price.toString(),
    'p_cost': cost.toString(),
    'p_reason': reason,
  });

  Future<Either<Failure, ProductQuickSetup>> _call(
    AppEndpoint endpoint,
    Map<String, Object> input,
  ) async => (await _api.post<ProductQuickSetup>(
    endpoint,
    data: input,
    fromJson: _decode,
    requiresAuth: true,
  )).toEither();

  static ProductQuickSetup _decode(Map<String, dynamic> json) =>
      ProductQuickSetup(
        name: json['name'] as String,
        draft: json['is_draft'] as bool,
        complete: json['complete'] as bool,
        variantIds: List.unmodifiable(
          (json['variant_ids'] as List).cast<int>(),
        ),
        baseCurrency: json['base_currency_id'] == null
            ? null
            : (
                id: json['base_currency_id'] as int,
                code: json['base_currency_code'] as String,
                decimals: json['base_currency_decimals'] as int,
              ),
        priceLists: List.unmodifiable([
          for (final row
              in (json['price_lists'] as List).cast<Map<String, dynamic>>())
            (
              id: row['id'] as int,
              name: row['name'] as String,
              currency: (
                id: row['currency_id'] as int,
                code: row['currency_code'] as String,
                decimals: row['currency_decimals'] as int,
              ),
              isDefault: row['is_default'] as bool,
            ),
        ]),
      );
}
