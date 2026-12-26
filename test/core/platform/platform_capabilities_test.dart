import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/platform/platform_capabilities.dart';

void main() {
  group('PlatformCapabilities', () {
    test('native adapters support Dio request send timeouts', () {
      // flutter test runs on the Dart VM, which selects the dart:io adapter.
      expect(const PlatformRequestSendTimeoutCapability().isSupported, isTrue);
    });

    test('collapsible sidebar is a layout capability', () {
      expect(PlatformCapabilities.supportsCollapsibleSidebar, isTrue);
    });

    test('desktop editing excludes native phones', () {
      final previous = debugDefaultTargetPlatformOverride;
      try {
        for (final platform in TargetPlatform.values) {
          debugDefaultTargetPlatformOverride = platform;
          expect(
            PlatformCapabilities.supportsDesktopEditing,
            kIsWeb || [TargetPlatform.windows, TargetPlatform.linux,
              TargetPlatform.macOS].contains(platform),
            reason: platform.name,
          );
        }
      } finally {
        debugDefaultTargetPlatformOverride = previous;
      }
    });

    test('desktop VM supports file drop', () {
      // flutter test runs on the Dart VM; phone adapters explicitly disable it.
      expect(PlatformCapabilities.supportsFileDrop, isTrue);
    });
  });
}
