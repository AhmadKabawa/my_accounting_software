// ─── AppSettingsManager: طبقة فوق SharedPreferences ─────────────────────────
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_language.dart';
import 'package:accounting_software/app/core/storage/storage_keys.dart';
import 'package:accounting_software/app/core/storage/storage_service.dart';

class AppSettingsManager {
  final StorageService storage;

  AppSettingsManager({required this.storage});
  bool? _isOnboardedCache;
  // ─── Theme ─────────────────────────────────────────────────────────────────
  Future<void> setThemeMode(ThemeMode mode) async {
    await storage.write<String>(StorageKeys.themeMode, mode.name);
  }

  Future<ThemeMode> getThemeMode() async {
    final mode = await storage.read<String>(StorageKeys.themeMode);
    return ThemeMode.values.firstWhere(
      (e) => e.name == mode,
      orElse: () => ThemeMode.system,
    );
  }

  // ─── Language ──────────────────────────────────────────────────────────────
  Future<void> setLanguage(AppLanguage langCode) async {
    // 'ar', 'en'
    await storage.write<String>(StorageKeys.language, langCode.name);
  }

  Future<AppLanguage> getLanguage() async {
    final code = await storage.read<String>(StorageKeys.language);
    return AppLanguage.fromCode(code);
  }

  // ─── Desktop navigation ───────────────────────────────────────────────────
  Future<void> setSidebarCollapsed(bool collapsed) async {
    await storage.write<bool>(StorageKeys.sidebarCollapsed, collapsed);
  }

  /// null = the user never chose (the caller picks its default).
  Future<bool?> getSidebarCollapsedOrNull() =>
      storage.read<bool>(StorageKeys.sidebarCollapsed);

  Future<bool> getSidebarCollapsed() async =>
      await storage.read<bool>(StorageKeys.sidebarCollapsed) ?? false;

  // ─── List view mode (per screen) ────────────────────────────────────────────
  Future<void> setViewMode(
    String screenId,
    String mode, {
    String? deviceClass,
  }) async {
    await storage.write<String>(
      StorageKeys.viewMode(screenId, deviceClass),
      mode,
    );
  }

  Future<String?> getViewMode(String screenId, {String? deviceClass}) async {
    if (deviceClass == null) {
      return storage.read<String>(StorageKeys.viewMode(screenId));
    }
    final value = await storage.read<String>(
      StorageKeys.viewMode(screenId, deviceClass),
    );
    // Preserve a previous screen-wide preference until the user chooses
    // independently for this device class.
    return value ?? await storage.read<String>(StorageKeys.viewMode(screenId));
  }

  Future<void> setWorkPanelWidth(String userId, String module, String value) =>
      storage.write<String>(StorageKeys.workPanelWidth(userId, module), value);

  Future<String?> getWorkPanelWidth(String userId, String module) =>
      storage.read<String>(StorageKeys.workPanelWidth(userId, module));

  // ─── Sidebar sections ──────────────────────────────────────────────────────
  Future<void> setSidebarOpenSections(Set<String> ids) async {
    await storage.write<String>(
      StorageKeys.sidebarOpenSections,
      (ids.toList()..sort()).join(','),
    );
  }

  Future<Set<String>> getSidebarOpenSections() async {
    final raw = await storage.read<String>(StorageKeys.sidebarOpenSections);
    if (raw == null || raw.isEmpty) return <String>{};
    return raw.split(',').where((id) => id.isNotEmpty).toSet();
  }

  /// Sidebar headings the user folded; the first titled group opens by default.
  Future<void> setSidebarClosedGroups(Set<String> ids) async {
    await storage.write<String>(
      StorageKeys.sidebarClosedGroups,
      (ids.toList()..sort()).join(','),
    );
  }

  Future<Set<String>?> getSidebarClosedGroupsOrNull() async {
    final raw = await storage.read<String>(StorageKeys.sidebarClosedGroups);
    if (raw == null) return null;
    if (raw.isEmpty) return <String>{};
    return raw.split(',').where((id) => id.isNotEmpty).toSet();
  }

  Future<Set<String>> getSidebarClosedGroups() async =>
      await getSidebarClosedGroupsOrNull() ?? <String>{};

  Future<void> setSidebarRailLabels(bool show) async {
    await storage.write<bool>(StorageKeys.sidebarRailLabels, show);
  }

  /// Off by default: the rail shows icons with tooltips.
  Future<bool> getSidebarRailLabels() async =>
      await storage.read<bool>(StorageKeys.sidebarRailLabels) ?? false;

  // ─── Onboarding ────────────────────────────────────────────────────────────
  Future<void> setOnboarded() async {
    await storage.write<bool>(StorageKeys.onboardingKey, true);
    _isOnboardedCache = true;
  }

  Future<bool> isOnboarded() async {
    if (_isOnboardedCache != null) {
      return _isOnboardedCache!;
    }

    _isOnboardedCache = await storage.read<bool>(StorageKeys.onboardingKey);
    return _isOnboardedCache ?? false;
  }
}
