import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class PosEndpoints {
  static const sessions = AppEndpoint('/rest/v1/pos_sessions');
  static const currencies = AppEndpoint('/rest/v1/currencies');
  static const customers = AppEndpoint('/rest/v1/customers');
  static const categories = AppEndpoint('/rest/v1/categories');
  static AppEndpoint rpc(String name) => AppEndpoint('/rest/v1/rpc/${encodePathSegment(name)}');
}
