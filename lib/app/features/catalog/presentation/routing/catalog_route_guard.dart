import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/routing/route_guards.dart';
import 'package:accounting_software/app/features/access/presentation/routing/access_routes.dart';

/// Both permissions are accepted because the existing master-data screens and
/// backend request B-01 explicitly support masterdata.manage without catalog.manage.
bool hasCatalogRouteAccess(AccessCubit accessCubit) =>
    accessCubit.can(const Permission('catalog.manage')) ||
    accessCubit.can(const Permission('masterdata.manage'));

/// Waits for the authenticated user's server access snapshot before deciding.
/// A pending session is left to the app-level session redirect; an authenticated
/// session with a missing/failed access snapshot is denied (fail closed).
Future<String?> catalogAccessRedirect(
  AccessCubit accessCubit,
  bool Function() isAuthenticated,
  BuildContext context,
  GoRouterState state,
) async {
  if (!isAuthenticated()) {
    return null;
  }

  if (accessCubit.state.status == AccessStatus.initial) {
    await accessCubit.load();
  } else if (accessCubit.state.status == AccessStatus.loading) {
    await accessCubit.stream.firstWhere(
      (state) =>
          state.status != AccessStatus.initial &&
          state.status != AccessStatus.loading,
    );
  }

  if (!context.mounted) {
    return null;
  }

  return AccessRoutingLogic.require(
    const Permission('catalog.manage'),
    can: (_) => hasCatalogRouteAccess(accessCubit),
    fallback: AccessRoutes.denied,
  )(context, state);
}

/// CAT-02 detail pages are readable by every authenticated account. Write
/// controls are derived separately from the server-backed catalog.manage grant.
Future<String?> productDetailsReadRedirect(
  AccessCubit accessCubit,
  bool Function() isAuthenticated,
  BuildContext context,
  GoRouterState _,
) async {
  if (!isAuthenticated()) {
    return null;
  }

  if (accessCubit.state.status == AccessStatus.initial) {
    await accessCubit.load();
  } else if (accessCubit.state.status == AccessStatus.loading) {
    await accessCubit.stream.firstWhere(
      (access) =>
          access.status != AccessStatus.initial &&
          access.status != AccessStatus.loading,
    );
  }

  if (!context.mounted) {
    return null;
  }
  return accessCubit.state.isReady ? null : AccessRoutes.denied.path;
}


/// Product creation is a write operation and requires the explicit catalog
/// management grant. An unavailable or failed access snapshot is denied.
Future<String?> productCreateRedirect(
  AccessCubit accessCubit,
  bool Function() isAuthenticated,
  BuildContext context,
  GoRouterState state,
) async {
  if (!isAuthenticated()) {
    return null;
  }

  if (accessCubit.state.status == AccessStatus.initial) {
    await accessCubit.load();
  } else if (accessCubit.state.status == AccessStatus.loading) {
    await accessCubit.stream.firstWhere(
      (access) =>
          access.status != AccessStatus.initial &&
          access.status != AccessStatus.loading,
    );
  }

  if (!context.mounted) {
    return null;
  }

  return AccessRoutingLogic.require(
    const Permission('catalog.manage'),
    can: (_) => accessCubit.can(const Permission('catalog.manage')),
    fallback: AccessRoutes.denied,
  )(context, state);
}
