import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import '../../audit/data/audit_remote.dart';
import '../../audit/presentation/audit_list_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/features/access/presentation/routing/access_routes.dart';
import 'package:accounting_software/app/routing/route_guards.dart';

import '../../domain/admin_models.dart';
import '../../domain/admin_repository.dart';
import '../admin_keys.dart';
import '../admin_list_page.dart';
import '../admin_provision_page.dart';
import '../admin_role_page.dart';
import '../admin_user_detail_page.dart';
import '../admin_widgets.dart';
import 'admin_routes.dart';

List<RouteBase> buildAdminGoRoutes({
  required AccessCubit access,
  required AdminRepository Function() repository,
  required FlashMessages Function() flash,
}) {
  String? guard(BuildContext context, GoRouterState state) =>
      access.state.isReady
      ? AccessRoutingLogic.resolve(
          allowed: access.can(AdminRoutes.permission),
          fallback: AccessRoutes.denied,
        )
      : null;
  Widget gate(Widget Function() page) => _AdminGate(access: access, page: page);
  return [
    GoRoute(
      path: AdminRoutes.audit.path,
      name: AdminRoutes.audit.name,
      builder: (_, _) => AuditListPage(
        repository: AuditRemote(sl<IApiClient>()),
        messages: flash(),
      ),
    ),
    GoRoute(
      path: AdminRoutes.users.path,
      name: AdminRoutes.users.name,
      redirect: guard,
      builder: (_, _) => gate(
        () => AdminListPage(
          kind: AdminList.users,
          repository: repository(),
          access: access,
          flash: flash(),
        ),
      ),
      routes: [
        GoRoute(
          path: 'new',
          name: AdminRoutes.newUser.name,
          redirect: guard,
          builder: (_, state) => gate(() {
            final raw = state.uri.queryParameters;
            final partyId = int.tryParse(raw['party_id'] ?? '');
            final source = switch (raw['source']) {
              'employee' => AdminPartySource.employee,
              'owner' => AdminPartySource.owner,
              _ => null,
            };
            if (raw.isNotEmpty &&
                (partyId == null || partyId <= 0 || source == null)) {
              return const _InvalidAdminPath();
            }
            return AdminProvisionPage(
              key: state.pageKey,
              repository: repository(),
              access: access,
              partyId: partyId,
              source: source,
            );
          }),
        ),
        GoRoute(
          path: ':id',
          name: AdminRoutes.user.name,
          redirect: guard,
          builder: (_, state) => gate(() {
            final id = state.pathParameters['id'];
            return id != null && adminUserId.hasMatch(id)
                ? AdminUserDetailPage(
                    key: ValueKey(id),
                    id: id,
                    repository: repository(),
                    access: access,
                  )
                : const _InvalidAdminPath();
          }),
        ),
      ],
    ),
    GoRoute(
      path: AdminRoutes.roles.path,
      name: AdminRoutes.roles.name,
      redirect: guard,
      builder: (_, _) => gate(
        () => AdminListPage(
          kind: AdminList.roles,
          repository: repository(),
          access: access,
          flash: flash(),
        ),
      ),
      routes: [
        GoRoute(
          path: 'new',
          name: AdminRoutes.newRole.name,
          redirect: guard,
          builder: (_, _) => gate(
            () => adminIsSuper(access)
                ? AdminRolePage(repository: repository(), access: access)
                : const DetailPageTemplate(
                    titleKey: AdminKeys.addRole,
                    sections: [],
                    state: AppPageState.error,
                    errorKey: AdminKeys.denied,
                  ),
          ),
        ),
        GoRoute(
          path: ':id',
          name: AdminRoutes.role.name,
          redirect: guard,
          builder: (_, state) => gate(() {
            final id = int.tryParse(state.pathParameters['id'] ?? '');
            return id != null && id > 0
                ? AdminRolePage(
                    key: ValueKey(id),
                    id: id,
                    repository: repository(),
                    access: access,
                  )
                : const _InvalidAdminPath();
          }),
        ),
      ],
    ),
  ];
}

class _AdminGate extends StatelessWidget {
  const _AdminGate({required this.access, required this.page});
  final AccessCubit access;
  final Widget Function() page;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (context, state) {
      if (!access.can(AdminRoutes.permission)) {
        return DetailPageTemplate(
          titleKey: AdminKeys.users,
          sections: const [],
          state:
              state.status == AccessStatus.initial ||
                  state.status == AccessStatus.loading
              ? AppPageState.loading
              : AppPageState.error,
          errorKey: AdminKeys.denied,
          onRetry: state.status == AccessStatus.failure ? access.retry : null,
        );
      }
      return BlocProvider.value(
        value: access,
        child: KeyedSubtree(key: ValueKey(state.snapshot), child: page()),
      );
    },
  );
}

class _InvalidAdminPath extends StatelessWidget {
  const _InvalidAdminPath();

  @override
  Widget build(BuildContext context) => const DetailPageTemplate(
    titleKey: AdminKeys.users,
    sections: [],
    state: AppPageState.error,
    errorKey: AdminKeys.missing,
  );
}
