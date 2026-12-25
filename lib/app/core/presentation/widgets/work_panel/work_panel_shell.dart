import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/work_panel_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'work_panel_controller.dart';
import 'task_step_header.dart';

class WorkPanelSaveBadge extends StatelessWidget {
  const WorkPanelSaveBadge({super.key, required this.mode});
  final WorkPanelSaveMode mode;
  @override
  Widget build(BuildContext context) => AppBadge(
    label: switch (mode) {
      WorkPanelSaveMode.immediate => WorkPanelKeys.immediate,
      WorkPanelSaveMode.draft => WorkPanelKeys.draft,
      WorkPanelSaveMode.readOnly => WorkPanelKeys.readOnly,
    },
    tone: mode == WorkPanelSaveMode.immediate
        ? AppBadgeTone.success
        : AppBadgeTone.neutral,
  );
}

class WorkPanelCloseConfirmation extends StatelessWidget {
  const WorkPanelCloseConfirmation({
    super.key,
    required this.onKeepEditing,
    required this.onDiscard,
  });
  final VoidCallback onKeepEditing;
  final VoidCallback onDiscard;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const AppText(WorkPanelKeys.confirmClose),
      context.ui.spacing.gap(AppSpacing.sm),
      AppButtonGroup(
        buttons: [
          AppButton(
            WorkPanelKeys.keepEditing,
            variant: AppButtonVariant.outlined,
            onPressed: onKeepEditing,
          ),
          AppButton(
            WorkPanelKeys.discard,
            variant: AppButtonVariant.danger,
            onPressed: onDiscard,
          ),
        ],
      ),
    ],
  );
}

/// Fixed header/footer around a scrollable module body. Builds on
/// AppDetailsPanel's established close/Escape and bounded flexible body.
class WorkPanelShell extends StatelessWidget {
  const WorkPanelShell({
    super.key,
    required this.title,
    required this.identity,
    required this.scope,
    required this.body,
    required this.controller,
    required this.saveMode,
    required this.onClose,
    this.impact,
    this.onExecute,
    this.onDiscard,
    this.busy = false,
    this.executionEnabled = true,
    this.showSizeControls = true,
    this.executeLabel,
  });

  final AppKey title;
  final Widget identity;
  final Widget scope;
  final Widget body;
  final Widget? impact;
  final WorkPanelController<Object?> controller;
  final WorkPanelSaveMode saveMode;
  final VoidCallback onClose;
  final VoidCallback? onExecute;
  final VoidCallback? onDiscard;
  final bool busy;
  final bool executionEnabled;

  /// Maximize and width presets. Turn off when the host cannot honor them.
  final bool showSizeControls;

  /// Names the action on the primary button; defaults to "Apply".
  final AppKey? executeLabel;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      void close() {
        if (!busy && controller.requestClose()) onClose();
      }

      return AppDetailsPanel(
        width: double.infinity,
        outline: true,
        titleKey: title,
        closeLabelKey: WorkPanelKeys.close,
        onClose: close,
        flexibleBody: true,
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showSizeControls ||
                saveMode != WorkPanelSaveMode.immediate) ...[
              Wrap(
                spacing: context.ui.spacing.sm,
                runSpacing: context.ui.spacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (saveMode != WorkPanelSaveMode.immediate)
                    WorkPanelSaveBadge(mode: saveMode),
                  if (showSizeControls) ...[
                    AppButton(
                      controller.maximized
                          ? WorkPanelKeys.restore
                          : WorkPanelKeys.maximize,
                      size: AppButtonSize.small,
                      variant: AppButtonVariant.text,
                      onPressed: controller.toggleMaximized,
                    ),
                    if (context.ui.screen.isDesktop)
                      for (final preset in WorkPanelWidth.values)
                        AppButton(
                          switch (preset) {
                            WorkPanelWidth.compact => WorkPanelKeys.compact,
                            WorkPanelWidth.normal => WorkPanelKeys.normal,
                            WorkPanelWidth.wide => WorkPanelKeys.wide,
                          },
                          size: AppButtonSize.small,
                          variant: controller.width == preset
                              ? AppButtonVariant.secondary
                              : AppButtonVariant.text,
                          onPressed: () => controller.setWidth(preset),
                        ),
                  ],
                ],
              ),
              context.ui.spacing.gap(AppSpacing.sm),
            ],
            identity,
          ],
        ),
        child: SingleChildScrollView(
          primary: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (onExecute != null)
                const TaskStepHeader(WorkPanelKeys.stepScope),
              scope,
              context.ui.spacing.gap(AppSpacing.mdLg),
              if (onExecute != null)
                const TaskStepHeader(WorkPanelKeys.stepValue),
              body,
              if (impact != null) ...[
                context.ui.spacing.gap(AppSpacing.mdLg),
                if (onExecute != null)
                  const TaskStepHeader(WorkPanelKeys.stepImpact),
                impact!,
              ],
            ],
          ),
        ),
        footer: controller.confirmingClose && !busy
            ? WorkPanelCloseConfirmation(
                onKeepEditing: controller.keepEditing,
                onDiscard: () {
                  onDiscard?.call();
                  controller.close();
                  onClose();
                },
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (saveMode == WorkPanelSaveMode.draft) ...[
                    const AppText(WorkPanelKeys.draftNotice),
                    context.ui.spacing.gap(AppSpacing.sm),
                  ],
                  AppButtonGroup(
                    buttons: [
                      AppButton(
                        onExecute == null
                            ? WorkPanelKeys.close
                            : CommonKeys.cancel,
                        variant: AppButtonVariant.outlined,
                        onPressed: busy ? null : close,
                      ),
                      if (onExecute != null)
                        AppButton(
                          executeLabel ?? WorkPanelKeys.execute,
                          onPressed: busy || impact == null || !executionEnabled
                              ? null
                              : onExecute,
                          isLoading: busy,
                        ),
                    ],
                  ),
                ],
              ),
      );
    },
  );
}
