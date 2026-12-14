import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// Primary button paired with a secondary action menu using [AppButtonStyle].
class AppSplitButton extends StatelessWidget {
  const AppSplitButton({
    super.key,
    required AppKey this.labelKey,
    required this.onPressed,
    required this.entries,
    required this.menuTooltipKey,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.medium,
  }) : rawLabel = null;

  const AppSplitButton.raw(
    String this.rawLabel, {
    super.key,
    required this.onPressed,
    required this.entries,
    required this.menuTooltipKey,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.medium,
  }) : labelKey = null;

  final AppKey? labelKey;
  final String? rawLabel;
  final VoidCallback? onPressed;
  final List<AppMenuEntry> entries;
  final AppKey menuTooltipKey;
  final AppIconData? icon;
  final AppButtonVariant variant;
  final AppButtonSize size;

  @override
  Widget build(BuildContext context) {
    final style = AppButtonStyle(context);
    final primaryVisual = style.resolve(
      variant,
      size,
      state: onPressed == null
          ? AppButtonState.disabled
          : AppButtonState.enabled,
    );
    final menuEnabled = entries.any((entry) => entry.enabled);
    final menuVisual = style.resolve(
      variant,
      size,
      state: menuEnabled ? AppButtonState.enabled : AppButtonState.disabled,
    );
    final dividerColor =
        primaryVisual.borderColor ??
        primaryVisual.foreground.withValues(alpha: 0.28);
    final dividerWidth = AppBorderWidth.thin.of(context);
    final labelType = size == AppButtonSize.small
        ? AppTextType.buttonTextSmall
        : AppTextType.buttonText;

    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: primaryVisual.radius,
        side: primaryVisual.borderColor == null
            ? BorderSide.none
            : BorderSide(
                color: primaryVisual.borderColor!,
                width: primaryVisual.borderWidth,
              ),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Material(
              color: primaryVisual.background,
              child: InkWell(
                onTap: onPressed,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: primaryVisual.height),
                  child: Padding(
                    padding: primaryVisual.padding,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (icon != null) ...[
                          AppIcon.fixed(
                            icon!,
                            pixelSize: primaryVisual.iconSize,
                            color: primaryVisual.foreground,
                          ),
                          SizedBox(width: primaryVisual.iconGap),
                        ],
                        if (labelKey != null)
                          AppText(
                            labelKey!,
                            type: labelType,
                            color: primaryVisual.foreground,
                            maxLines: 1,
                            useEllipsis: true,
                          )
                        else
                          AppText.raw(
                            rawLabel,
                            type: labelType,
                            color: primaryVisual.foreground,
                            maxLines: 1,
                            useEllipsis: true,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (entries.isNotEmpty) ...[
              Container(width: dividerWidth, color: dividerColor),
              Material(
                color: menuVisual.background,
                child: PopupMenuButton<int>(
                  tooltip: menuTooltipKey.tr(context: context),
                  enabled: menuEnabled,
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
                        child: Row(
                          children: [
                            if (entries[i].icon != null) ...[
                              AppIcon(entries[i].icon!, size: AppIconSize.md),
                              context.ui.spacing.gap(
                                AppSpacing.sm,
                                axis: Axis.horizontal,
                              ),
                            ],
                            Flexible(
                              child: AppText(
                                entries[i].label,
                                type: AppTextType.bodyMedium,
                                maxLines: 1,
                                useEllipsis: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: menuVisual.height),
                    child: Padding(
                      padding: context.ui.padding.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: Center(
                        child: AppIcon.fixed(
                          AppIcons.expand,
                          pixelSize: menuVisual.iconSize,
                          color: menuVisual.foreground,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
