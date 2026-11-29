import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class CountriesRoutes {
  static const countries = RouteItem('/catalog/countries', 'catalog.countries');
  static const List<RouteItem> all = [countries];
}
