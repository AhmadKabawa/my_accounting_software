part of 'pos_sale.dart';

extension _PosSaleSummary on _PosSaleState {
  Money _visibleTotal(PosBasket basket) {
    final draft = c.draft;
    final total = draft?['total_amount'];
    if (total == null || draft?['uuid'] != basket.uuid ||
        draft?['currency_id'] != basket.currency) {
      return basket.estimate;
    }
    return Money.fromRaw(total, basket.currency);
  }

  Widget _buildSummary(BuildContext context, PosBasket basket) {
    final discountAmount = posDecimal(basket.discount);
    final serverTotal = c.draft?['total_amount'];
    final amount = _visibleTotal(basket);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final hasLines = basket.lines.isNotEmpty;
    final hold = AppButton(
      PosKeys.hold,
      icon: AppIcons.block,
      onPressed: c.editable && hasLines ? _hold : null,
      variant: AppButtonVariant.outlined,
      size: AppButtonSize.small,
    );
    final quickCash = PosAction(
      PosKeys.quickCash,
      icon: AppIcons.payment,
      primary: true,
      large: true,
      expand: true,
      onPressed: c.canPay ? _quickCash : null,
    );
    final pay = PosAction(
      PosKeys.pay,
      icon: AppIcons.payment,
      primary: true,
      large: true,
      expand: true,
      onPressed: c.canPay ? _pay : null,
    );
    final colors = Theme.of(context).colorScheme;
    return AppCard(
      padding: AppSpacing.none,
      child: ColoredBox(
        color: Color.alphaBlend(
          colors.primaryContainer.withValues(alpha: 0.4),
          colors.surface,
        ),
        child: Padding(
          padding: context.ui.padding.all(AppSpacing.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (discountAmount > Decimal.zero) ...[
                PosSummaryRow(
                  label: PosKeys.discount,
                  labelType: AppTextType.bodySmall,
                  muted: true,
                  value: posMoney(c, Money(discountAmount, basket.currency)),
                ),
                context.ui.spacing.gap(AppSpacing.xs),
              ],
              if (c.draft?['tax'] case final Object tax) ...[
                PosSummaryRow(
                  label: PosKeys.tax,
                  labelType: AppTextType.bodySmall,
                  muted: true,
                  value: posMoney(c, Money.fromRaw(tax, basket.currency)),
                ),
                context.ui.spacing.gap(AppSpacing.xs),
              ],
              InkWell(
                key: const ValueKey('pos.due'),
                onTap: () => _updateUi(() => _expandedDue = !_expandedDue),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: AppText(
                      PosKeys.total,
                      type: AppTextType.titleMedium,
                      color: muted,
                    ),
                  ),
                  SizedBox(width: context.ui.spacing.sm),
                  posMoney(c, amount, large: true, approx: serverTotal == null),
                ],
                ),
              ),
              if (_expandedDue && basket.pending == null)
                _summaryBreakdown(context, basket),
              if (basket.pending != null) ...[
                context.ui.spacing.gap(AppSpacing.xs),
                PosAction(
                  PosKeys.recover,
                  icon: AppIcons.refresh,
                  primary: true,
                  large: true,
                  expand: true,
                  onPressed: c.busy || !c.online
                      ? null
                      : () => c.recover(startNextSale: true),
                ),
              ] else if (!_compact &&
                  c.removed == null && !c.can('sales.discount')) ...[
                context.ui.spacing.gap(AppSpacing.xs),
                Row(
                  children: [
                    Flexible(child: hold),
                    SizedBox(width: context.ui.spacing.xs),
                    Expanded(child: quickCash),
                    SizedBox(width: context.ui.spacing.xs),
                    Expanded(child: pay),
                  ],
                ),
              ] else ...[
                context.ui.spacing.gap(AppSpacing.xs),
                Wrap(
                  spacing: context.ui.spacing.xs,
                  runSpacing: context.ui.spacing.xs,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    if (c.removed != null)
                      AppButton(
                        PosKeys.undo,
                        icon: AppIcons.undo,
                        onPressed: c.editable ? c.undo : null,
                        variant: AppButtonVariant.outlined,
                        size: AppButtonSize.small,
                      ),
                    if (c.can('sales.discount'))
                      AppDropdownMenu(
                        anchorBuilder: (context, toggle, open) {
                          _toggleDiscount = toggle;
                          return AppButton(
                            PosKeys.discount,
                            onPressed: c.editable ? toggle : null,
                            variant: AppButtonVariant.outlined,
                          );
                        },
                        children: [
                          SizedBox(
                            width: AppComponentSize.fieldMediumWidth.of(context),
                            child: PosInlineDiscount(
                              controller: c,
                              onApplied: () => _toggleDiscount?.call(),
                            ),
                          ),
                        ],
                      ),
                    hold,
                  ],
                ),
                context.ui.spacing.gap(AppSpacing.xs),
                Row(
                  children: [
                    Expanded(child: quickCash),
                    SizedBox(width: context.ui.spacing.xs),
                    Expanded(child: pay),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryBreakdown(BuildContext context, PosBasket basket) {
    final lineDiscounts = basket.lines.fold<Decimal>(
      Decimal.zero,
      (sum, line) => sum + line.discount,
    );
    Widget detail(AppKey key, Decimal value) => PosSummaryRow(
      label: key,
      labelType: AppTextType.bodySmall,
      muted: true,
      value: posMoney(c, Money(value, basket.currency)),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        detail(PosWorkspaceKeys.subtotal, c.gross() - lineDiscounts),
        detail(PosWorkspaceKeys.lineDiscounts, lineDiscounts),
        detail(PosWorkspaceKeys.invoiceDiscount, posDecimal(basket.discount)),
        if (c.draft?['tax'] case final Object tax)
          detail(PosKeys.tax, posDecimal(tax)),
      ],
    );
  }
}