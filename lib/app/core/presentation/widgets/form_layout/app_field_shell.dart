import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// Label and messages for a bordered form control. Form validation stays in
/// the control; a custom control can supply its own helper and error here.
class AppFieldShell extends StatelessWidget {
  const AppFieldShell({
    super.key,
    required this.child,
    this.label,
    this.isRequired = false,
    this.helperText,
    this.errorText,
  });

  final Widget child;
  final String? label;
  final bool isRequired;
  final String? helperText;
  final String? errorText;

  static double boxHeight(BuildContext context) => context.ui.size.height(
    AppComponentSize.large,
    mode: ResponsiveMode.adaptiveOnly,
  );

  @override
  Widget build(BuildContext context) {
    final message = errorText ?? helperText;
    final label = this.label;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (label != null) ...[
          AppText.raw(
            isRequired ? '$label *' : label,
            type: AppTextType.labelLarge,
            maxLines: 1,
            useEllipsis: true,
          ),
          context.ui.spacing.gap(AppSpacing.xs),
        ],
        child,
        if (message != null)
          Padding(
            padding: context.ui.padding.directional(
              start: AppSpacing.md,
              top: AppSpacing.xs,
            ),
            child: Semantics(
              liveRegion: errorText != null,
              child: AppText.raw(
                message,
                type: AppTextType.bodySmall,
                color: errorText == null
                    ? context.ui.theme.colors.onSurfaceVariant
                    : context.ui.theme.colors.error,
                maxLines: errorText == null ? 2 : 3,
              ),
            ),
          ),
      ],
    );
  }
}
