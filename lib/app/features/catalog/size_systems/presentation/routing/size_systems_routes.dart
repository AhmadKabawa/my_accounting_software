import 'package:accounting_software/app/core/routing/route_item.dart';
import 'package:accounting_software/app/core/routing/catalog_route_paths.dart';
import 'package:accounting_software/app/core/routing/catalog_size_management_route.dart';

/// Optional parent labels handed through `GoRouterState.extra` so the child
/// screens can show the parent names. A deep link has no extra: the names are
/// simply omitted and the screen works from the ids in the path.
/// Breadcrumb labels and the optional parent session carried through CAT-07 routes.
class SizeRouteContext {
  const SizeRouteContext({
    this.systemName,
    this.groupName,
    this.session,
  });

  final String? systemName;
  final String? groupName;
  final CatalogSizeManagementSession? session;

  SizeRouteContext withFallback({String? systemName, String? groupName}) =>
      SizeRouteContext(
        systemName: this.systemName?.isNotEmpty == true
            ? this.systemName
            : systemName,
        groupName: this.groupName?.isNotEmpty == true
            ? this.groupName
            : groupName,
        session: session,
      );
}

abstract final class SizeSystemsRoutes {
  static const sizeSystems = RouteItem(
    CatalogRoutePaths.sizeSystems,
    'catalog.sizeSystems',
  );

  // Dynamic routes are registered in GoRouter directly and added to the
  // complete route registry in app/routing/route_registry.dart.
  static const groupsPath = '/catalog/size-systems/:systemId';
  static const groupsName = 'catalog.sizeSystemGroups';
  static const sizesPath = '/catalog/size-systems/:systemId/groups/:groupId';
  static const sizesName = 'catalog.sizeGroupSizes';
  static const groupsRoute = RouteItem(groupsPath, groupsName);
  static const sizesRoute = RouteItem(sizesPath, sizesName);

  static String groups(int systemId) => '/catalog/size-systems/$systemId';

  static String sizes(int systemId, int groupId) =>
      '/catalog/size-systems/$systemId/groups/$groupId';

  static const List<RouteItem> all = [sizeSystems];
}
