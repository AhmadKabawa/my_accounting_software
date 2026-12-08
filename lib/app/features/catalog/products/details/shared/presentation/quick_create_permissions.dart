import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';

abstract final class QuickCreatePermissions {
  static Permission permissionFor(QuickCreateKind kind) => switch (kind) {
    QuickCreateKind.productType => Permissions.catalog.manage,
    QuickCreateKind.brand => Permissions.catalog.manage,
    QuickCreateKind.category => Permissions.catalog.manage,
    QuickCreateKind.color => Permissions.catalog.manage,
    QuickCreateKind.country => Permissions.catalog.manage,
    QuickCreateKind.gender => Permissions.catalog.manage,
    QuickCreateKind.unit => Permissions.catalog.manage,
    QuickCreateKind.ageGroup => Permissions.catalog.manage,
    QuickCreateKind.season => Permissions.catalog.manage,
    QuickCreateKind.collection => Permissions.catalog.manage,
    QuickCreateKind.sport => Permissions.catalog.manage,
    QuickCreateKind.tag => Permissions.catalog.manage,
    QuickCreateKind.material => Permissions.catalog.manage,
    QuickCreateKind.fabricType => Permissions.catalog.manage,
    QuickCreateKind.careInstruction => Permissions.catalog.manage,
  };

  static bool canQuickCreate(QuickCreateKind kind) {
    if (!sl.isRegistered<AccessCubit>()) return false;
    return sl<AccessCubit>().can(permissionFor(kind));
  }
}
