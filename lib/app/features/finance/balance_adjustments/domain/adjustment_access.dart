import 'package:accounting_software/app/core/access/permission.dart';

abstract final class AdjustmentAccess {
  static const read = Permission(
    'accounting.view|parties.view|balance.adjust|finance.view',
  );
  static const manage = Permission('balance.adjust');
  static const readParties = Permission('parties.view');
}
