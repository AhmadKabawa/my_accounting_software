// components/checkbox_theme.dart
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/components/chip_theme.dart';

CheckboxThemeData buildCheckboxTheme({required ColorScheme colorScheme}) {
  final selected = AppChipSelectionColors.from(colorScheme);
  return CheckboxThemeData(
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.xs.mobile),
    ),
    side: WidgetStateBorderSide.resolveWith((states) {
      final isSelected = states.contains(WidgetState.selected);
      return BorderSide(
        color: isSelected ? selected.border : colorScheme.outlineVariant,
        width: AppBorderWidth.thick.mobile,
      );
    }),
    checkColor: WidgetStateProperty.all(selected.checkmark),
    fillColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return selected.background;
      return colorScheme.surface;
    }),
  );
}
