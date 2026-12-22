import 'package:flutter/material.dart';

SwitchThemeData buildSwitchTheme({required ColorScheme colorScheme}) {
  final colors = colorScheme;
  return SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith((states) {
      final selected = states.contains(WidgetState.selected);
      final disabled = states.contains(WidgetState.disabled);
      if (selected) {
        return disabled
            ? colors.primary.withValues(alpha: 0.6)
            : colors.onPrimary;
      }
      return disabled
          ? colors.onSurface.withValues(alpha: 0.38)
          : colors.outline;
    }),
    trackColor: WidgetStateProperty.resolveWith((states) {
      final selected = states.contains(WidgetState.selected);
      final disabled = states.contains(WidgetState.disabled);
      if (selected) {
        return disabled
            ? colors.primary.withValues(alpha: 0.26)
            : colors.primary;
      }
      return disabled
          ? colors.onSurface.withValues(alpha: 0.12)
          : colors.surfaceContainerHighest;
    }),
    trackOutlineColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return Colors.transparent;
      return states.contains(WidgetState.disabled)
          ? colors.onSurface.withValues(alpha: 0.12)
          : colors.outline;
    }),
  );
}
