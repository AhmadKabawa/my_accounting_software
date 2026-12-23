import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';

enum WorkPanelMode { action, history, readOnly }

enum WorkPanelWidth { compact, normal, wide }

enum WorkPanelSaveMode { immediate, draft, readOnly }

/// The scope is opaque to Core; the feature's typed resolver owns its meaning.
class WorkPanelRequest<T> {
  const WorkPanelRequest({
    required this.module,
    required this.productId,
    required this.scope,
    required this.mode,
  });
  final String module;
  final int productId;
  final T scope;
  final WorkPanelMode mode;
}

class WorkPanelController<T> extends ChangeNotifier {
  WorkPanelController({AppSettingsManager? settings, String? userId})
    : _settings = settings,
      _userId = userId;

  final AppSettingsManager? _settings;
  final String? _userId;
  WorkPanelRequest<T>? _request;
  WorkPanelRequest<T>? get request => _request;
  WorkPanelWidth _width = WorkPanelWidth.normal;
  WorkPanelWidth get width => _width;
  double? _customWidth;
  double? get customWidth => _customWidth;
  bool _maximized = false;
  bool get maximized => _maximized;
  bool _dirty = false;
  bool get dirty => _dirty;
  bool _confirmingClose = false;
  bool get confirmingClose => _confirmingClose;
  bool _disposed = false;
  int _revision = 0;

  /// Explicit open only. A dirty panel is never implicitly replaced.
  bool open(String module, int productId, T scope, WorkPanelMode mode) {
    if (_dirty) return false;
    _request = WorkPanelRequest(
      module: module,
      productId: productId,
      scope: scope,
      mode: mode,
    );
    _width = WorkPanelWidth.normal;
    _customWidth = null;
    _maximized = false;
    _confirmingClose = false;
    notifyListeners();
    unawaited(_restore(module, ++_revision));
    return true;
  }

  void setDirty(bool value) {
    if (_dirty == value) return;
    _dirty = value;
    if (!value) _confirmingClose = false;
    notifyListeners();
  }

  bool requestClose() {
    if (_dirty) {
      _confirmingClose = true;
      notifyListeners();
      return false;
    }
    close();
    return true;
  }

  void keepEditing() {
    _confirmingClose = false;
    notifyListeners();
  }

  void close() {
    ++_revision;
    _request = null;
    _dirty = false;
    _confirmingClose = false;
    _maximized = false;
    notifyListeners();
  }

  void toggleMaximized() {
    _maximized = !_maximized;
    notifyListeners();
  }

  void setWidth(WorkPanelWidth value) {
    ++_revision;
    _width = value;
    _customWidth = null;
    notifyListeners();
    persistWidth();
  }

  void resize(double pixels) {
    ++_revision;
    _customWidth = pixels;
    notifyListeners();
  }

  void persistWidth() {
    final module = _request?.module;
    final settings = _settings;
    final userId = _userId;
    if (module != null && settings != null && userId != null) {
      unawaited(
        settings
            .setWorkPanelWidth(
              userId,
              module,
              _customWidth?.toString() ?? _width.name,
            )
            .catchError((Object _) {}),
      );
    }
  }

  Future<void> _restore(String module, int revision) async {
    final settings = _settings;
    final userId = _userId;
    if (settings == null || userId == null) return;
    try {
      final value = await settings.getWorkPanelWidth(userId, module);
      if (_disposed || revision != _revision || _request?.module != module)
        return;
      for (final preset in WorkPanelWidth.values) {
        if (preset.name == value) _width = preset;
      }
      final custom = double.tryParse(value ?? '');
      _customWidth = custom != null && custom.isFinite && custom > 0
          ? custom
          : null;
      notifyListeners();
    } catch (_) {
      // Preferences are optional; an inaccessible store cannot block work.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
