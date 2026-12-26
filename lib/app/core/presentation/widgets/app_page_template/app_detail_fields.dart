import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

class AppDetailField {
  const AppDetailField(this.label, this.value);
  final AppKey label;
  final Widget value;
}

/// Read-only label/value groups. Narrow panes keep the original reading order.
class AppDetailFields extends StatelessWidget {
  const AppDetailFields({super.key, required this.fields});
  final List<AppDetailField> fields;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final gap = context.ui.spacing.md;
      final columnMinimum = AppFieldWidth.medium.of(context);
      final columns =
          context.ui.screen.isDesktop &&
              constraints.maxWidth >= columnMinimum * 2 + gap
          ? 2
          : 1;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final field in fields)
            SizedBox(
              width: width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: context.ui.spacing.xs,
                children: [
                  AppText(field.label, type: AppTextType.labelLarge),
                  field.value,
                ],
              ),
            ),
        ],
      );
    },
  );
}
