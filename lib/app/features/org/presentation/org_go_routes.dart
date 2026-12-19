import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/home/presentation/routing/home_routes.dart';
import 'package:accounting_software/app/features/org/domain/org_repository.dart';
import 'package:accounting_software/app/features/org/presentation/org_cubit.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'package:accounting_software/app/features/org/presentation/org_screen.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';

List<RouteBase> buildOrgGoRoutes({required AccessCubit accessCubit}) => [
  GoRoute(
    path: OrgRoutes.legacy.path,
    name: OrgRoutes.legacy.name,
    redirect: (_, _) => OrgRoutes.management.path,
  ),
  GoRoute(
    path: OrgRoutes.management.path,
    name: OrgRoutes.management.name,
    pageBuilder: (context, state) => NoTransitionPage(
      child: _OrgAccessPage(accessCubit: accessCubit),
    ),
  ),
  GoRoute(
    path: OrgRoutes.details.path,
    name: OrgRoutes.details.name,
    pageBuilder: (context, state) {
      final id = int.tryParse(state.pathParameters['id'] ?? '');
      return NoTransitionPage(
        child: _OrgAccessPage(
          accessCubit: accessCubit,
          branchId: id,
          invalidBranch: id == null || id <= 0,
        ),
      );
    },
  ),
];

class _OrgAccessPage extends StatelessWidget {
  const _OrgAccessPage({
    required this.accessCubit,
    this.branchId,
    this.invalidBranch = false,
  });

  final AccessCubit accessCubit;
  final int? branchId;
  final bool invalidBranch;

  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: accessCubit,
    builder: (context, access) {
      if (invalidBranch || !access.isReady) {
        final loading = !invalidBranch &&
            (access.status == AccessStatus.loading ||
                access.status == AccessStatus.initial);
        return Scaffold(
          body: SafeArea(
            child: FormPageTemplate(
              titleKey: OrgKeys.title,
              state: loading ? AppPageState.loading : AppPageState.content,
              child: Column(
                children: [
                  AppText(invalidBranch
                      ? ErrorKeys.notFound : ErrorKeys.permission),
                  if (!invalidBranch)
                    AppButton(OrgKeys.retry, onPressed: accessCubit.retry),
                  AppButton(
                    OrgKeys.home,
                    onPressed: () => context.goNamed(HomeRoutes.home.name),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      return BlocProvider(
        key: ValueKey(branchId),
        create: (_) => OrgCubit(
          repository: sl<OrgRepository>(),
          canRead: () => accessCubit.state.isReady,
          canManage: () => accessCubit.can(Permissions.organization.manage),
          canCentral: () =>
              accessCubit.can(Permissions.warehouse.centralAccess),
          fixedBranchId: branchId,
        )..load(),
        child: const OrgScreen(),
      );
    },
  );
}
