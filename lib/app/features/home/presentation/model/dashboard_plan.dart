import 'package:flutter/widgets.dart' show Widget;
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';
import 'package:accounting_software/app/features/home/domain/dashboard.dart';

typedef DashboardPlanner =
    DashboardPlan? Function(AccessCubit access, List<RouteItem> routes);

enum Task {
  purchase,
  receipt,
  payment,
  transfer,
  shifts,
  reports,
  journal,
  settings,
}

class DashboardPlan {
  const DashboardPlan({
    required this.scope,
    required this.branchName,
    required this.indicators,
    required this.tasks,
    this.summary,
  });

  final Widget Function(DashboardWindow, DateTime)? summary;
  final DashboardScope scope;
  final String branchName;
  final Map<Indicator, RouteItem> indicators;
  final Map<Task, String> tasks;
}
