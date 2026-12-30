part of 'pos_sale.dart';

extension _PosSaleLayout on _PosSaleState {
  Widget _buildLayout(BuildContext context) {
    final basket = c.basket!;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f2): _search,
        const SingleActivator(LogicalKeyboardKey.f4): () =>
            _dialog(() => showPosCustomer(context, c)),
        const SingleActivator(LogicalKeyboardKey.f6): () {
          if (c.can('sales.discount') && c.editable) {
            _toggleDiscount?.call();
          }
        },
        const SingleActivator(LogicalKeyboardKey.f8): _pay,
        const SingleActivator(LogicalKeyboardKey.f9): _hold,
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
        catalogFirst: true,
        compactMode: _compact,
        header: _buildHeader(context),
        cartHeader: basket.pending == null ? _buildCartHeader(context) : null,
        cart: PosCart(
          controller: c,
          selected: selected,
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
                  c.shift!.terminalId,
                  basket.listId,
                  basket.currency,
                )),
                controller: c,
                focus: searchFocus,
                scanService: widget.scanService,
                onScan: _scan,
                onAdded: _focus,
              )
            : null,
        mobileCatalogAction: basket.pending == null
            ? AppButton(
                PosKeys.search,
                icon: AppIcons.search,
                expand: true,
                onPressed: c.editable ? _search : null,
                size: AppButtonSize.small,
                variant: AppButtonVariant.outlined,
              )
            : null,
        summary: _buildSummary(context, basket),
      ),
    );
  }

  Widget _buildSummary(BuildContext context, PosBasket basket) {
    final discountAmount = posDecimal(basket.discount);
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
                  if (basket.lines.isNotEmpty) ...[
                    Flexible(
                      child: AppText.raw(
                        PosWorkspaceKeys.lines.tr(
                          context: context,
                          namedArgs: {'count': basket.lines.length.toString()},
                        ),
                        type: AppTextType.bodySmall,
                        color: muted,
                        maxLines: 1,
                        useEllipsis: true,
                      ),
                    ),
                    SizedBox(width: context.ui.spacing.xs),
                  ],
                  Flexible(
                    flex: 3,
                    child: posMoney(c, basket.estimate, large: true, approx: true),
                  ),
                ],
              ),
              if (basket.pending != null) ...[
                context.ui.spacing.gap(AppSpacing.xs),
                PosAction(
                  PosKeys.recover,
                  icon: AppIcons.refresh,
                  primary: true,
                  large: true,
                  expand: true,
                  onPressed: c.busy || !c.online ? null : c.recover,
                ),
              ] else if (!_compact &&
                  c.removed == null && !c.can('sales.discount')) ...[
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
                pay,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
