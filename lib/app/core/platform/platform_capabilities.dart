import 'package:flutter/foundation.dart';

import 'platform_capabilities_stub.dart'
    if (dart.library.io) 'platform_capabilities_io.dart'
    as platform;

/// A platform capability consumed by the network adapter.
abstract interface class RequestSendTimeoutCapability {
  bool get isSupported;
}

/// Runtime-selected implementation supplied by the composition root.
class PlatformRequestSendTimeoutCapability
    implements RequestSendTimeoutCapability {
  const PlatformRequestSendTimeoutCapability();

  @override
  bool get isSupported => platform.supportsRequestSendTimeout;
}

abstract final class PlatformCapabilities {
  static bool get supportsCollapsibleSidebar =>
      platform.supportsCollapsibleSidebar;

  /// Operational editing can be enabled on web and desktop. Layout width
  /// remains a separate UI constraint, so a narrow browser stays read-only.
  static bool get supportsDesktopEditing =>
      kIsWeb ||
      (switch (defaultTargetPlatform) {
        TargetPlatform.windows ||
        TargetPlatform.linux ||
        TargetPlatform.macOS => true,
        _ => false,
      });

  /// Drag-and-drop is enabled on web and desktop, not on touch-only phones.
  static bool get supportsFileDrop => platform.supportsFileDrop;
}
