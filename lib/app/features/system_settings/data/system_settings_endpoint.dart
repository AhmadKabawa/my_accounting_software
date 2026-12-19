import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class SystemSettingsEndpoint {
  static const collection = AppEndpoint('/rest/v1/settings');
  static const openingReadiness = AppEndpoint(
    '/rest/v1/rpc/opening_readiness',
  );
  static const select =
      'id,scope_type,branch_id,user_id,setting_key,value_text,updated_by,updated_at';
}
