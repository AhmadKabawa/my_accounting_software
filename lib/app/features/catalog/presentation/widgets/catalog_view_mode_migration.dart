import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';

// [catalogD:begin]
/// One-time compatibility copy for renamed catalog list view preferences.
/// It never overwrites a preference already saved under the canonical id.
class CatalogViewModeMigration extends StatefulWidget {
  const CatalogViewModeMigration({
    super.key,
    required this.oldScreenId,
    required this.newScreenId,
    required this.child,
  });

  final String oldScreenId;
  final String newScreenId;
  final Widget child;

  @override
  State<CatalogViewModeMigration> createState() =>
      _CatalogViewModeMigrationState();
}

class _CatalogViewModeMigrationState extends State<CatalogViewModeMigration> {
  late final Future<void> _migration;

  @override
  void initState() {
    super.initState();
    _migration = _migrate();
  }

  Future<void> _migrate() async {
    try {
      final settings = sl<AppSettingsManager>();
      for (final deviceClass in const ['mobile', 'tablet', 'desktop']) {
        final current = await settings.getViewMode(
          widget.newScreenId,
          deviceClass: deviceClass,
        );
        if (current != null) continue;
        final previous = await settings.getViewMode(
          widget.oldScreenId,
          deviceClass: deviceClass,
        );
        if (previous != null) {
          await settings.setViewMode(
            widget.newScreenId,
            previous,
            deviceClass: deviceClass,
          );
        }
      }
    } catch (_) {
      // A view preference is non-critical; the list still opens with its
      // normal device default if local storage is unavailable.
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _migration,
    builder: (context, snapshot) => snapshot.connectionState ==
            ConnectionState.done
        ? widget.child
        : const SizedBox.shrink(),
  );
}
// [catalogD:end]
