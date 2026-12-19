import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

class SizesPanel extends StatelessWidget {
  const SizesPanel({required this.title, this.body, this.action});

  final AppKey title;
  final AppKey? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: context.ui.padding.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(title, type: AppTextType.titleSmall),
          if (body != null) ...[
            SizedBox(height: context.ui.spacing.xs),
            AppText(body!, type: AppTextType.bodyMedium),
          ],
          if (action != null) ...[
            SizedBox(height: context.ui.spacing.sm),
            action!,
          ],
        ],
      ),
    ),
  );
}
