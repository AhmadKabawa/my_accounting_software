import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// A compact metadata chip rendered by [CrudCard].
class CrudCardInfo {
  const CrudCardInfo({required this.label, required this.value});

  final AppKey label;
  final String value;
}

/// Shared record card for the cards and grid presentations of CRUD lists.
class CrudCard extends StatelessWidget {
  const CrudCard({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleDirection,
    this.image,
    this.info = const [],
    this.status,
    this.actions = const [],
    this.onTap,
  });

  final String title;
  final String? subtitle;

  /// Optional direction override for runtime subtitle text such as codes.
  final TextDirection? subtitleDirection;
  final Widget? image;
  final List<CrudCardInfo> info;
  final Widget? status;
  final List<AppRowAction> actions;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final mobile = ScreenEngine.isMobile(context);
    final titleLines = mobile ? 2 : 3;
    return AppCard(
      onTap: onTap,
      padding: AppSpacing.md,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (image != null) ...[
                ClipRRect(
                  borderRadius: context.ui.radius.md,
                  child: SizedBox.square(
                    dimension: context.ui.size.height(
                      AppComponentSize.logoPreview,
                    ),
                    child: image,
                  ),
                ),
                context.ui.spacing.gap(AppSpacing.md, axis: Axis.horizontal),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText.raw(
                      title,
                      type: AppTextType.titleMedium,
                      maxLines: titleLines,
                      useEllipsis: true,
                    ),
                    if (subtitle != null && subtitle!.trim().isNotEmpty)
                      Directionality(
                        textDirection:
                            subtitleDirection ?? Directionality.of(context),
                        child: AppText.raw(
                          subtitle!.trim(),
                          type: AppTextType.bodySmall,
                          maxLines: mobile ? 1 : 2,
                          useEllipsis: true,
                        ),
                      ),
                  ],
                ),
              ),
              if (status != null) status!,
              if (actions.isNotEmpty) AppRowActions(overflow: actions),
            ],
          ),
          if (info.isNotEmpty) ...[
            context.ui.spacing.gap(AppSpacing.sm),
            Wrap(
              spacing: context.ui.spacing.sm,
              runSpacing: context.ui.spacing.xs,
              children: [
                for (final chip in info)
                  Chip(
                    label: AppText.raw(
                      '${chip.label.tr(context: context)}: ${chip.value}',
                      type: AppTextType.labelSmall,
                      maxLines: 1,
                      useEllipsis: true,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
