import 'voucher_input.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_body/app_page_body.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_header/app_page_header.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/status_stepper/status_stepper.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_editor_cubit.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/data/payment_lookups.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/payment_vouchers_screen.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/payment_editor_lines.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/pages/payment_summary.dart';

class PaymentEditorScreen extends StatelessWidget {
  const PaymentEditorScreen({super.key, this.id, this.params = const {}});
  final int? id;
  final Map<String, String> params;
  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    final branches =
        access.state.snapshot?.viewableBranches
            .where((b) => b.canOperate)
            .toList() ??
        [];
    if (!access.state.isReady ||
        !access.can(Permissions.finance.payments) ||
        branches.isEmpty)
      return const AppPageBody(child: AppText(ErrorKeys.permission));
    int? param(String name) => int.tryParse(params[name] ?? '');
    final branch = param('branch') ?? access.state.selectedBranchId;
    if (param('branch') != null && !branches.any((b) => b.id == branch))
      return const AppPageBody(child: AppText(ErrorKeys.permission));
    return BlocProvider(
      key: ValueKey((id, access.state.snapshot, params.toString())),
      create: (_) => PaymentEditorCubit(
        sl(),
        sl<PaymentLookups>(),
        branches.where((b) => b.id == branch).firstOrNull?.id ??
            branches.first.id,
        id: id,
        type:
            PaymentVoucherType.values
                .where((t) => t.name == params['type'])
                .firstOrNull ??
            PaymentVoucherType.supplierPayment,
        supplier: param('supplier'),
        invoice: param('invoice'),
      )..load(),
      child: BlocBuilder<PaymentEditorCubit, int>(
        builder: (context, _) {
          final c = context.read<PaymentEditorCubit>();
          if (!c.ready)
            return AppPageBody(
              child: c.busy
                  ? const CircularProgressIndicator()
                  : Column(
                      children: [
                        AppText(c.error ?? ErrorKeys.server),
                        AppButton(CommonKeys.retry, onPressed: c.load),
                      ],
                    ),
            );
          if (!branches.any((b) => b.id == c.branch))
            return const AppPageBody(child: AppText(ErrorKeys.permission));
          Future<void> leave() async {
            if (c.busy) return;
            if (c.dirty &&
                !await showConfirmDialog(
                  context,
                  titleKey: K.title,
                  messageKey: K.discard,
                ))
              return;
            c.dirty = false;
            if (context.mounted) {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/finance/payments');
              }
            }
          }

          final status = c.saved?.status ?? PaymentVoucherStatus.draft;
          return PopScope(
            canPop: !c.dirty && !c.busy,
            onPopInvokedWithResult: (p, _) {
              if (!p) leave();
            },
            child: AbsorbPointer(
              absorbing: c.busy,
              child: Column(
                children: [
                  Expanded(
                    child: AppPageBody(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: context.ui.spacing.md,
                        children: [
                          AppPageHeader(
                            titleKey: K.values.byName(c.type.name),
                            breadcrumb: AppBreadcrumb(
                              items: [
                                AppBreadcrumbItem(label: K.title, onTap: leave),
                                AppBreadcrumbItem(
                                  label: c.id == null ? K.add : K.voucher,
                                ),
                              ],
                            ),
                          ),
                          StatusStepper(
                            steps: [
                              const StatusStep(label: K.draft),
                              const StatusStep(label: K.posted),
                              if (status.index > 1)
                                StatusStep(label: K.values.byName(status.name)),
                            ],
                            currentIndex: status.index > 1 ? 2 : status.index,
                          ),
                          if (c.editable) ...[
                            FormSection(
                              children: [
                                FormFieldRow(
                                  children: [
                                    paymentPicker(
                                      context,
                                      K.party,
                                      c.refs.parties,
                                      c.party,
                                      (v) => c.select(partyId: v),
                                      enabled: c.invoice == null,
                                    ),
                                    paymentPicker(
                                      context,
                                      K.branch,
                                      {for (final b in branches) b.id: b.name},
                                      c.branch,
                                      (v) {
                                        if (v != null)
                                          c.select(
                                            partyId: c.party,
                                            branchId: v,
                                          );
                                      },
                                      enabled: c.invoice == null,
                                    ),
                                    AppDatePickerField(
                                      label: K.paymentDate,
                                      value: c.date,
                                      onChanged: (v) {
                                        if (v != null)
                                          c.run(() async {
                                            c.date = v;
                                            c.dirty = true;
                                            await c.rates();
                                          });
                                      },
                                    ),
                                  ],
                                ),
                                FormFieldRow(
                                  children: [
                                    paymentPicker(
                                      context,
                                      K.reason,
                                      {
                                        for (final entry
                                            in c.refs.reasons.entries)
                                          if (c.refs.reasonTypes[entry.key] ==
                                                  null ||
                                              c.refs.reasonTypes[entry.key] ==
                                                  switch (c.type) {
                                                    PaymentVoucherType
                                                        .customerReceipt =>
                                                      'CUSTOMER_RECEIPT',
                                                    PaymentVoucherType
                                                        .supplierPayment =>
                                                      'SUPPLIER_PAYMENT',
                                                    PaymentVoucherType.refund =>
                                                      'REFUND',
                                                  })
                                            entry.key: entry.value,
                                      },
                                      c.reason,
                                      (v) {
                                        c.reason = v;
                                        c.change();
                                      },
                                    ),
                                    VoucherInput(K.reference, c.reference, (s) {
                                      c.reference = s;
                                      c.change();
                                    }),
                                  ],
                                ),
                              ],
                            ),
                            if (c.party == null)
                              const AppText(K.pick)
                            else
                              PaymentEditorLines(c),
                          ] else ...[
                            AppText.raw(
                              [
                                c.saved!.partyName,
                                c.saved!.branchName,
                                c.date.toLocal().toString().split(' ').first,
                                c.refs.reasons[c.reason],
                                c.reference,
                              ].whereType<String>().join(' · '),
                            ),
                            for (final l in c.saved!.lines)
                              AppText.raw(
                                '${l.accountName ?? ''} · ${l.amount.toPlainString()} ${l.currencyCode ?? c.refs.codes[l.currencyId]} ${l.side ?? ''} ${l.quote ?? ''}',
                              ),
                            for (final a in c.saved!.allocations)
                              AppText.raw(
                                '${(a.kind.name == 'advance' ? K.advance : K.settled).tr(context: context)} ${a.settledAmount.toPlainString()} ${c.refs.codes[a.debtCurrencyId]}',
                              ),
                            if (status == PaymentVoucherStatus.posted) ...[
                              PaymentAdvance(c),
                              if (access.can(
                                const Permission('payment.cancel'),
                              ))
                                FormFieldRow(
                                  children: [
                                    VoucherInput(
                                      K.reverseReason,
                                      c.reverseReason,
                                      (s) {
                                        c.reverseReason = s;
                                        c.refresh();
                                      },
                                    ),
                                    AppButton(
                                      K.reverse,
                                      variant: AppButtonVariant.danger,
                                      onPressed: () async {
                                        if (c.reverseReason.trim().isEmpty) {
                                          c.error = K.required;
                                          c.refresh();
                                          return;
                                        }
                                        if (await showConfirmDialog(
                                          context,
                                          titleKey: K.reverse,
                                          messageKey: K.reverseReason,
                                          severity:
                                              ConfirmDialogSeverity.critical,
                                        ))
                                          await c.reverse();
                                      },
                                    ),
                                  ],
                                ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (c.busy) const LinearProgressIndicator(),
                  if (c.notice != null) InlineBanner(messageKey: c.notice!),
                  if (c.partial) const AppText(K.partial),
                  if (c.error != null)
                    InlineBanner(
                      messageKey: c.error!,
                      variant: InlineBannerVariant.error,
                    ),
                  if (c.party != null && c.editable) PaymentSummary(c),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
