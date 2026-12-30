import '../admin_keys.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/routing/route_item.dart';

abstract final class AdminRoutes {
  static const grantLabel = AdminKeys.grant;
  static const permission = Permission('users.manage');
  static const users = RouteItem('/admin/users', 'admin.users');
  static const newUser = RouteItem('/admin/users/new', 'admin.newUser');
  static const user = RouteItem('/admin/users/:id', 'admin.user');
  static const roles = RouteItem('/admin/roles', 'admin.roles');
  static const role = RouteItem('/admin/roles/:id', 'admin.role');
  static const newRole = RouteItem('/admin/roles/new', 'admin.newRole');
  static const audit = RouteItem('/admin/audit', 'admin.audit');
  static const all = [audit, users, newUser, user, roles, role, newRole];

  static String grant(int id, {required bool owner}) => Uri(
    path: newUser.path,
    queryParameters: {
      'party_id': '$id',
      'source': owner ? 'owner' : 'employee',
    },
  ).toString();
}
