import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';

/// Responsive card projection for relationship rows on phone layouts.
class ProductTypeLinkCards<T> extends StatelessWidget {
  const ProductTypeLinkCards({
    super.key,
    required this.rows,
    required this.itemBuilder,
  });

  final List<T> rows;
  final Widget Function(BuildContext context, T item) itemBuilder;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final item in rows) ...[
        itemBuilder(context, item),
        context.ui.spacing.gap(AppSpacing.sm),
      ],
    ],
  );
}
