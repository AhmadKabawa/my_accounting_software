import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/system_settings/presentation/cubit/system_settings_cubit.dart';
import 'package:accounting_software/app/features/system_settings/presentation/pages/system_settings_screen.dart';
import 'package:accounting_software/app/features/system_settings/presentation/routing/system_settings_routes.dart';
import 'package:accounting_software/app/routing/route_guards.dart';

List<RouteBase> buildSystemSettingsGoRoutes({
  required AccessCubit accessCubit,
}) => [
  GoRoute(
    path: SystemSettingsRoutes.settings.path,
    name: SystemSettingsRoutes.settings.name,
    redirect: AccessRoutingLogic.require(
      Permissions.settings.manage,
      can: accessCubit.can,
    ),
    pageBuilder: (context, state) => NoTransitionPage(
      child: BlocProvider(
        create: (_) => sl<SystemSettingsCubit>()..load(),
        child: const SystemSettingsScreen(),
      ),
    ),
  ),
];
