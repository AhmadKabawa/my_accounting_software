import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class PricingRulesEndpoints {
  static const listDetails = AppEndpoint(
    '/rest/v1/rpc/list_pricing_rule_details',
  );
  static const detail = AppEndpoint('/rest/v1/rpc/get_pricing_rule_detail');
  static const save = AppEndpoint('/rest/v1/rpc/save_pricing_rule');
  static const setStatus = AppEndpoint('/rest/v1/rpc/set_pricing_rule_status');
  static const delete = AppEndpoint('/rest/v1/rpc/delete_pricing_rule');
}
