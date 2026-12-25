import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class ExchangeRatesEndpoint {
  static const collection = AppEndpoint('/rest/v1/exchange_rates');
  static const history = AppEndpoint('/rest/v1/v_exchange_rate_history');
  static const latest = AppEndpoint(
    '/rest/v1/v_latest_approved_exchange_rates',
  );
  static const select =
      'id,from_currency_id,to_currency_id,rate:rate::text,buy_quote:buy_quote::text,sell_quote:sell_quote::text,book_quote:book_quote::text,rate_date,source,note,is_approved,created_by,created_at';
}
