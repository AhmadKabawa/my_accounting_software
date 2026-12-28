part of 'pos_sale.dart';

extension _PosSaleLayout on _PosSaleState {
  Widget _buildLayout(BuildContext context) {
    final basket = c.basket!;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f2): _search,
        const SingleActivator(LogicalKeyboardKey.f4): () {
          if (c.editable) _dialog(() => showPosCustomer(context, c));
        },
        const SingleActivator(LogicalKeyboardKey.f6): () {
          if (c.can('sales.discount') && c.editable) {
            _discount();
          }
        },
        const SingleActivator(LogicalKeyboardKey.f8, includeRepeats: false):
            _pay,
        const SingleActivator(LogicalKeyboardKey.f9, includeRepeats: false):
            _hold,
        if (!_textEditing && !modal) ...{
          const SingleActivator(LogicalKeyboardKey.numpadAdd): () =>
              _adjust(true),
          const SingleActivator(LogicalKeyboardKey.numpadSubtract): () =>
              _adjust(false),
          const SingleActivator(LogicalKeyboardKey.delete): () {
            if (!_textEditing &&
                !modal &&
                c.editable &&
                selected >= 0 &&
                selected < c.basket!.lines.length) {
              _remove(selected);
            }
          },
        },
        const SingleActivator(LogicalKeyboardKey.escape): () {},
      },
      child: PosLayout(
        header: _buildHeader(context),
        cartHeader: basket.pending == null ? _buildCartHeader(context) : null,
        cart: PosCart(
          key: ValueKey(basket.uuid),
          controller: c,
          selected: selected,
          scrollController: cartScroll,
          onSelected: (i) {
            _updateUi(() => selected = i);
            _focus();
          },
          onQuantity: _qty,
          onDiscount: _discount,
          onStock: _stock,
          onRemove: _remove,
          onVariant: _variant,
        ),
        catalog: basket.pending == null
            ? PosCatalog(
                key: ValueKey((
                  c.session,
                  basket.uuid,
                  c.shift!.terminalId,
                  basket.listId,
                  basket.currency,
                )),
                controller: c,
                focus: searchFocus,
                scanService: widget.scanService,
                onScan: _scan,
                onAdded: _added,
              )
            : null,
        mobileCatalogAction: basket.pending == null
            ? Row(
                children: [
                  Expanded(
                    child: AppButton(
                      PosKeys.search,
                      icon: AppIcons.search,
                      expand: true,
                      onPressed: c.editable ? _search : null,
                      size: AppButtonSize.small,
                      variant: AppButtonVariant.outlined,
                    ),
                  ),
                  AppIconButton(
                    AppIcons.productsPricing,
                    tooltipKey: PosCounterKeys.checkPrice,
                    onPressed: c.editable ? _checkPrice : null,
                  ),
                ],
              )
            : null,
        summary: _buildSummary(context, basket),
      ),
    );
  }

  Widget _buildSummary(BuildContext context, PosBasket basket) {
    final discountAmount = posDecimal(basket.discount);
    final savings = basket.lines.fold(
      Decimal.zero,
      (sum, line) => sum + line.discount,
    );
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final hasLines = basket.lines.isNotEmpty;
    final hold = AppButton(
      PosKeys.hold,
      icon: AppIcons.block,
      onPressed: c.editable && hasLines ? _hold : null,
      variant: AppButtonVariant.outlined,
      size: AppButtonSize.small,
    );
    final pay = PosAction(
      PosKeys.pay,
      icon: AppIcons.payment,
      primary: true,
      large: true,
      expand: true,
      onPressed: c.canPay ? _pay : null,
    );
    return AppCard(
      padding: AppSpacing.xs,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasLines && (!c.can('sales.post') || !c.can('finance.payments')))
            const AppText(PosKeys.noPermission, type: AppTextType.bodySmall),
          if (savings.sign > 0)
            PosSummaryRow(
              label: PosCounterKeys.lineSavings,
              labelType: AppTextType.bodySmall,
              value: posMoney(c, Money(savings, basket.currency)),
            ),
          if (discountAmount > Decimal.zero) ...[
            PosSummaryRow(
              label: PosCounterKeys.invoice,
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
          Row(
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
              Flexible(
                flex: 3,
                child: c.draft?['total_amount'] != null
                    ? posMoney(
                        c,
                        Money.fromRaw(
                          c.draft!['total_amount'],
                          basket.currency,
                        ),
                        large: true,
                      )
                    : posMoney(c, basket.estimate, large: true, approx: true),
              ),
            ],
          ),
          if (basket.pending != null) ...[
            context.ui.spacing.gap(AppSpacing.xs),
            const InlineBanner(
              messageKey: PosKeys.uncertain,
              variant: InlineBannerVariant.warning,
              selectable: false,
            ),
            PosAction(
              PosKeys.recover,
              icon: AppIcons.refresh,
              primary: true,
              large: true,
              expand: true,
              onPressed: c.busy || !c.online ? null : c.recover,
            ),
          ] else if (!PosLayout.compact(context) &&
              c.removed == null &&
              !c.can('sales.discount')) ...[
            context.ui.spacing.gap(AppSpacing.xs),
            Row(
              children: [
                Flexible(child: hold),
                SizedBox(width: context.ui.spacing.xs),
                Expanded(flex: 2, child: pay),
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
                  AppButton(
                    PosKeys.discount,
                    icon: AppIcons.productsPricing,
                    onPressed: c.editable && hasLines ? _discount : null,
                    variant: AppButtonVariant.outlined,
                    size: AppButtonSize.small,
                  ),
                hold,
              ],
            ),
            context.ui.spacing.gap(AppSpacing.xs),
            pay,
          ],
        ],
      ),
    );
  }
}
