import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';

/// Fixed footer for a form. The owner supplies operations/permission state;
/// no default navigation or destructive behavior is inferred.
class FormActionBar extends StatelessWidget {
  const FormActionBar({
    super.key,
    this.onCancel,
    this.onSave,
    this.cancelLabelKey = CommonKeys.cancel,
    this.saveLabelKey = CommonKeys.save,
    this.cancelIcon,
    this.saveEnabled = true,
    this.cancelEnabled = true,
    this.saving = false,
  });

  final VoidCallback? onCancel;
  final VoidCallback? onSave;
  final AppKey cancelLabelKey;
  final AppKey saveLabelKey;
  final AppIconData? cancelIcon;
  final bool saveEnabled;
  final bool cancelEnabled;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final cancel = onCancel == null
        ? null
        : AppButton(
            cancelLabelKey,
            variant: AppButtonVariant.outlined,
            icon: cancelIcon,
            minWidth: AppComponentSize.formActionMinWidth,
            onPressed: saving || !cancelEnabled ? null : onCancel,
          );
    final save = onSave == null
        ? null
        : AppButton(
            saveLabelKey,
            minWidth: AppComponentSize.formActionMinWidth,
            onPressed: saving || !saveEnabled ? null : onSave,
            isLoading: saving,
          );
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final expandPrimary =
            save != null &&
            constraints.hasBoundedWidth &&
            ScreenEngine.isMobile(context) &&
            ScreenEngine.screenTypeForWidth(width) == ScreenType.mobile;
        if (save == null || !expandPrimary) {
          return AppButtonGroup(buttons: [?cancel, ?save]);
        }
        final minimum = AppComponentSize.formActionMinWidth.of(context);
        final gap = context.ui.spacing.sm;
        if (cancel == null) return SizedBox(width: width, child: save);
        // Very narrow panes stack the actions instead of forcing two minimum
        // width controls into an impossible row.
        if (width < minimum * 2 + gap) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              cancel,
              SizedBox(height: gap),
              SizedBox(width: width, child: save),
            ],
          );
        }
        return Row(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: (width - gap) / 2),
              child: cancel,
            ),
            SizedBox(width: gap),
            Expanded(child: save),
          ],
        );
      },
    );
  }
}
