import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stepper/app_stepper.dart';

/// A document-status flow. The owning Feature maps domain statuses to steps.
class StatusStep {
  const StatusStep({required this.label, this.hasError = false});
  final AppKey label;
  final bool hasError;
}

/// Displays document progress without owning document transitions.
class StatusStepper extends StatelessWidget {
  const StatusStepper({
    super.key,
    required this.steps,
    required this.currentIndex,
    this.onCompletedStepTap,
  });
  final List<StatusStep> steps;
  final int currentIndex;
  final ValueChanged<int>? onCompletedStepTap;

  @override
  Widget build(BuildContext context) {
    assert(steps.isNotEmpty);
    return AppStepper(
      steps: [
        for (final step in steps)
          AppStep(label: step.label, hasError: step.hasError),
      ],
      currentIndex: currentIndex,
      onStepTap: onCompletedStepTap,
    );
  }
}
