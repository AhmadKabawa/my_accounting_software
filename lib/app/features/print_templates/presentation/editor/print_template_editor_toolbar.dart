import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import '../localization/print_template_editor_keys.dart';

import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

class PrintTemplateEditorToolbar extends StatelessWidget {
  const PrintTemplateEditorToolbar({
    super.key,
    required this.dirty,
    required this.canUndo,
    required this.canRedo,
    required this.enabled,
    required this.onUndo,
    required this.onRedo,
  });

  final bool dirty;
  final bool canUndo;
  final bool canRedo;
  final bool enabled;
  final VoidCallback onUndo;
  final VoidCallback onRedo;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      AppText(dirty ? PrintTemplateEditorKeys.unsaved : PrintTemplateEditorKeys.savedState),
      const Spacer(),
      AppButton(PrintTemplateEditorKeys.undo, size: AppButtonSize.small,
        variant: AppButtonVariant.outlined,
        onPressed: enabled && canUndo ? onUndo : null),
      context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
      AppButton(PrintTemplateEditorKeys.redo, size: AppButtonSize.small,
        variant: AppButtonVariant.outlined,
        onPressed: enabled && canRedo ? onRedo : null),
    ],
  );
}
