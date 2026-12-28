import 'package:accounting_software/app/core/routing/route_item.dart';
import 'package:accounting_software/app/features/reports/domain/report_scope.dart';
import 'package:accounting_software/app/features/reports/presentation/localization/report_keys.dart';

abstract final class ReportsRoutes {
  static const center = RouteItem('/reports', 'reports.center');
  static const read = ReportScope.read;
  static const title = ReportKeys.title;
}
