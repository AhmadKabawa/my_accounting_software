import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// Numbered section title of a task panel: scope, then value, then impact.
class TaskStepHeader extends StatelessWidget {
  const TaskStepHeader(this.title, {super.key});

  final AppKey title;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Divider(color: context.ui.theme.colors.outlineVariant),
      AppText(title, type: AppTextType.titleSmall),
      context.ui.spacing.gap(AppSpacing.sm),
    ],
  );
}
