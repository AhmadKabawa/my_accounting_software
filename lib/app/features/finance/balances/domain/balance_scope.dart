import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';

/// Real restricted-user JWT/RLS acceptance is not yet documented for A-76.
/// Do not enable restricted totals via a feature flag or branch guess.
class BalanceScope {
  const BalanceScope(this.snapshot, {this.isCurrent});
  final AccessSnapshot? snapshot;
  final bool Function()? isCurrent;

  static const readPermission = Permission(
    'parties.view|finance.view|accounting.view|reports.view',
  );

  bool get canRead => (isCurrent?.call() ?? true) && snapshot != null &&
      snapshot!.permissions.any((grant) => grant.covers(readPermission));

  bool get verifiedUnrestricted => canRead && snapshot!.isSuperAdmin;
  List<AccessBranch> get branches => canRead
      ? snapshot!.viewableBranches.where((b) => b.id > 0).toList(growable: false)
      : const [];
  bool allowsBranch(int? id) => verifiedUnrestricted &&
      (id == null || id == 0 || id == -1 || branches.any((branch) => branch.id == id));
}
