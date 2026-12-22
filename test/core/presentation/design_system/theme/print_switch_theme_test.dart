import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('both switch themes distinguish enabled and disabled selection', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      final track = theme.switchTheme.trackColor!;
      final values = [
        track.resolve({}),
        track.resolve({WidgetState.selected}),
        track.resolve({WidgetState.disabled}),
        track.resolve({WidgetState.disabled, WidgetState.selected}),
      ];
      expect(values.toSet(), hasLength(4));
      final selectedDisabled = values.last!;
      expect(selectedDisabled.a, lessThan(1.0));
      expect(selectedDisabled.withValues(alpha: 1), theme.colorScheme.primary);
    }
  });
}
