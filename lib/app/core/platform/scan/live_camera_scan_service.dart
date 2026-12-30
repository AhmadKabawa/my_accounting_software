import 'package:flutter/widgets.dart';

import 'scan_service.dart';

/// A scan service that can show an embedded, continuously reading preview.
abstract interface class LiveCameraScanService implements ScanService {
  /// The preview owns the camera while mounted and releases it when removed.
  Widget buildPreview({
    required ValueChanged<String> onCode,
    required Widget error,
  });
}
