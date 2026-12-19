import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class SystemSettingsRoutes {
  static const settings = RouteItem('/settings/system', 'system.settings');
  static const List<RouteItem> all = [settings];
}
