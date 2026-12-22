import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class ProductContextEndpoints {
  static const context = AppEndpoint('/rest/v1/rpc/get_product_context');
}
