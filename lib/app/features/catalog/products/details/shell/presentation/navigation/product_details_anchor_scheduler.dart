import 'package:flutter/material.dart';

class ProductDetailsAnchorScheduler {
  String? _lastScheduledAnchor;

  void reset() => _lastScheduledAnchor = null;

  void schedule({
    required String? anchor,
    required Map<String, GlobalKey> anchorKeys,
    required bool Function() isMounted,
  }) {
    if (anchor == null || anchor.isEmpty) {
      _lastScheduledAnchor = null;
      return;
    }
    if (anchor == _lastScheduledAnchor) return;
    _lastScheduledAnchor = anchor;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = anchorKeys[anchor]?.currentContext;
      if (isMounted() && target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 250),
          alignment: 0.08,
        );
      }
    });
  }
}
