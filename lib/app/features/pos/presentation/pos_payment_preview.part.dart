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
                if (line.currencyId != currency) ...[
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
                ],
                context.ui.spacing.gap(AppSpacing.xs),
                const AppDivider(),
                context.ui.spacing.gap(AppSpacing.xs),
              ],
              PosSummaryRow(
                label: PosKeys.paid,
                value: posMoney(c, Money(posDecimal(plan!.paid), currency)),
              ),
              context.ui.spacing.gap(AppSpacing.xs),
              if (remaining.sign == 0)
                AppText(
                  PosCounterKeys.settled,
                  type: AppTextType.titleSmall,
                  color: Theme.of(context).colorScheme.primary,
                ),
              if (plan!.change case final PosPaymentChange v) ...[
                context.ui.spacing.gap(AppSpacing.xs),
                PosSummaryRow(
                  label: PosCounterKeys.changeDue,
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
    return AppCard(
      padding: AppSpacing.sm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppDatePickerField(
            label: PosKeys.dueDate,
            value: dueDate,
            firstDate: DateTime.now(),
            lastDate: DateTime(DateTime.now().year + 5),
            onChanged: (value) => _updateUi(() => dueDate = value),
            enabled: !busy,
            isRequired: true,
          ),
        ],
      ),
    );
  }
}
