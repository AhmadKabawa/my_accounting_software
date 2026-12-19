import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class OrgEndpoints {
  static const branches = AppEndpoint('/rest/v1/branches');
  static const warehouses = AppEndpoint('/rest/v1/warehouses');
}
