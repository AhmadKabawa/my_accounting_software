import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/home/presentation/model/dashboard_card_definition.dart';

class DashboardCard extends StatelessWidget {
  const DashboardCard({
    super.key,
    required this.definition,
    required this.onTap,
  });

  final DashboardCardDefinition definition;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final description = definition.descriptionKey?.tr(context: context);
    final label = description == null || description.isEmpty
        ? definition.titleKey.tr(context: context)
        : '${definition.titleKey.tr(context: context)}. $description';

    return Semantics(
      button: true,
      label: label,
      child: AppCard(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: AppComponentSize.hitArea.constraints(
            context,
            isWidth: false,
          ),
          child: Row(
            children: [
              AppIcon(definition.icon, size: AppIconSize.lg),
              context.ui.spacing.gap(AppSpacing.md, axis: Axis.horizontal),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(definition.titleKey, type: AppTextType.titleSmall),
                    if (definition.descriptionKey != null) ...[
                      context.ui.spacing.gap(AppSpacing.xs),
                      Flexible(
                        child: AppText(
                          definition.descriptionKey!,
                          type: AppTextType.bodySmall,
                          overflow: TextOverflow.ellipsis,
                          color: context.ui.theme.colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
