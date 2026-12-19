import 'dart:async';

import 'package:flutter/material.dart';

class ProductDetailsAnchorScheduler {
  int _generation = 0;

  void reset() => _generation++;

  void schedule({
    required String? anchor,
    required Map<String, GlobalKey> anchorKeys,
    required Map<String, GlobalKey> fieldAnchorKeys,
    required bool Function() isMounted,
  }) {
    if (anchor == null || anchor.isEmpty) {
      _generation++;
      return;
    }
    final generation = ++_generation;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        _resolve(
          anchor: anchor,
          anchorKeys: anchorKeys,
          fieldAnchorKeys: fieldAnchorKeys,
          isMounted: isMounted,
          generation: generation,
        ),
      );
    });
  }

  Future<void> _resolve({
    required String anchor,
    required Map<String, GlobalKey> anchorKeys,
    required Map<String, GlobalKey> fieldAnchorKeys,
    required bool Function() isMounted,
    required int generation,
  }) async {
    final elapsed = Stopwatch()..start();
    while (isMounted() &&
        generation == _generation &&
        elapsed.elapsed < const Duration(seconds: 3)) {
      final target =
          (anchorKeys[anchor] ?? fieldAnchorKeys[anchor])?.currentContext;
      if (target != null) {
        await Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 250),
          alignment: 0.08,
        );
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 80));
      await WidgetsBinding.instance.endOfFrame;
    }
  }
}
