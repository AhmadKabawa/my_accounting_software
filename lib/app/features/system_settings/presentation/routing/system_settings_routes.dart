import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class SystemSettingsRoutes {
  static const overview = RouteItem('/settings', 'system.overview');
  static const settings = RouteItem('/settings/system', 'system.settings');
  static const List<RouteItem> all = [overview, settings];
}
