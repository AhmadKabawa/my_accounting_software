import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/features/org/presentation/routing/org_routes.dart';

class OrgAccess {
  const OrgAccess(this.cubit);

  final AccessCubit cubit;

  bool get ready => cubit.state.isReady;
  bool get manage => cubit.can(Permissions.organization.manage);
  bool get central => cubit.can(Permissions.warehouse.centralAccess);
  bool get canListBranches =>
      ready &&
      (manage || central || cubit.state.snapshot!.viewableBranches.isNotEmpty);

  bool branch(int id) =>
      ready &&
      cubit.state.snapshot!.viewableBranches.any((branch) => branch.id == id);

  bool scope(int? branchId) => branchId == null ? central : branch(branchId);

  bool hasStandaloneDestination(String path) =>
      cubit.state.hasNoAvailableBranches &&
      (path == OrgRoutes.management.path && canListBranches ||
          path == OrgRoutes.central.path && central);

  bool canWrite(int? branchId) =>
      manage &&
      (branchId == null
          ? central
          : cubit.state.snapshot!.branches.any(
              (branch) =>
                  branch.id == branchId && branch.canView && branch.canOperate,
            ));
}
