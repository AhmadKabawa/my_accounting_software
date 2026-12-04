import 'package:accounting_software/app/core/routing/route_item.dart';

/// Optional parent labels handed through `GoRouterState.extra` so the child
/// screens can show the parent names. A deep link has no extra: the names are
/// simply omitted and the screen works from the ids in the path.
/// Optional result returned by the central size-management flow.
class SizeManagementResult {
  const SizeManagementResult({this.groupId, this.sizeId});

  final int? groupId;
  final int? sizeId;
}

class SizeRouteContext {
  const SizeRouteContext({this.systemName, this.groupName, this.onResult});

  final String? systemName;
  final String? groupName;
  final void Function(SizeManagementResult result)? onResult;

  SizeRouteContext withFallback({String? systemName, String? groupName}) =>
      SizeRouteContext(
        systemName: this.systemName?.isNotEmpty == true
            ? this.systemName
            : systemName,
        groupName: this.groupName?.isNotEmpty == true
            ? this.groupName
            : groupName,
        onResult: onResult,
      );
}

abstract final class SizeSystemsRoutes {
  static const sizeSystems = RouteItem(
    '/catalog/size-systems',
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
