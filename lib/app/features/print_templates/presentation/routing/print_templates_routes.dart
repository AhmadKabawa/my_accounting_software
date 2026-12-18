import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class PrintRoutes {
  static const settings = RouteItem('/settings/printing', 'printSettings');
  static const all = [settings];
}
