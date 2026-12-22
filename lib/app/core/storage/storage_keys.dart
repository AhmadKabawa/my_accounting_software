import 'package:accounting_software/app/core/storage/storage_key.dart';

class StorageKeys {
  StorageKeys._();

  static const StorageKey themeMode = StorageKey('theme_mode');
  static const StorageKey language = StorageKey('language');
  static const StorageKey isLoggedIn = StorageKey('is_logged_in');
  static const StorageKey userData = StorageKey('user_data');
  static const StorageKey settings = StorageKey('app_settings');
  static const StorageKey printTemplateCache = StorageKey(
    'print.template_cache.v1',
  );
  static const StorageKey printRoleSettings = StorageKey(
    'print.role_settings.v1',
  );
  static const StorageKey onboardingKey = StorageKey('onboarding_completed');
  static const StorageKey sidebarCollapsed = StorageKey('sidebar_collapsed');
  static const StorageKey cat02VariantNewUnit = StorageKey(
    'cat02.variant.new_unit_id',
  );

  /// Per-screen and per-device view mode (table/cards/grid).
  /// Omitting [deviceClass] keeps access to the legacy screen-only key.
  static StorageKey viewMode(String screenId, [String? deviceClass]) =>
      StorageKey(
        deviceClass == null
            ? 'view_mode.$screenId'
            : 'view_mode.$screenId.$deviceClass',
      );

  /// Per-user, per-module width preference; never use an anonymous global key.
  static StorageKey workPanelWidth(String userId, String module) =>
      StorageKey('work_panel.width.$userId.$module');

  /// Open sidebar sections (comma-separated ids).
  static const StorageKey sidebarOpenSections = StorageKey(
    'sidebar_open_sections',
  );

  /// Sidebar headings the user folded (comma-separated ids).
  static const StorageKey sidebarClosedGroups = StorageKey(
    'sidebar_closed_groups',
  );

  /// Whether the module rail shows a short name under each icon.
  static const StorageKey sidebarRailLabels = StorageKey('sidebar_rail_labels');
  static const StorageKey tokenKey = StorageKey('auth_token');
  static const StorageKey accessToken = StorageKey('auth_token');
  static const StorageKey refreshToken = StorageKey('refreshToken');
  static const StorageKey userId = StorageKey('userId');
}
