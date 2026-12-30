import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import '../localization/system_settings_keys.dart';
import '../../domain/repositories/discount_caps.dart';

class DiscountCapCard extends StatefulWidget {
  const DiscountCapCard({
    super.key,
    this.branch,
    required this.value,
    this.inherits = false,
    required this.saving,
    required this.onSave,
  });
  final String? value;
  final int? branch;
  final bool inherits, saving;
  final ValueChanged<String?> onSave;
  @override
  State<DiscountCapCard> createState() => _DiscountCapCardState();
}

class _DiscountCapCardState extends State<DiscountCapCard> {
  late final controller = TextEditingController(text: widget.value);
  bool _confirming = false;

  Future<void> _reset() async {
    if (_confirming || widget.saving || widget.inherits) return;
    _confirming = true;
    try {
      final confirmed = await showConfirmDialog(
        context,
        titleKey: SystemSettingsKeys.resetCap,
        messageKey: SystemSettingsKeys.confirmResetCap,
        confirmLabelKey: SystemSettingsKeys.resetCap,
        severity: ConfirmDialogSeverity.warning,
      );
      if (confirmed && mounted && !widget.saving && !widget.inherits) {
        widget.onSave(null);
      }
    } finally {
      _confirming = false;
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final input = ChangeDiscountCap.parse(controller.text);
    final spacing = context.ui.spacing;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppText(
            SystemSettingsKeys.discountMaxPercent,
            type: AppTextType.titleMedium,
          ),
          Wrap(
            spacing: spacing.sm,
            children: [
              AppText(
                widget.branch == null
                    ? SystemSettingsKeys.globalScope
                    : widget.inherits
                    ? widget.value == null
                          ? SystemSettingsKeys.branchScope
                          : SystemSettingsKeys.inheritCap
                    : SystemSettingsKeys.ownCap,
              ),
              if (widget.branch != null) AppText.raw('#${widget.branch}'),
              if (widget.value != null)
                AppText.raw('${widget.value}%')
              else
                const AppText(SystemSettingsKeys.noOverrides),
            ],
          ),
          SizedBox(height: spacing.sm),
          AppTextField(
            controller: controller,
            labelKey: SystemSettingsKeys.capRange,
            enabled: !widget.saving,
            onChanged: (_) => setState(() {}),
          ),
          SizedBox(height: spacing.sm),
          Wrap(
            spacing: spacing.sm,
            runSpacing: spacing.sm,
            children: [
              AppButton(
                SystemSettingsKeys.save,
                onPressed: widget.saving || input == null
                    ? null
                    : () => widget.onSave(input),
              ),
              if (widget.branch != null && !widget.inherits)
                AppButton(
                  SystemSettingsKeys.resetCap,
                  onPressed: widget.saving ? null : _reset,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
