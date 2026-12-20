import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stepper/app_stepper.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';

/// Controlled step state and draft remain owned by the feature.
class WizardScaffold extends StatefulWidget {
  const WizardScaffold({
    super.key,
    required this.titleKey,
    required this.steps,
    required this.currentIndex,
    required this.onStepChanged,
    required this.validateStep,
    required this.onFinish,
    required this.stepBuilder,
    required this.backLabelKey,
    required this.nextLabelKey,
    required this.finishLabelKey,
    this.state = AppPageState.content,
    this.errorKey,
    this.dirty = false,
    this.saving = false,
    this.canAdvance = true,
    this.onDiscard,
  }) : assert(steps.length > 0),
       assert(currentIndex >= 0 && currentIndex < steps.length);

  final AppKey titleKey;
  final List<AppStep> steps;
  final int currentIndex;
  final ValueChanged<int> onStepChanged;
  final Future<bool> Function(int) validateStep;
  final Future<void> Function() onFinish;
  final Widget Function(BuildContext, int) stepBuilder;
  final AppKey backLabelKey;
  final AppKey nextLabelKey;
  final AppKey finishLabelKey;
  final AppPageState state;
  final AppKey? errorKey;
  final bool dirty;
  final bool saving;
  final bool canAdvance;
  final VoidCallback? onDiscard;

  @override
  State<WizardScaffold> createState() => _WizardScaffoldState();
}

class _WizardScaffoldState extends State<WizardScaffold> {
  bool _transitioning = false;
  bool get _busy => widget.saving || _transitioning;
  bool get _last => widget.currentIndex == widget.steps.length - 1;

  void _backTo(int index) {
    if (_busy || index < 0 || index >= widget.currentIndex) return;
    widget.onStepChanged(index);
  }

  Future<void> _advance() async {
    if (_busy || !widget.canAdvance || widget.state != AppPageState.content) return;
    final index = widget.currentIndex;
    setState(() => _transitioning = true);
    try {
      if (!await widget.validateStep(index) || !mounted) return;
      if (widget.currentIndex != index || !widget.canAdvance) return;
      if (_last) {
        await widget.onFinish();
      } else {
        widget.onStepChanged(index + 1);
      }
    } finally {
      if (mounted) setState(() => _transitioning = false);
    }
  }

  @override
  Widget build(BuildContext context) => FormPageTemplate(
    titleKey: widget.titleKey,
    state: widget.state,
    errorKey: widget.errorKey,
    dirty: widget.dirty,
    saving: _busy,
    saveEnabled: widget.canAdvance,
    onDiscard: widget.onDiscard,
    onSave: _advance,
    onCancel: widget.currentIndex == 0
        ? () => Navigator.of(context).maybePop()
        : () => _backTo(widget.currentIndex - 1),
    cancelLabelKey: widget.currentIndex == 0 ? CommonKeys.cancel : widget.backLabelKey,
    saveLabelKey: _last ? widget.finishLabelKey : widget.nextLabelKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.mdLg,
      children: [
        AppStepper(
          steps: widget.steps,
          currentIndex: widget.currentIndex,
          onStepTap: _busy ? null : _backTo,
        ),
        FormSection(children: [widget.stepBuilder(context, widget.currentIndex)]),
      ],
    ),
  );
}
