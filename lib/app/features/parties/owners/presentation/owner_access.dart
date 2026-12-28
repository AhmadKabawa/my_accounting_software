import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';

abstract final class OwnerAccess {
  static final read = Permission.anyOf([
    Permissions.owner.transactions, Permissions.accounting.view,
  ]);
  static final write = Permissions.owner.transactions;
  static bool canRead(AccessCubit access) => access.can(read);
  static bool canWrite(AccessCubit access) => access.can(write);
}
