import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/routing/financial_accounts_routes.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_text/app_date_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/value_or_dash.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_editor_cubit.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/localization/payment_voucher_keys.dart';
import 'payment_summary.dart';

typedef _K = PaymentVoucherKeys;

class PaymentVoucherDetail extends StatelessWidget {
  const PaymentVoucherDetail({
    super.key,
    required this.editor,
    required this.breadcrumb,
    required this.canReverse,
    required this.canReadFinancialAccounts,
  });

  final PaymentEditorCubit editor;
  final Widget breadcrumb;
  final bool canReverse;
  final bool canReadFinancialAccounts;

  @override
  Widget build(BuildContext context) {
    final voucher = editor.saved!;
    final status = _K.values.byName(voucher.status.name);
    return AbsorbPointer(
      absorbing: editor.busy,
      child: AppMoneyDisplayBatch(
        amounts: const [],
        kind: AppMoneyBatchKind.book,
        child: DetailPageTemplate(
          titleKey: _K.voucher,
          breadcrumb: breadcrumb,
          detailHeader: AppDetailHeader(
            titleKey: _K.values.byName(voucher.type.name),
            identity: AppText.raw(
              voucher.referenceNumber ?? 'PAY-${voucher.id}',
            ),
            status: AppBadge(
              label: status,
              tone: voucher.status == PaymentVoucherStatus.posted
                  ? AppBadgeTone.success
                  : AppBadgeTone.neutral,
            ),
            actions: [
              if (canReadFinancialAccounts && voucher.lines.isNotEmpty)
                AppButton(
                  FinancialAccountsRoutes.accountsLabel,
                  variant: AppButtonVariant.outlined,
                  onPressed: () =>
                      context.push(FinancialAccountsRoutes.accounts.path),
                ),
            ],
            amount: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final total in voucher.nativeTotals.values)
                  _savedAmount(
                    context,
                    total,
                    voucher.savedBaseTotal(total.currencyId, editor.refs.base),
                    textType: AppTextType.amountKpi,
                  ),
              ],
            ),
          ),
          sections: [
            AppPageSection(
              children: [
                if (editor.busy) const LinearProgressIndicator(),
                if (editor.notice case final notice?)
                  InlineBanner(messageKey: notice),
                if (editor.error case final error?)
                  InlineBanner(
                    messageKey: error,
                    variant: InlineBannerVariant.error,
                  ),
                AppDetailFields(
                  fields: [
                    AppDetailField(
                      _K.party,
                      ValueOrDash(value: voucher.partyName),
                    ),
                    AppDetailField(
                      _K.branch,
                      ValueOrDash(value: voucher.branchName),
                    ),
                    AppDetailField(
                      _K.paymentDate,
                      AppDateText(value: voucher.paymentDate, dateOnly: true),
                    ),
                    AppDetailField(
                      _K.reason,
                      ValueOrDash(value: editor.refs.reasons[voucher.reasonId]),
                    ),
                    AppDetailField(
                      _K.reference,
                      ValueOrDash(value: voucher.referenceNumber),
                    ),
                    AppDetailField(_K.notes, ValueOrDash(value: voucher.notes)),
                    if (voucher.reversalOfPaymentId case final original?)
                      AppDetailField(_K.reversed, AppText.raw('PAY-$original')),
                  ],
                ),
              ],
            ),
            if (voucher.lines.isNotEmpty)
              AppPageSection(
                titleKey: _K.method,
                children: [
                  for (final line in voucher.lines)
                    AppDetailFields(
                      fields: [
                        AppDetailField(
                          _K.account,
                          ValueOrDash(value: line.accountName),
                        ),
                        AppDetailField(
                          _K.method,
                          AppText(_K.values.byName(line.method.name)),
                        ),
                        AppDetailField(
                          _K.amount,
                          _savedAmount(
                            context,
                            line.amount,
                            line.savedBaseAmount(editor.refs.base),
                          ),
                        ),
                        AppDetailField(
                          _K.direction,
                          AppText(
                            line.direction == PaymentLineDirection.incoming
                                ? _K.incoming
                                : _K.outgoing,
                          ),
                        ),
                        if ((line.quote ?? line.exchangeRate) case final rate?)
                          AppDetailField(
                            _K.exchangeRate,
                            ValueOrDash(value: rate.toString()),
                          ),
                        if (line.side case final side?)
                          AppDetailField(_K.rateSide, ValueOrDash(value: side)),
                        if (line.referenceNumber case final reference?)
                          AppDetailField(
                            _K.reference,
                            ValueOrDash(value: reference),
                          ),
                        if (line.notes case final notes?)
                          AppDetailField(_K.notes, ValueOrDash(value: notes)),
                      ],
                    ),
                ],
              ),
            if (voucher.allocations.isNotEmpty)
              AppPageSection(
                titleKey: _K.allocations,
                children: [_allocations(context, voucher.allocations)],
              ),
            if (voucher.status == PaymentVoucherStatus.posted &&
                editor.advanceDocuments.isNotEmpty)
              AppPageSection(
                titleKey: _K.advance,
                children: [PaymentAdvance(editor)],
              ),
            if (voucher.status == PaymentVoucherStatus.posted && canReverse)
              AppPageSection(children: [PaymentReversal(editor)]),
          ],
        ),
      ),
    );
  }

  Widget _savedAmount(
    BuildContext context,
    Money amount,
    Money? base, {
    AppTextType textType = AppTextType.bodyMedium,
  }) {
    final target = AppMoneyDisplayPreferences.maybeOf(
      context,
    )?.preferences?.primary;
    final unavailable =
        target != null &&
        target != amount.currencyId &&
        target != base?.currencyId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppBatchedMoneyText.resolved(
          money: amount,
          currency: paymentCurrency(context, editor, amount),
          textType: textType,
          keepNative: false,
          equivalents: {
            if (base != null && base.currencyId != amount.currencyId)
              base.currencyId: AppMoneySecondary(
                money: base,
                currency: paymentCurrency(context, editor, base),
                approximate: false,
              ),
          },
        ),
        if (unavailable) const AppText(_K.savedEquivalentUnavailable),
      ],
    );
  }

  Widget _allocations(
    BuildContext context,
    List<PaymentVoucherAllocation> allocations,
  ) => AppDataTable<PaymentVoucherAllocation>(
    rows: allocations,
    rowId: (row) => row.id,
    columns: [
      DataTableColumn(
        labelKey: _K.type,
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, row) => AppText(
          row.kind == PaymentAllocationKind.advance ? _K.advance : _K.settled,
        ),
      ),
      DataTableColumn(
        labelKey: _K.settled,
        priority: DataTableColumnPriority.primary,
        cellBuilder: (_, row) => AppBatchedMoneyText.resolved(
          money: row.settledAmount,
          currency: paymentCurrency(context, editor, row.settledAmount),
        ),
      ),
      DataTableColumn(
        labelKey: _K.sourceAmount,
        cellBuilder: (_, row) => AppBatchedMoneyText.resolved(
          money: row.sourceAmount,
          currency: paymentCurrency(context, editor, row.sourceAmount),
        ),
      ),
    ],
  );
}
