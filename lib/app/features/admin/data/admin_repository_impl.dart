import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/env_config.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/dio/sensitive_request.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';

import '../domain/admin_models.dart';
import '../domain/admin_repository.dart';
import 'admin_rows.dart';

class AdminRepositoryImpl implements AdminRepository {
  const AdminRepositoryImpl(this.api);
  final IApiClient api;
  static const _users = AppEndpoint('/rest/v1/users');
  static const _roles = AppEndpoint('/rest/v1/roles');
  static const _branches = AppEndpoint('/rest/v1/branches');
  static const _permissions = AppEndpoint('/rest/v1/permissions');
  static const _employees = AppEndpoint('/rest/v1/employees');
  static const _owners = AppEndpoint('/rest/v1/owners');
  static const _provision = AppEndpoint('/functions/v1/provision-user');
  static const _reset = AppEndpoint('/functions/v1/reset-password');
  static const _saveUser = AppEndpoint('/rest/v1/rpc/admin_save_user_access');
  static const _saveRole = AppEndpoint('/rest/v1/rpc/admin_save_role_policy');

  static Map<String, dynamic> userQuery(AdminQuery query) {
    final term = PostgrestValue.escapeLike(query.search.trim());
    final order = query.sort == AdminSort.code ? 'username' : 'created_at';
    return {
      'select': [
        adminUserFields,
        if (term.isNotEmpty) 'name_filter:employees(party:parties())',
        if (query.role != null) 'role_filter:user_roles()',
        if (query.branch != null) 'branch_filter:user_branch_access()',
      ].join(','),
      'order': '$order.${query.ascending ? 'asc' : 'desc'}.nullslast,id.asc',
      if (term.isNotEmpty) ...{
        'name_filter.party.name': 'ilike."*$term*"',
        'name_filter.party': 'not.is.null',
        'or': '(username.ilike."*$term*",name_filter.not.is.null)',
      },
      if (query.active != null) 'is_active': 'eq.${query.active}',
      if (query.role != null) ...{
        'role_filter.role_id': 'eq.${query.role}',
        'role_filter': 'not.is.null',
      },
      if (query.branch != null) ...{
        'branch_filter.branch_id': 'eq.${query.branch}',
        'branch_filter.can_view': 'eq.true',
        'branch_filter': 'not.is.null',
      },
    };
  }

  @override
  Future<Either<Failure, PaginatedResult<AdminUser>>> users(
    AdminQuery query,
  ) async => (await api.getPaginated<AdminUser>(
    _users,
    fromJson: adminUserRow,
    queryParameters: userQuery(query),
    page: query.page,
    limit: query.pageSize,
  )).toEither();

  @override
  Future<Either<Failure, PaginatedResult<AdminRole>>> roles(
    AdminQuery query,
  ) async {
    final term = PostgrestValue.escapeLike(query.search.trim());
    final order = query.sort == AdminSort.code ? 'code' : 'name';
    return (await api.getPaginated<AdminRole>(
      _roles,
      fromJson: adminRoleRow,
      queryParameters: {
        'select': adminRoleFields,
        'order': '$order.${query.ascending ? 'asc' : 'desc'},id.asc',
        if (term.isNotEmpty)
          'or': '(code.ilike."*$term*",name.ilike."*$term*")',
        if (query.active != null) 'is_active': 'eq.${query.active}',
      },
      page: query.page,
      limit: query.pageSize,
    )).toEither();
  }

  Future<List<T>> _read<T>(
    AppEndpoint endpoint,
    Map<String, dynamic> query,
    T Function(Map<String, dynamic>) decode,
  ) async {
    final all = <T>[];
    for (var page = 1; ; page++) {
      final result = _value(
        await api.getPaginated<T>(
          endpoint,
          fromJson: decode,
          queryParameters: query,
          page: page,
          limit: 100,
        ),
      );
      all.addAll(result.items);
      if (!result.hasNextPage) return List.unmodifiable(all);
    }
  }

  T _value<T>(ApiResult<T> result) => switch (result) {
    ApiSuccess<T>(:final data) => data,
    ApiFailure<T>(:final exception) => throw error(exception),
  };

  Future<T?> _one<T>(
    AppEndpoint endpoint,
    Map<String, dynamic> query,
    T Function(Map<String, dynamic>) decode,
  ) async {
    final rows = _value(
      await api.get<List<T>>(
        endpoint,
        queryParameters: {...query, 'limit': '2'},
        fromJsonList: (rows) =>
            rows.cast<Map<String, dynamic>>().map(decode).toList(),
      ),
    );
    if (rows.length > 1) throw AdminIssue.conflict;
    return rows.firstOrNull;
  }

  @override
  Future<AdminUser> user(String id) async =>
      await _one(_users, {
        'select': adminUserFields,
        'id': 'eq.$id',
      }, adminUserRow) ??
      (throw AdminIssue.missing);

  @override
  Future<AdminUser?> userByUsername(String username) => _one(_users, {
    'select': adminUserFields,
    'username': 'eq.$username',
  }, adminUserRow);

  @override
  Future<AdminRole> role(int id) async =>
      await _one(_roles, {
        'select': '$adminRoleFields,role_permissions(permission_id)',
        'id': 'eq.$id',
      }, adminRoleRow) ??
      (throw AdminIssue.missing);

  @override
  Future<List<AdminRole>> roleChoices() => _read(_roles, {
    'select':
        '$adminRoleFields,role_permissions(permission_id,permissions(code))',
    'order': 'name.asc,id.asc',
  }, adminRoleRow);

  @override
  Future<List<AdminChoice>> branchChoices() => _read(
    _branches,
    {'select': 'id,code,name,is_active', 'order': 'name.asc,id.asc'},
    (j) => AdminChoice(
      j['id'] as int,
      j['code'] as String,
      j['name'] as String,
      active: j['is_active'] as bool,
    ),
  );

  @override
  Future<List<AdminPermission>> permissions() => _read(
    _permissions,
    {
      'select': 'id,code,name,module,description',
      'order': 'module.asc,code.asc,id.asc',
    },
    (j) => AdminPermission(
      j['id'] as int,
      j['code'] as String,
      j['name'] as String,
      j['module'] as String,
      j['description'] as String?,
    ),
  );

  @override
  Future<AdminParty> party(AdminPartySource source, int partyId) async {
    final record = await _one(
      source == AdminPartySource.owner ? _owners : _employees,
      {
        'select': 'party:parties(id,name,is_active,employees(users(id)))',
        'party_id': 'eq.$partyId',
        'is_active': 'eq.true',
      },
      (record) => record['party'] as Map<String, dynamic>?,
    );
    if (record == null ||
        record['id'] != partyId ||
        record['is_active'] != true)
      throw AdminIssue.missing;
    final accounts = [
      for (final employee in adminMaps(record['employees']))
        for (final user in adminMaps(employee['users'])) user['id'] as String,
    ];
    return AdminParty(
      partyId,
      record['name'] as String,
      accountId: accounts.firstOrNull,
    );
  }

  Future<Map<String, dynamic>> _secretPost(
    AppEndpoint endpoint,
    Map<String, dynamic> data,
  ) async {
    final result = await api.post<Map<String, dynamic>>(
      endpoint,
      data: data,
      options: Options(
        followRedirects: false,
        extra: {sensitiveRequestKey: true},
      ),
    );
    if (result case ApiFailure(:final exception)) {
      throw error(exception, write: true);
    }
    final reply = (result as ApiSuccess<Map<String, dynamic>>).data;
    if (reply['ok'] != true) throw AdminIssue.uncertain;
    return reply;
  }

  @override
  Future<String?> provision(
    AdminProvision draft,
    String temporaryPassword,
  ) async {
    if (EnvConfig.loginEmailDomain != 'store.local') {
      throw AdminIssue.unavailable;
    }
    final response = await _secretPost(_provision, {
      'username': draft.username,
      'temp_password': temporaryPassword,
      if (draft.partyId case final id?)
        'party_id': id
      else
        'full_name': draft.name.trim(),
      'role_codes': draft.roles.map((r) => r.code).toList(),
      'branches': draft.branches.map(adminGrantPayload).toList(),
      if (draft.email.trim().isNotEmpty) 'email': draft.email.trim(),
      if (draft.phone.trim().isNotEmpty) 'phone': draft.phone.trim(),
      if (draft.job.trim().isNotEmpty) 'job_title': draft.job.trim(),
      'home_branch_id': ?draft.homeBranch,
    });
    final id = response['user_id'];
    return id is String && adminUserId.hasMatch(id) ? id : null;
  }

  @override
  Future<void> resetPassword(String userId, String temporaryPassword) async {
    await _secretPost(_reset, {
      'user_id': userId,
      'temp_password': temporaryPassword,
    });
  }

  Future<void> _atomic(AppEndpoint endpoint, Map<String, dynamic> data) async {
    final result = await api.post<Map<String, dynamic>>(endpoint, data: data);
    if (result case ApiFailure(:final exception)) {
      throw error(exception, write: true);
    }
  }

  @override
  Future<void> saveUser(
    AdminUser original, {
    bool? active,
    Set<int>? roles,
    List<AdminBranchGrant>? branches,
  }) => _atomic(_saveUser, {
    'p_user_id': original.id,
    'p_expected': {
      'is_active': original.active,
      'role_ids': original.roles.map((role) => role.id).toList()..sort(),
      'branches':
          (original.branches.toList()..sort((a, b) => a.id.compareTo(b.id)))
              .map(adminGrantPayload)
              .toList(),
    },
    'p_is_active': ?active,
    if (roles != null) 'p_role_ids': roles.toList(),
    if (branches != null)
      'p_branches': branches.map(adminGrantPayload).toList(),
  });

  @override
  Future<void> saveRole({
    AdminRole? original,
    required String code,
    required String name,
    required String? description,
    required bool active,
    required Set<int> permissions,
  }) => _atomic(_saveRole, {
    'p_role_id': original?.id,
    'p_expected': original == null
        ? null
        : {
            'name': original.name,
            'description': original.description,
            'is_active': original.active,
            'permission_ids': original.permissions.toList()..sort(),
          },
    'p_code': code,
    'p_name': name,
    'p_description': description,
    'p_is_active': active,
    'p_permission_ids': permissions.toList(),
  });

  static AdminIssue error(Object exception, {bool write = false}) {
    if (exception is! ApiException) {
      return write ? AdminIssue.uncertain : AdminIssue.failed;
    }
    return switch (exception.errorCode) {
      'PERMISSION_DENIED' || 'UNAUTHENTICATED' || 'ERP16' => AdminIssue.denied,
      'NOT_FOUND' || 'P0002' => AdminIssue.missing,
      'PGRST202' || '42883' => AdminIssue.unavailable,
      '40001' || '23505' => AdminIssue.conflict,
      'USERNAME_TAKEN' => AdminIssue.usernameTaken,
      'BAD_USERNAME' => AdminIssue.badUsername,
      'WEAK_PASSWORD' => AdminIssue.weakPassword,
      'FLAG_UPDATE_FAILED' => AdminIssue.flagFailed,
      'PROVISION_UNCERTAIN' => AdminIssue.uncertain,
      'BAD_REQUEST' || 'ERP22' => AdminIssue.invalid,
      'AUTH_CREATE_FAILED' ||
      'AUTH_UPDATE_FAILED' ||
      'PROVISION_FAILED' => AdminIssue.failed,
      _ => switch (exception.type) {
        ApiExceptionType.unauthorized ||
        ApiExceptionType.forbidden => AdminIssue.denied,
        ApiExceptionType.notFound =>
          write ? AdminIssue.unavailable : AdminIssue.missing,
        ApiExceptionType.conflict => AdminIssue.conflict,
        _ => write ? AdminIssue.uncertain : AdminIssue.failed,
      },
    };
  }
}
