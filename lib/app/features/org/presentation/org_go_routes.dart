import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/features/org/presentation/org_access.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'package:accounting_software/app/features/org/presentation/org_screen.dart';
import 'package:accounting_software/app/features/org/presentation/organization_overview_screen.dart';
import 'package:accounting_software/app/features/org/presentation/pages/branch_details_page.dart';
import 'package:accounting_software/app/features/org/presentation/pages/central_warehouses_page.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';

import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/org/employees/domain/employees_repository.dart';
import 'package:accounting_software/app/features/org/employees/presentation/employees_page.dart';
import 'package:accounting_software/app/features/org/pos_terminals/domain/org_pos_models.dart';
import 'package:accounting_software/app/features/org/pos_terminals/presentation/pages/org_pos_terminals_page.dart';

List<RouteBase> buildOrgGoRoutes({required AccessCubit accessCubit}) => [
  GoRoute(
    path: OrgRoutes.posTerminals.path,
    name: OrgRoutes.posTerminals.name,
    builder: (_, state) => OrgPosTerminalsPage(
      access: accessCubit,
      tab: state.uri.queryParameters['tab'] == 'cashiers'
          ? OrgPosTab.cashiers
          : OrgPosTab.terminals,
    ),
    routes: [
      GoRoute(
        path: 'new',
        name: OrgRoutes.newPosTerminal.name,
        builder: (_, _) =>
            OrgPosTerminalsPage(access: accessCubit, create: true),
      ),
    ],
  ),
  GoRoute(
    path: OrgRoutes.overview.path,
    name: OrgRoutes.overview.name,
    builder: (_, _) => const OrganizationOverviewScreen(),
  ),
  GoRoute(
    path: OrgRoutes.employees.path,
    name: OrgRoutes.employees.name,
    builder: (_, _) => EmployeesPage(
      access: accessCubit,
      repository: sl<EmployeesRepository>(),
      flashMessages: sl<FlashMessages>(),
    ),
  ),
  GoRoute(
    path: OrgRoutes.legacy.path,
    name: OrgRoutes.legacy.name,
    redirect: (_, _) => OrgRoutes.management.path,
  ),
  GoRoute(
    path: OrgRoutes.management.path,
    name: OrgRoutes.management.name,
    builder: (_, _) => _OrgRouteGate(
      accessCubit: accessCubit,
      allowed: (access) => access.canListBranches,
      child: const OrgScreen(),
    ),
  ),
  GoRoute(
    path: OrgRoutes.details.path,
    name: OrgRoutes.details.name,
    builder: (_, state) => _branchRoute(accessCubit, state),
  ),
  GoRoute(
    path: OrgRoutes.warehouses.path,
    name: OrgRoutes.warehouses.name,
    builder: (_, state) => _branchRoute(accessCubit, state, warehouses: true),
  ),
  GoRoute(
    path: OrgRoutes.central.path,
    name: OrgRoutes.central.name,
    builder: (_, _) => _OrgRouteGate(
      accessCubit: accessCubit,
      allowed: (access) => access.central,
      child: const CentralWarehousesPage(),
    ),
  ),
];

Widget _branchRoute(
  AccessCubit accessCubit,
  GoRouterState state, {
  bool warehouses = false,
}) {
  final id = int.tryParse(state.pathParameters['id'] ?? '');
  if (id == null || id <= 0) {
    return const _OrgRouteMessage(message: ErrorKeys.notFound);
  }
  return _OrgRouteGate(
    accessCubit: accessCubit,
    allowed: (access) => access.branch(id),
    child: BranchDetailsPage(
      id: id,
      warehouses: warehouses,
      suggestDamaged: state.uri.queryParameters['setup'] == 'damaged',
    ),
  );
}

class _OrgRouteGate extends StatelessWidget {
  const _OrgRouteGate({
    required this.accessCubit,
    required this.allowed,
    required this.child,
  });
  final AccessCubit accessCubit;
  final bool Function(OrgAccess) allowed;
  final Widget child;

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: accessCubit,
    child: BlocBuilder<AccessCubit, AccessState>(
      builder: (context, state) {
        if (state.status == AccessStatus.initial ||
            state.status == AccessStatus.loading) {
          return const DetailPageTemplate(
            titleKey: OrgKeys.title,
            state: AppPageState.loading,
            sections: [],
          );
        }
        if (!state.isReady) {
          return _OrgRouteMessage(
            message: ErrorKeys.permission,
            retry: accessCubit.retry,
          );
        }
        if (!allowed(OrgAccess(accessCubit))) {
          return const _OrgRouteMessage(message: ErrorKeys.permission);
        }
        return child;
      },
    ),
  );
}

class _OrgRouteMessage extends StatelessWidget {
  const _OrgRouteMessage({required this.message, this.retry});

  final ErrorKeys message;
  final VoidCallback? retry;

  @override
  Widget build(BuildContext context) => DetailPageTemplate(
    titleKey: OrgKeys.title,
    sections: const [],
    state: AppPageState.empty,
    emptyState: AppEmptyState(
      icon: AppIcons.info,
      titleKey: message,
      descriptionKey: OrgKeys.title,
      action: AppButtonGroup(
        buttons: [
          if (retry != null) AppButton(OrgKeys.retry, onPressed: retry),
          AppButton(
            OrgKeys.back,
            onPressed: () => context.goNamed(OrgRoutes.management.name),
          ),
        ],
      ),
    ),
  );
}
