import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_constraint.dart';

/// Arranges up to four related controls with semantic widths and a shared gap.
/// Phones (including landscape) and narrow panes use one field per line.
/// Wider panes wrap only when the fields and their gutters cannot fit.
class FormFieldRow extends StatelessWidget {
  const FormFieldRow({super.key, required this.children});

  final List<Widget> children;

  AppFieldWidth _widthOf(Widget child) => switch (child) {
    FormWidthAware(:final fieldWidth) => fieldWidth ?? AppFieldWidth.full,
    _ => AppFieldWidth.full,
  };

  @override
  Widget build(BuildContext context) {
    assert(children.length <= 4);
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : math.min(
                ScreenEngine.screenWidth(context),
                AppComponentSize.formContentWidth.of(context),
              );
        final gap = context.ui.spacing.smMd;
        final fields = [
          for (final child in children)
            SizedBox(
              width: math.min(available, _widthOf(child).of(context)),
              child: child,
            ),
        ];
        final singleColumn =
            ScreenEngine.isMobile(context) ||
            ScreenEngine.screenTypeForWidth(available) == ScreenType.mobile;
        if (singleColumn) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < fields.length; i++) ...[
                if (i > 0) SizedBox(height: gap),
                fields[i],
              ],
            ],
          );
        }
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: fields,
        );
      },
    );
  }
}
