import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

class AppMenuEntry {
  const AppMenuEntry({
    required this.label,
    required this.onSelected,
    this.icon,
    this.enabled = true,
    this.labelArgs,
    this.description,
    this.descriptionArgs,
    this.requiresUnsavedChangesCheck = false,
    this.onSelectedAsync,
    this.onSelectedGuardedAsync,
  });

  final AppKey label;
  final Map<String, String>? labelArgs;
  final AppIconData? icon;
  final VoidCallback onSelected;
  final bool enabled;
  final AppKey? description;
  final Map<String, String>? descriptionArgs;
  final bool requiresUnsavedChangesCheck;
  final Future<void> Function()? onSelectedAsync;
  final Future<bool> Function()? onSelectedGuardedAsync;
}

/// General anchored menu for page, account and row actions.
class AppMenu extends StatelessWidget {
  const AppMenu({
    super.key,
    required this.entries,
    required this.tooltipKey,
    this.icon,
    this.labelKey,
    this.enabled = true,
  });

  final List<AppMenuEntry> entries;
  final AppKey tooltipKey;
  final AppIconData? icon;
  final AppKey? labelKey;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final tooltip = tooltipKey.tr(context: context);
    final hitArea = AppComponentSize.hitArea.of(context);

    return PopupMenuButton<int>(
      tooltip: tooltip,
      enabled: enabled && entries.isNotEmpty,
      onSelected: (index) async {
        final entry = entries[index];
        if (entry.onSelectedGuardedAsync != null) {
          await entry.onSelectedGuardedAsync!();
        } else if (entry.onSelectedAsync != null) {
          await entry.onSelectedAsync!();
        } else {
          entry.onSelected();
        }
      },
      itemBuilder: (context) => [
        for (var i = 0; i < entries.length; i++)
          PopupMenuItem<int>(
            value: i,
            enabled: entries[i].enabled,
            child: AppMenuEntryContent(entry: entries[i]),
          ),
      ],
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: hitArea, minHeight: hitArea),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: context.ui.spacing.sm),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) AppIcon(icon!, size: AppIconSize.md),
              if (labelKey != null) ...[
                if (icon != null)
                  context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
                AppText(labelKey!, type: AppTextType.labelLarge),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared title, icon and description used by both popup menu triggers.
class AppMenuEntryContent extends StatelessWidget {
  const AppMenuEntryContent({super.key, required this.entry});

  final AppMenuEntry entry;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (entry.icon != null) ...[
        AppIcon(entry.icon!, size: AppIconSize.md),
        context.ui.spacing.gap(AppSpacing.sm, axis: Axis.horizontal),
      ],
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (entry.labelArgs case final args?)
              AppText.raw(
                entry.label.tr(context: context, namedArgs: args),
                type: AppTextType.bodyMedium,
                maxLines: 1,
                useEllipsis: true,
              )
            else
              AppText(
                entry.label,
                type: AppTextType.bodyMedium,
                maxLines: 1,
                useEllipsis: true,
              ),
            if (entry.description != null)
              AppText.raw(
                entry.description!.tr(
                  context: context,
                  namedArgs: entry.descriptionArgs,
                ),
                type: AppTextType.bodySmall,
                color: context.ui.theme.colors.onSurfaceVariant,
              ),
          ],
        ),
      ),
    ],
  );
}
