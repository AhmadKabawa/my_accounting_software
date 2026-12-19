import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stepper/app_stepper_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

/// One step of an [AppStepper]: a translated title and an error flag.
class AppStep {
  const AppStep({required this.label, this.hasError = false});

  final AppKey label;

  /// Marks the step as containing invalid data (shown with the error color
  /// and an error glyph; the state is not color-only).
  final bool hasError;
}

/// A progress header for wizards (for example a two-step create form).
///
/// It only draws the steps; the screen owns the current step and the content
/// below it, so validation before moving forward stays in the screen's
/// Cubit. Completed steps can be tapped to go back ([onStepTap]); upcoming
/// steps are never tappable, so a step cannot be skipped.
class AppStepper extends StatelessWidget {
  const AppStepper({
    super.key,
    required this.steps,
    required this.currentIndex,
    this.onStepTap,
  });

  final List<AppStep> steps;
  final int currentIndex;

  /// Called with the index of a completed step. Null disables going back.
  final ValueChanged<int>? onStepTap;

  @override
  Widget build(BuildContext context) {
    assert(steps.isNotEmpty);
    final int current = currentIndex.clamp(0, steps.length - 1);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++)
          Expanded(
            child: _StepCell(
              step: steps[i],
              index: i,
              total: steps.length,
              status: i < current
                  ? _StepStatus.completed
                  : (i == current ? _StepStatus.current : _StepStatus.upcoming),
              onTap: (i < current && onStepTap != null)
                  ? () => onStepTap!(i)
                  : null,
            ),
          ),
      ],
    );
  }
}

enum _StepStatus { completed, current, upcoming }

class _StepCell extends StatelessWidget {
  const _StepCell({
    required this.step,
    required this.index,
    required this.total,
    required this.status,
    required this.onTap,
  });

  final AppStep step;
  final int index;
  final int total;
  final _StepStatus status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isCurrent = status == _StepStatus.current;
    final isUpcoming = status == _StepStatus.upcoming;
    final accent = step.hasError ? scheme.error : scheme.primary;
    final filled =
        status == _StepStatus.completed || (step.hasError && !isCurrent);
    final fillColor = step.hasError ? scheme.error : scheme.primary;
    final glyphColor = step.hasError ? scheme.onError : scheme.onPrimary;
    final lineThickness = AppBorderWidth.thin.of(context);
    final dimension = AppIconSize.xl.of(context);
    final ringWidth = (isCurrent ? AppBorderWidth.thick : AppBorderWidth.thin)
        .of(context);

    Widget connector({required bool visible, required bool reached}) {
      if (!visible) return const Expanded(child: SizedBox.shrink());
      return Expanded(
        child: SizedBox(
          height: lineThickness,
          child: ColoredBox(
            color: reached ? scheme.primary : scheme.outlineVariant,
          ),
        ),
      );
    }

    final Widget glyph;
    if (step.hasError) {
      glyph = AppIcon(AppIcons.error, color: isCurrent ? accent : glyphColor);
    } else if (status == _StepStatus.completed) {
      glyph = AppIcon(AppIcons.check, color: glyphColor);
    } else {
      glyph = AppText.raw(
        '${index + 1}',
        type: AppTextType.bodyMedium,
        color: isCurrent ? accent : scheme.onSurfaceVariant,
      );
    }

    final circle = SizedBox.square(
      dimension: dimension,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled ? fillColor : null,
          border: filled
              ? null
              : Border.all(
                  color: isCurrent ? accent : scheme.outline,
                  width: ringWidth,
                ),
        ),
        child: Center(child: glyph),
      ),
    );

    final labelText = step.label.tr(context: context);
    final statusKey = switch (status) {
      _StepStatus.completed => AppStepperKeys.completed,
      _StepStatus.current => AppStepperKeys.currentStep,
      _StepStatus.upcoming => AppStepperKeys.upcoming,
    };
    final statusLabel = statusKey.tr(context: context);
    final semanticsLabel = [
      AppStepperKeys.stepOf.tr(
        context: context,
        namedArgs: {'current': '${index + 1}', 'total': '$total'},
      ),
      labelText,
      statusLabel,
      if (step.hasError) AppStepperKeys.hasError.tr(context: context),
    ].join(', ');

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            connector(
              visible: index > 0,
              reached: status != _StepStatus.upcoming,
            ),
            circle,
            connector(
              visible: index < total - 1,
              reached: status == _StepStatus.completed,
            ),
          ],
        ),
        SizedBox(height: context.ui.spacing.xs),
        Padding(
          padding: context.ui.padding.symmetric(horizontal: AppSpacing.xs),
          child: DefaultTextStyle.merge(
            textAlign: TextAlign.center,
            child: AppText.raw(
              labelText,
              type: AppTextType.bodyMedium,
              color: isUpcoming ? scheme.onSurfaceVariant : scheme.onSurface,
            ),
          ),
        ),
      ],
    );

    return Semantics(
      button: onTap != null,
      selected: isCurrent,
      label: semanticsLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}
