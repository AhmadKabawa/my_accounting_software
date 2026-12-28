import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';

abstract final class StatementAccess {
  static const read = Permission(
    'parties.view|accounting.view|finance.view|reports.view',
  );
  static bool canRead(AccessSnapshot? snapshot) =>
      snapshot != null &&
      snapshot.isSuperAdmin &&
      snapshot.permissions.any((permission) => permission.covers(read));

  static const readAdvances = Permission(
    'finance.payments|finance.view|accounting.view|parties.view',
  );
  static const applyAdvance = Permission('finance.payments');
}
