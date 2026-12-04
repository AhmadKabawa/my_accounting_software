// components/chip_theme.dart
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';

@immutable
class AppChipSelectionColors {
  const AppChipSelectionColors({
    required this.border,
    required this.background,
    required this.foreground,
    required this.checkmark,
  });

  factory AppChipSelectionColors.from(ColorScheme colors) =>
      AppChipSelectionColors(
        border: colors.primary,
        background: colors.primaryContainer,
        foreground: colors.onPrimaryContainer,
        checkmark: colors.onPrimaryContainer,
      );

  final Color border;
  final Color background;
  final Color foreground;
  final Color checkmark;
}

/// Resolve the shared chip palette without exposing its class name to features.
AppChipSelectionColors appChipSelectionPalette(ColorScheme colors) =>
    AppChipSelectionColors.from(colors);

/// One selected-state palette shared by chips, list selection and checkboxes.
ChipThemeData buildChipTheme({
  required ColorScheme colorScheme,
  required TextTheme textTheme,
}) {
  final selected = AppChipSelectionColors.from(colorScheme);
  return ChipThemeData(
    shape: const StadiumBorder(),
    side: BorderSide(
      color: colorScheme.outlineVariant,
      width: AppBorderWidth.thin.mobile,
    ),
    disabledColor: colorScheme.onSurface.withValues(alpha: 0.1),
    labelStyle: textTheme.labelMedium?.copyWith(color: colorScheme.onSurface),
    secondaryLabelStyle: textTheme.labelMedium?.copyWith(
      color: selected.foreground,
    ),
    selectedColor: selected.background,
    padding: EdgeInsets.symmetric(
      horizontal: AppSpacing.smMd.mobile,
      vertical: AppSpacing.sm.mobile,
    ),
    checkmarkColor: selected.checkmark,
  );
}
