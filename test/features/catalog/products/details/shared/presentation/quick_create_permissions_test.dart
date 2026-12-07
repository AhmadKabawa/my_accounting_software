import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_create_permissions.dart';

void main() {
  test('every quick-create kind requires masterdata.manage', () {
    for (final kind in QuickCreateKind.values) {
      expect(
        QuickCreatePermissions.permissionFor(kind),
        Permissions.masterData.manage,
        reason: 'Unexpected permission for ${kind.name}',
      );
    }
  });
}
