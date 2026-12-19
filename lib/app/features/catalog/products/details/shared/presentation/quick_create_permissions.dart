import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';

abstract final class QuickCreatePermissions {
  static Permission permissionFor(QuickCreateKind kind) => switch (kind) {
    QuickCreateKind.productType => Permissions.masterData.manage,
    QuickCreateKind.brand => Permissions.masterData.manage,
    QuickCreateKind.category => Permissions.masterData.manage,
    QuickCreateKind.color => Permissions.masterData.manage,
    QuickCreateKind.country => Permissions.masterData.manage,
    QuickCreateKind.gender => Permissions.masterData.manage,
    QuickCreateKind.unit => Permissions.masterData.manage,
    QuickCreateKind.ageGroup => Permissions.masterData.manage,
    QuickCreateKind.season => Permissions.masterData.manage,
    QuickCreateKind.collection => Permissions.masterData.manage,
    QuickCreateKind.sport => Permissions.masterData.manage,
    QuickCreateKind.tag => Permissions.masterData.manage,
    QuickCreateKind.material => Permissions.masterData.manage,
    QuickCreateKind.fabricType => Permissions.masterData.manage,
    QuickCreateKind.careInstruction => Permissions.masterData.manage,
  };

  static bool canQuickCreate(QuickCreateKind kind) {
    if (!sl.isRegistered<AccessCubit>()) return false;
    return sl<AccessCubit>().can(permissionFor(kind));
  }
}
