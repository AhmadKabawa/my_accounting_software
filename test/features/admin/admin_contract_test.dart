import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/features/admin/data/admin_repository_impl.dart';
import 'package:accounting_software/app/features/admin/domain/admin_models.dart';

void main() {
  const cashier = AdminRole(1, 'CASHIER', 'Cashier', system: true);
  const admin = AdminRole(2, 'SUPER_ADMIN', 'Administrator', system: true);
  AdminIssue? validate(
    List<AdminRole> roles,
    List<AdminBranchGrant> grants, {
    bool owner = false,
    bool superUser = false,
  }) =>
      AdminProvision(
        username: 'cashier',
        name: '',
        partyId: 4,
        roles: roles,
        branches: grants,
      ).validate(
        isSuper: superUser,
        owner: owner,
        activeBranches: {1},
        activeRoles: {1, 2},
      );

  test('branch and role requirements cover owner and global assignments', () {
    const view = AdminBranchGrant(1);
    expect(validate([cashier], [view]), isNull);
    expect(validate([cashier], []), AdminIssue.invalid);
    expect(validate([cashier], [view, view]), AdminIssue.invalid);
    expect(
      validate([cashier], [const AdminBranchGrant(2)]),
      AdminIssue.invalid,
    );
    expect(
      validate(
        [cashier],
        [const AdminBranchGrant(1, view: false, operate: true)],
      ),
      AdminIssue.invalid,
    );
    expect(validate([cashier], [view], owner: true), AdminIssue.invalid);
    expect(validate([admin], [], owner: true, superUser: true), isNull);
    expect(validate([admin], [view]), AdminIssue.invalid);
    expect(validate([], [view]), AdminIssue.invalid);
  });

  test(
    'account query filters before pagination and uses stable server order',
    () {
      final request = AdminRepositoryImpl.userQuery(
        const AdminQuery(
          search: 'a.b',
          role: 1,
          branch: 2,
          active: true,
          ascending: false,
        ),
      );
      expect(request['order'], 'username.desc.nullslast,id.asc');
      expect(request['role_filter.role_id'], 'eq.1');
      expect(request['branch_filter.branch_id'], 'eq.2');
      expect(request['branch_filter.can_view'], 'eq.true');
      expect(request['is_active'], 'eq.true');
      expect(request['or'], contains('name_filter.not.is.null'));
    },
  );

  test(
    'missing atomic endpoint and rejected or uncertain operations remain distinct',
    () {
      expect(
        AdminRepositoryImpl.error(
          ApiException.notFound(errorCode: 'PGRST202'),
          write: true,
        ),
        AdminIssue.unavailable,
      );
      expect(
        AdminRepositoryImpl.error(
          ApiException.badRequest(errorCode: 'FLAG_UPDATE_FAILED'),
          write: true,
        ),
        AdminIssue.flagFailed,
      );
      expect(
        AdminRepositoryImpl.error(
          ApiException.conflict(errorCode: '40001'),
          write: true,
        ),
        AdminIssue.conflict,
      );
      expect(
        AdminRepositoryImpl.error(
          ApiException.badRequest(errorCode: 'PROVISION_UNCERTAIN'),
          write: true,
        ),
        AdminIssue.uncertain,
      );
      expect(
        AdminRepositoryImpl.error(ApiException.timeout(), write: true),
        AdminIssue.uncertain,
      );
    },
  );
}
