import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract interface class ProductPrintRemoteDataSource {
  Future<ApiResult<Map<String, Object?>>> load({
    required List<int> variantIds,
    required List<int> priceListIds,
    required List<int> currencyIds,
  });
}

final class ProductPrintRemoteDataSourceImpl
    implements ProductPrintRemoteDataSource {
  const ProductPrintRemoteDataSourceImpl(this._api);

  final IApiClient _api;

  static const _endpoint = AppEndpoint(
    '/rest/v1/rpc/get_product_print_data',
  );

  @override
  Future<ApiResult<Map<String, Object?>>> load({
    required List<int> variantIds,
    required List<int> priceListIds,
    required List<int> currencyIds,
  }) {
    return _api.post<Map<String, Object?>>(
      _endpoint,
      data: {
        'p_variant_ids': variantIds,
        'p_price_list_ids': priceListIds,
        'p_currency_ids': currencyIds,
      },
      fromJson: (json) => Map<String, Object?>.from(json),
      requiresAuth: true,
    );
  }
}
