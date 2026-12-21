import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// Semantic group of form fields. The parent owns section-to-section spacing
/// (AppSpacing.mdLg); this widget owns header and field spacing, no card padding.
class FormSection extends StatelessWidget {
  const FormSection({
    super.key,
    this.title,
    this.description,
    required this.children,
  });

  final AppKey? title;
  final AppKey? description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final heading = title;
    final help = description;
    final gap = context.ui.spacing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (heading != null)
          Semantics(
            header: true,
            child: AppText(heading, type: AppTextType.titleMedium),
          ),
        if (help != null) ...[
          if (heading != null) gap.gap(AppSpacing.sm),
          AppText(help, type: AppTextType.bodySmall),
        ],
        if ((heading != null || help != null) && children.isNotEmpty)
          gap.gap(AppSpacing.sm),
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) gap.gap(AppSpacing.smMd),
          children[i],
        ],
      ],
    );
  }
}
