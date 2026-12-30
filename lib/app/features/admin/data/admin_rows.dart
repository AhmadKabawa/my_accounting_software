import '../domain/admin_models.dart';

const adminRoleFields = 'id,code,name,description,is_system_role,is_active';
const adminUserFields =
    'id,username,email,is_active,must_change_password,last_login_at,created_at,'
    'employees(parties(name)),user_roles(roles($adminRoleFields)),'
    'user_branch_access(branch_id,can_view,can_operate,branches(name))';

List<Map<String, dynamic>> adminMaps(Object? value) => switch (value) {
  final List<dynamic> rows => rows.cast<Map<String, dynamic>>(),
  final Map<String, dynamic> row => [row],
  _ => const [],
};

AdminRole adminRoleRow(Map<String, dynamic> row) => AdminRole(
  row['id'] as int,
  row['code'] as String,
  row['name'] as String,
  active: row['is_active'] as bool,
  system: row['is_system_role'] as bool,
  description: row['description'] as String?,
  permissionCodes: _permissionCodes(row['role_permissions']),
  permissions: {
    for (final entry in adminMaps(row['role_permissions']))
      entry['permission_id'] as int,
  },
);

Set<String>? _permissionCodes(Object? value) {
  if (value is! List<dynamic>) return null;
  final codes = <String>{};
  for (final entry in adminMaps(value)) {
    final code = adminMaps(entry['permissions']).firstOrNull?['code'];
    if (code is! String) return null;
    codes.add(code);
  }
  return codes;
}

AdminUser adminUserRow(Map<String, dynamic> row) => AdminUser(
  roleAssignmentsComplete:
      row['user_roles'] is List &&
      adminMaps(
        row['user_roles'],
      ).every((assignment) => assignment['roles'] is Map),
  id: row['id'] as String,
  username: row['username'] as String,
  active: row['is_active'] as bool,
  mustChangePassword: row['must_change_password'] as bool,
  name:
      adminMaps(
            adminMaps(row['employees']).firstOrNull?['parties'],
          ).firstOrNull?['name']
          as String?,
  email: row['email'] as String?,
  lastLogin: row['last_login_at'] as String?,
  createdAt: row['created_at'] as String?,
  roles: [
    for (final assignment in adminMaps(row['user_roles']))
      for (final role in adminMaps(assignment['roles'])) adminRoleRow(role),
  ],
  branches: [
    for (final grant in adminMaps(row['user_branch_access']))
      AdminBranchGrant(
        grant['branch_id'] as int,
        view: grant['can_view'] as bool,
        operate: grant['can_operate'] as bool,
        name: adminMaps(grant['branches']).firstOrNull?['name'] as String?,
      ),
  ],
);

Map<String, Object> adminGrantPayload(AdminBranchGrant grant) => {
  'branch_id': grant.id,
  'can_view': grant.view,
  'can_operate': grant.operate,
};
