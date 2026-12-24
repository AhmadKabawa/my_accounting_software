import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// Reusable inline details surface for CRUD lists; it never expands vertically.
class AppDetailsPanel extends StatelessWidget {
  const AppDetailsPanel({
    super.key,
    required this.titleKey,
    required this.closeLabelKey,
    required this.onClose,
    required this.child,
    this.width,
    this.flexibleBody = false,
    this.footer,
    this.header,
    this.outline = false,
  });

  final AppKey titleKey;
  final AppKey closeLabelKey;
  final VoidCallback onClose;
  final Widget child;
  final double? width;
  final bool flexibleBody;
  final Widget? footer;
  final Widget? header;

  /// Use a complete perimeter for a standalone/docked work surface.
  /// Legacy inline panels retain their leading separator by default.
  final bool outline;

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {const SingleActivator(LogicalKeyboardKey.escape): onClose},
    child: Focus(
      autofocus: true,
      child: Container(
        width:
            width ?? context.ui.size.width(AppComponentSize.detailsPanelWidth),
        padding: context.ui.padding.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: context.ui.theme.colors.surface,
          border: outline
              ? Border.all(color: context.ui.theme.colors.outline)
              : BorderDirectional(
                  start: BorderSide(color: context.ui.theme.colors.outline),
                ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: AppText(titleKey, type: AppTextType.titleMedium),
                ),
                AppIconButton(
                  AppIcons.close,
                  tooltipKey: closeLabelKey,
                  onPressed: onClose,
                  size: AppButtonSize.small,
                ),
              ],
            ),
            context.ui.spacing.gap(AppSpacing.sm),
            if (header != null) ...[
              header!,
              context.ui.spacing.gap(AppSpacing.sm),
            ],
            Divider(color: context.ui.theme.colors.outline),
            if (flexibleBody) Flexible(child: child) else child,
            if (footer case final footer?) ...[
              context.ui.spacing.gap(AppSpacing.sm),
              footer,
            ],
          ],
        ),
      ),
    ),
  );
}
