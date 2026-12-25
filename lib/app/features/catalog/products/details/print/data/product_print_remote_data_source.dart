import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract interface class ProductPrintRemoteDataSource {
  Future<ApiResult<Map<String, Object?>>> load({
    required List<int> variantIds,
    required List<int> priceListIds,
    required List<int> currencyIds,
    int? branchId,
  });
}

final class ProductPrintRemoteDataSourceImpl
    implements ProductPrintRemoteDataSource {
  const ProductPrintRemoteDataSourceImpl(this._api, {this.useFx = false});
  final bool useFx;

  final IApiClient _api;

  static const _endpoint = AppEndpoint('/rest/v1/rpc/get_product_print_data');

  @override
  Future<ApiResult<Map<String, Object?>>> load({
    required List<int> variantIds,
    required List<int> priceListIds,
    required List<int> currencyIds,
    int? branchId,
  }) async {
    final body = <String, Object?>{
      'p_variant_ids': variantIds,
      'p_price_list_ids': priceListIds,
      'p_currency_ids': currencyIds,
    };
    Future<ApiResult<Map<String, Object?>>> request(
      Map<String, Object?> data,
    ) => _api.post<Map<String, Object?>>(
      _endpoint,
      data: data,
      fromJson: (json) => Map<String, Object?>.from(json),
      requiresAuth: true,
    );

    if (useFx) {
      return _api.post<Map<String, Object?>>(
        const AppEndpoint('/rest/v1/rpc/get_product_print_data_fx'),
        data: {...body, 'p_branch': branchId},
        fromJson: (json) => Map<String, Object?>.from(json),
        requiresAuth: true,
      );
    }
    if (branchId == null || priceListIds.isEmpty) return request(body);
    final result = await request({...body, 'p_branch': branchId});
    return switch (result) {
      ApiFailure(exception: ApiException(errorCode: 'PGRST202')) => request(
        body,
      ),
      ApiFailure(exception: ApiException(errorCode: '42883', :final message))
          when message.contains('public.get_product_print_data(') =>
        request(body),
      _ => result,
    };
  }
}
