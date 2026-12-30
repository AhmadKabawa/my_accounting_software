import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import './localization/opening_keys.dart';
import '../domain/opening_models.dart';
import './opening_cubit.dart';

class OpeningApproval extends StatefulWidget {
  const OpeningApproval({super.key, required this.flow, required this.data});
  final OpeningCubit flow;
  final OpeningReadiness data;
  @override
  State<OpeningApproval> createState() => _ApprovalState();
}

class _ApprovalState extends State<OpeningApproval> {
  final evidence = TextEditingController();
  final checks = <int>{};
  @override
  void dispose() {
    evidence.dispose();
    super.dispose();
  }

  Future<void> policy(bool enabled) async {
    final ok = await showConfirmDialog(
      context,
      titleKey: enabled ? OpeningKeys.enableCost : OpeningKeys.disableCost,
      messageKey: enabled
          ? OpeningKeys.enableImpact
          : OpeningKeys.disableImpact,
      severity: ConfirmDialogSeverity.warning,
    );
    if (ok && mounted) await widget.flow.signoff(widget.data, policy: enabled);
  }

  @override
  Widget build(BuildContext context) {
    final flow = widget.flow;
    final data = widget.data;
    final length = evidence.text.trim().runes.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: context.ui.spacing.sm,
      children: [
        if (flow.signoffFailure != null)
          AppText(flow.signoffFailure!.messageKey),
        if (flow.signoffSuccess != null)
          AppText(
            flow.signoffSuccess!
                ? OpeningKeys.recorded
                : OpeningKeys.reviewAgain,
          ),
        if (flow.canApprove && data.snapshot?.isNotEmpty == true) ...[
          for (final pair in [
            OpeningKeys.costsChecked,
            OpeningKeys.reconciled,
            OpeningKeys.zeros,
          ].indexed)
            AppSwitch(
              labelKey: pair.$2,
              value: checks.contains(pair.$1),
              onChanged: flow.signing
                  ? null
                  : (v) => setState(() {
                      if (v) {
                        checks.add(pair.$1);
                      } else {
                        checks.remove(pair.$1);
                      }
                    }),
            ),
          AppTextField(
            controller: evidence,
            labelKey: OpeningKeys.evidenceReference,
            isRequired: true,
            enabled: !flow.signing,
            onChanged: (_) => setState(() {}),
          ),
          AppButton(
            OpeningKeys.approve,
            onPressed:
                flow.signing || checks.length != 3 || length < 1 || length > 500
                ? null
                : () => flow.signoff(
                    data,
                    checks: checks,
                    reference: evidence.text,
                  ),
          ),
        ],
        if (flow.canSetPolicy)
          AppButton(
            data.requireCostOnSale
                ? OpeningKeys.disableCost
                : OpeningKeys.enableCost,
            onPressed:
                flow.signing || (!data.requireCostOnSale && data.ready != true)
                ? null
                : () => policy(!data.requireCostOnSale),
          ),
      ],
    );
  }
}
