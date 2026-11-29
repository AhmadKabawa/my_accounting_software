import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class CountriesEndpoint {
  static const collection = AppEndpoint('/rest/v1/countries');
  static const select = 'id,name,code,is_active';
}
