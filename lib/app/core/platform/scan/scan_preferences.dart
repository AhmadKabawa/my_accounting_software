import 'package:shared_preferences/shared_preferences.dart';

/// Per-screen, per-device barcode settings. Storage failures keep defaults.
abstract final class ScanPreferences {
  static String _key(String screen, String name) => 'scan.$screen.$name';

  static Future<({bool enabled, bool cameraOpen})> read(String screen) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (
        enabled: prefs.getBool(_key(screen, 'enabled')) ?? true,
        cameraOpen: prefs.getBool(_key(screen, 'camera')) ?? false,
      );
    } on Exception {
      return (enabled: true, cameraOpen: false);
    }
  }

  static Future<void> write(
    String screen, {
    required bool enabled,
    required bool cameraOpen,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key(screen, 'enabled'), enabled);
      await prefs.setBool(_key(screen, 'camera'), cameraOpen);
    } on Exception {
      // The in-memory choice still applies for this session.
    }
  }
}
