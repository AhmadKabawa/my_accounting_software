import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';

/// Provides the same table surface and in-body spacing for each sales tab.
class SalesUnitsTableFrame extends StatelessWidget {
  const SalesUnitsTableFrame({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.ui.theme.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: context.ui.radius.md,
      ),
      child: Padding(
        padding: context.ui.padding.all(AppSpacing.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.ui.spacing.sm,
          children: children,
        ),
      ),
    );
  }
}
