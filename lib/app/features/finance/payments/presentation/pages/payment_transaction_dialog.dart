import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/status_stepper/status_stepper.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_editor_cubit.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart';
import 'payment_editor_lines.dart';
import 'payment_party_picker.dart';
import 'payment_summary.dart';
import 'voucher_input.dart';

Future<bool?> showPaymentTransaction(
  BuildContext context,
  PaymentEditorCubit editor,
  AccessCubit access,
) => showTransactionDialog<bool>(
  context,
  (_) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (context, _) =>
        BlocBuilder<PaymentEditorCubit, PaymentEditorState>(
          bloc: editor,
          builder: (context, state) {
            final allowed = editor.canOperate(access);
            Future<EntityEditorOutcome?> submit(bool post) async {
              if (!editor.canOperate(access)) {
                return const EntityEditorFailure(ErrorKeys.permission);
              }
              if (post &&
                  !await showConfirmDialog(
                    context,
                    titleKey: K.post,
                    messageKey: K.postConfirm,
                    severity: ConfirmDialogSeverity.warning,
                  )) {
                return null;
              }
              if (!context.mounted || !editor.canOperate(access)) {
                return const EntityEditorFailure(ErrorKeys.permission);
              }
              await editor.save(post);
              if (editor.error case final error?)
                return EntityEditorFailure(error);
              return const EntityEditorSuccess(true);
            }

            final canSubmit =
                allowed &&
                editor.party != null &&
                !editor.busy &&
                editor.editable &&
                editor.summary.problem == null;
            return EntityEditor(
              config: EntityEditorConfig(
                titleKey: K.values.byName(editor.type.name),
                state: !allowed || state is PaymentEditorUnavailable
                    ? AppPageState.error
                    : state is PaymentEditorLoading
                    ? AppPageState.loading
                    : AppPageState.content,
                loadError: allowed ? editor.error : ErrorKeys.permission,
                onRetry: allowed ? editor.load : null,
                saveLabelKey: K.post,
                onSave: () => submit(true),
                canSave: canSubmit,
                isEditing: editor.id != null,
                saving: editor.busy,
                isDirty: () => editor.dirty,
                secondaryAction: EntityEditorSecondaryAction(
                  labelKey: K.saveDraft,
                  enabled: canSubmit,
                  submit: () => submit(false),
                ),
                footerSummary: allowed && editor.party != null
                    ? PaymentSummaryValues(editor)
                    : null,
                builder: (context, _) => allowed
                    ? _VoucherForm(editor: editor, access: access)
                    : const InlineBanner(
                        messageKey: ErrorKeys.permission,
                        variant: InlineBannerVariant.error,
                      ),
              ),
            );
          },
        ),
  ),
);

class _VoucherForm extends StatelessWidget {
  const _VoucherForm({required this.editor, required this.access});
  final PaymentEditorCubit editor;
  final AccessCubit access;

  @override
  Widget build(BuildContext context) {
    final c = editor;
    final branches = access.state.snapshot?.viewableBranches;
    return FormSection(
      children: [
        const StatusStepper(
          steps: [
            StatusStep(label: K.draft),
            StatusStep(label: K.posted),
          ],
          currentIndex: 0,
        ),
        if (c.partial) const AppText(K.partial),
        if (c.error case final error?)
          InlineBanner(messageKey: error, variant: InlineBannerVariant.error),
        if (c.refund && !c.targetedRefund)
          SearchableDropdown<bool>(
            options: const [false, true],
            value: c.refundToCustomer,
            labelKey: K.direction,
            optionLabel: (value) =>
                (value ? K.customerRefund : K.supplierRefund).tr(
                  context: context,
                ),
            onChanged: c.setRefundDirection,
          ),
        FormFieldRow(
          children: [
            PaymentPartyPicker(editor: c),
            paymentPicker(
              context,
              K.branch,
              {
                for (final branch in branches ?? [])
                  if (branch.canOperate) branch.id: branch.name,
              },
              c.branch,
              (value) {
                if (value != null) c.select(partyId: c.party, branchId: value);
              },
              enabled: c.invoice == null && !c.targetedRefund,
            ),
            AppDatePickerField(
              label: K.paymentDate,
              value: c.date,
              onChanged: (value) {
                if (value == null) return;
                c.run(() async {
                  c.date = value;
                  c.dirty = true;
                  await c.rates();
                });
              },
            ),
          ],
        ),
        FormFieldRow(
          children: [
            paymentPicker(context, K.reason, c.eligibleReasons, c.reason, (
              value,
            ) {
              c.reason = value;
              c.change();
            }),
            VoucherInput(K.reference, c.reference, (text) {
              c.reference = text;
              c.change();
            }),
          ],
        ),
        if (c.party == null) const AppText(K.pick) else PaymentEditorLines(c),
      ],
    );
  }
}

extension PaymentOperationAccess on PaymentEditorCubit {
  bool canOperate(AccessCubit access) =>
      access.state.isReady &&
      access.can(Permissions.finance.payments) &&
      (access.state.snapshot?.viewableBranches.any(
            (scope) => scope.canOperate && scope.id == branch,
          ) ??
          false);
}
