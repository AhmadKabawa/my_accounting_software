import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class PrintTemplatesEndpoints {
  static const templates = AppEndpoint('/rest/v1/print_templates');
  static const saveTemplate = AppEndpoint('/rest/v1/rpc/save_print_template');
}
