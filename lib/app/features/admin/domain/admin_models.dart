import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

final adminUserId = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

enum AdminList { users, roles }

enum AdminSort { code, secondary }

enum AdminIssue implements Exception {
  denied,
  missing,
  unavailable,
  conflict,
  invalid,
  usernameTaken,
  badUsername,
  weakPassword,
  uncertain,
  flagFailed,
  failed,
}

class AdminQuery extends Equatable implements PagedQuery<AdminQuery> {
  const AdminQuery({
    this.search = '',
    this.page = 1,
    this.pageSize = 25,
    this.active,
    this.role,
    this.branch,
    this.sort = AdminSort.code,
    this.ascending = true,
  });
  @override
  final String search;
  @override
  final int page, pageSize;
  final bool? active;
  final int? role, branch;
  final AdminSort sort;
  final bool ascending;
  @override
  bool get hasActiveFilters =>
      search.isNotEmpty || active != null || role != null || branch != null;

  AdminQuery change({
    int? page,
    int? pageSize,
    String? search,
    AdminSort? sort,
    bool? ascending,
    bool? active,
    int? role,
    int? branch,
    bool changeActive = false,
    bool changeRole = false,
    bool changeBranch = false,
  }) => AdminQuery(
    search: search ?? this.search,
    page: page ?? 1,
    pageSize: pageSize ?? this.pageSize,
    sort: sort ?? this.sort,
    ascending: ascending ?? this.ascending,
    active: changeActive ? active : this.active,
    role: changeRole ? role : this.role,
    branch: changeBranch ? branch : this.branch,
  );
  @override
  AdminQuery withSearch(String value) => change(search: value);
  @override
  AdminQuery withPage(int value) => change(page: value);
  @override
  AdminQuery cleared() =>
      AdminQuery(pageSize: pageSize, sort: sort, ascending: ascending);
  @override
  List<Object?> get props => [
    search,
    page,
    pageSize,
    active,
    role,
    branch,
    sort,
    ascending,
  ];
}

class AdminChoice {
  const AdminChoice(this.id, this.code, this.name, {this.active = true});
  final int id;
  final String code, name;
  final bool active;
}

class AdminRole extends AdminChoice {
  const AdminRole(
    super.id,
    super.code,
    super.name, {
    super.active,
    required this.system,
    this.description,
    this.permissions = const {},
    this.permissionCodes,
  });
  final bool system;
  final String? description;
  final Set<int> permissions;
  final Set<String>? permissionCodes;
  bool get isSuper => code == 'SUPER_ADMIN';
}

class AdminPermission {
  const AdminPermission(
    this.id,
    this.code,
    this.name,
    this.module,
    this.description,
  );
  final int id;
  final String code, name, module;
  final String? description;
}

class AdminBranchGrant {
  const AdminBranchGrant(
    this.id, {
    this.view = true,
    this.operate = false,
    this.name,
  });
  final int id;
  final bool view, operate;
  final String? name;
}

class AdminUser {
  const AdminUser({
    required this.id,
    required this.username,
    required this.active,
    required this.mustChangePassword,
    required this.roles,
    required this.branches,
    this.roleAssignmentsComplete = true,
    this.name,
    this.email,
    this.lastLogin,
    this.createdAt,
  });
  final String id, username;
  final bool active, mustChangePassword, roleAssignmentsComplete;
  final String? name, email, lastLogin, createdAt;
  final List<AdminRole> roles;
  final List<AdminBranchGrant> branches;
  bool get isSuper => roles.any((role) => role.isSuper);
}

enum AdminPartySource { employee, owner }

class AdminParty {
  const AdminParty(this.id, this.name, {this.accountId});
  final int id;
  final String name;
  final String? accountId;
}

class AdminProvision {
  const AdminProvision({
    required this.username,
    required this.name,
    required this.roles,
    required this.branches,
    this.partyId,
    this.email = '',
    this.phone = '',
    this.job = '',
    this.homeBranch,
  });
  final String username, name, email, phone, job;
  final int? partyId, homeBranch;
  final List<AdminRole> roles;
  final List<AdminBranchGrant> branches;
  static final usernamePattern = RegExp(r'^[a-z0-9][a-z0-9._-]{2,31}$');
  static String normalizeUsername(String input) => input.trim().toLowerCase();

  AdminIssue? validate({
    required bool isSuper,
    required bool owner,
    required Set<int> activeBranches,
    required Set<int> activeRoles,
  }) {
    if (!usernamePattern.hasMatch(username)) return AdminIssue.badUsername;
    if (partyId == null && name.trim().isEmpty) return AdminIssue.invalid;
    if (roles.isEmpty ||
        roles.map((r) => r.code).toSet().length != roles.length ||
        roles.any(
          (r) =>
              !r.active ||
              !activeRoles.contains(r.id) ||
              (r.isSuper && !isSuper) ||
              (owner && !r.isSuper && r.code != 'MANAGER'),
        )) {
      return AdminIssue.invalid;
    }
    if ((!roles.any((r) => r.isSuper) && !branches.any((b) => b.view)) ||
        branches.map((b) => b.id).toSet().length != branches.length ||
        branches.any(
          (b) => !activeBranches.contains(b.id) || (b.operate && !b.view),
        ) ||
        (homeBranch != null &&
            !branches.any((b) => b.id == homeBranch && b.view))) {
      return AdminIssue.invalid;
    }
    return null;
  }
}

String generateAdminPassword() {
  final random = Random.secure();
  const groups = [
    'ABCDEFGHJKLMNPQRSTUVWXYZ',
    'abcdefghijkmnopqrstuvwxyz',
    '23456789',
    '!@#%+-_',
  ];
  final alphabet = groups.join();
  final characters = [
    for (final group in groups) group[random.nextInt(group.length)],
    for (var index = groups.length; index < 20; index++)
      alphabet[random.nextInt(alphabet.length)],
  ]..shuffle(random);
  return characters.join();
}
