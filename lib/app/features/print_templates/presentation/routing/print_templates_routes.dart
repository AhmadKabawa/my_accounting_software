import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class PrintRoutes {
  static const settings = RouteItem('/settings/printing', 'printSettings');
  static const templates = RouteItem('/settings/printing/templates', 'printTemplates');
  static const editor = RouteItem('/settings/printing/templates/:id', 'printTemplateEditor');
  static const all = [settings, templates];
}
