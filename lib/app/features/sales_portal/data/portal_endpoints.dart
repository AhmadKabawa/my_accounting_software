import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class PortalEndpoints {
  static AppEndpoint rpc(String name) =>
      AppEndpoint('/rest/v1/rpc/${encodePathSegment(name)}');
}
