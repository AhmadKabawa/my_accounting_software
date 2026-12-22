import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/foundation/product_tasks/product_work_panel_access.dart';

AccessState state(String code) => AccessState(
  status: AccessStatus.ready,
  snapshot: AccessSnapshot(
    userId: 'test',
    username: 'test',
    email: null,
    isSuperAdmin: false,
    roles: [AccessRole(code: code, name: code)],
    permissions: const {},
    branches: const [],
    warehouses: const [],
    posTerminals: const [],
  ),
);

void main() {
  test(
    'release disabled by default; pilot and all-role modes are explicit',
    () {
      expect(
        ProductWorkPanelAccess.enabledFor(state('ACCOUNTANT'), enabled: false),
        isFalse,
      );
      expect(
        ProductWorkPanelAccess.enabledFor(
          state('ACCOUNTANT'),
          enabled: true,
          allRoles: false,
        ),
        isTrue,
      );
      expect(
        ProductWorkPanelAccess.enabledFor(
          state('WAREHOUSE'),
          enabled: true,
          allRoles: false,
        ),
        isFalse,
      );
      expect(
        ProductWorkPanelAccess.enabledFor(
          state('WAREHOUSE'),
          enabled: true,
          allRoles: true,
        ),
        isTrue,
      );
      expect(
        ProductWorkPanelAccess.enabledFor(
          const AccessState(),
          enabled: true,
          allRoles: true,
        ),
        isFalse,
      );
    },
  );
}
