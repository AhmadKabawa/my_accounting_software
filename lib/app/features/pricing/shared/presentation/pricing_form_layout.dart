import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';

/// Two related fields side by side when there is room, stacked otherwise.
class PricingFieldRow extends StatelessWidget {
  const PricingFieldRow({super.key, required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final gap = context.ui.spacing.md;
      final minimum =
          AppComponentSize.compactContentMinWidth.of(context) * 2 + gap;
      if (constraints.maxWidth < minimum) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gap,
          children: [first, second],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: gap,
        children: [
          Expanded(child: first),
          Expanded(child: second),
        ],
      );
    },
  );
}
