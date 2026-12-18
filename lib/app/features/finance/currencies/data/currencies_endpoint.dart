import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class CurrenciesEndpoint {
  static const collection = AppEndpoint('/rest/v1/currencies');
  static const countries = AppEndpoint('/rest/v1/countries');
  static const priceLists = AppEndpoint('/rest/v1/price_lists');
  static const select =
      'id,code,name,symbol,country_id,decimal_places,rounding_increment,rounding_method,is_base,is_active,created_at,country:countries(name)';
}
