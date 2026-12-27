// ignore_for_file: invalid_use_of_protected_member

part of 'pos_payment.dart';

extension _PosPaymentPreview on _PosPaymentState {
  Widget _buildPreviewSection(BuildContext context, Decimal remaining) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: AppSpacing.sm,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final line in plan!.tenders) ...[
                PosSummaryRow(
                  label: posMethodKey(line.method),
                  value: posMoney(
                    c,
                    Money.fromRaw(line.amount, line.currencyId),
                  ),
                ),
                AppText.raw(
                  '${PosKeys.exchangeRate.tr(context: context)}: 1 ${posCurrencyName(c, line.currencyId)} = ${line.settlementRate} ${posCurrencyName(c, currency)}',
                  type: AppTextType.bodySmall,
                  color: muted,
                ),
                if (DateTime.tryParse(
                      (line.sourceRateAt ?? line.targetRateAt).toString(),
                    )
                    case final DateTime rateDate)
                  AppDateText(value: rateDate),
                PosSummaryRow(
                  label: PosKeys.equivalent,
                  muted: true,
                  value: posMoney(c, Money.fromRaw(line.settled, currency)),
                ),
                context.ui.spacing.gap(AppSpacing.xs),
                const AppDivider(),
                context.ui.spacing.gap(AppSpacing.xs),
              ],
              PosSummaryRow(
                label: PosKeys.paid,
                value: posMoney(c, Money(posDecimal(plan!.paid), currency)),
              ),
              context.ui.spacing.gap(AppSpacing.xs),
              PosSummaryRow(
                label: PosKeys.remaining,
                labelType: AppTextType.titleMedium,
                value: posMoney(c, Money(remaining, currency), large: true),
              ),
              if (plan!.change case final PosPaymentChange v) ...[
                context.ui.spacing.gap(AppSpacing.xs),
                PosSummaryRow(
                  label: PosKeys.change,
                  labelType: AppTextType.titleMedium,
                  value: posMoney(
                    c,
                    Money.fromRaw(v.amount, v.currencyId),
                    large: true,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (remaining > Decimal.zero && c.basket!.customerId == null) ...[
          context.ui.spacing.gap(AppSpacing.sm),
          const InlineBanner(
            messageKey: PosKeys.creditCustomerRequired,
            variant: InlineBannerVariant.warning,
            selectable: false,
          ),
        ],
        if (remaining > Decimal.zero && c.basket!.customerId != null) ...[
          context.ui.spacing.gap(AppSpacing.sm),
          _buildCreditSection(context),
        ],
      ],
    );
  }

  Widget _buildCreditSection(BuildContext context) {
    final info = c.customerContext;
    return AppCard(
      padding: AppSpacing.sm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (info != null) ...[
            PosSummaryRow(
              label: PosKeys.previousBalance,
              muted: true,
              value: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final balance in posRows(info['balances'] ?? []))
                    posMoney(
                      c,
                      Money.fromRaw(
                        balance['balance'],
                        balance['currency_id'] as int,
                      ),
                    ),
                ],
              ),
            ),
            if (info['credit_limit'] != null &&
                info['credit_limit_currency_id'] != null) ...[
              context.ui.spacing.gap(AppSpacing.xs),
              PosSummaryRow(
                label: PosKeys.creditLimit,
                muted: true,
                value: posMoney(
                  c,
                  Money.fromRaw(
                    info['credit_limit'],
                    info['credit_limit_currency_id'] as int,
                  ),
                ),
              ),
              if (info['credit_used'] != null) ...[
                context.ui.spacing.gap(AppSpacing.xs),
                PosSummaryRow(
                  label: PosKeys.creditUsed,
                  muted: true,
                  value: posMoney(
                    c,
                    Money.fromRaw(
                      info['credit_used'],
                      info['credit_limit_currency_id'] as int,
                    ),
                  ),
                ),
              ],
            ],
            context.ui.spacing.gap(AppSpacing.sm),
          ],
          AppDatePickerField(
            label: PosKeys.dueDate,
            value: dueDate,
            firstDate: DateTime.now(),
            lastDate: DateTime(DateTime.now().year + 5),
            onChanged: (value) => setState(() => dueDate = value),
            enabled: !busy,
            isRequired: true,
          ),
        ],
      ),
    );
  }
}
