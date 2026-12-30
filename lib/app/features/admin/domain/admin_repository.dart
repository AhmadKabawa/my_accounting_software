import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';

import 'admin_models.dart';

abstract interface class AdminRepository {
  Future<Either<Failure, PaginatedResult<AdminUser>>> users(AdminQuery query);
  Future<Either<Failure, PaginatedResult<AdminRole>>> roles(AdminQuery query);
  Future<AdminUser> user(String id);
  Future<AdminUser?> userByUsername(String username);
  Future<AdminRole> role(int id);
  Future<List<AdminRole>> roleChoices();
  Future<List<AdminChoice>> branchChoices();
  Future<List<AdminPermission>> permissions();
  Future<AdminParty> party(AdminPartySource source, int partyId);
  Future<String?> provision(AdminProvision draft, String temporaryPassword);
  Future<void> resetPassword(String userId, String temporaryPassword);
  Future<void> saveUser(
    AdminUser original, {
    bool? active,
    Set<int>? roles,
    List<AdminBranchGrant>? branches,
  });
  Future<void> saveRole({
    AdminRole? original,
    required String code,
    required String name,
    required String? description,
    required bool active,
    required Set<int> permissions,
  });
}
