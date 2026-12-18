import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class ExchangeRatesEndpoint {
  static const collection = AppEndpoint('/rest/v1/exchange_rates');
  static const latest = AppEndpoint(
    '/rest/v1/v_latest_approved_exchange_rates',
  );
  static const select =
      'id,from_currency_id,to_currency_id,rate:rate::text,rate_date,source,note,is_approved,created_by,created_at';
}
