import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';

/// Resolved visuals of the matrix editor (sizes, fills, borders) for the
/// current context. Everything comes from tokens and the theme, so the look
/// is restyled from the design system only.
class MatrixStyle {
  MatrixStyle(this.context) : _colors = context.ui.theme.colors;

  final BuildContext context;
  final ColorScheme _colors;

  double get cellWidth => AppComponentSize.matrixCellWidth.of(context);
  double get headerWidth => AppComponentSize.matrixHeaderWidth.of(context);
  double get rowHeight => AppComponentSize.matrixRowHeight.of(context);

  /// The frame around a cell: selection fill, scan cursor, validation error.
  BoxDecoration frame({
    required bool selected,
    required bool cursor,
    required bool error,
  }) {
    final Color? borderColor = error
        ? _colors.error
        : (cursor || selected ? _colors.primary : null);
    return BoxDecoration(
      color: selected ? _colors.primaryContainer : null,
      borderRadius: context.ui.radius.sm,
      border: borderColor == null
          ? null
          : Border.all(
              color: borderColor,
              width: AppBorderWidth.thick.of(context),
            ),
    );
  }

  /// A cell that is not produced.
  BoxDecoration get disabledFrame => BoxDecoration(
    color: _colors.surfaceContainerHighest,
    borderRadius: context.ui.radius.sm,
  );

  /// Header and row separators.
  Border get rowDivider => Border(
    bottom: BorderSide(
      color: _colors.outlineVariant,
      width: AppBorderWidth.thin.of(context),
    ),
  );

  Color get mutedText => _colors.onSurfaceVariant;
  Color get errorText => _colors.error;
}
