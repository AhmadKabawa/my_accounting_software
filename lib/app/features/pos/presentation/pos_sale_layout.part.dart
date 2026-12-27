// ignore_for_file: invalid_use_of_protected_member

part of 'pos_sale.dart';

extension _PosSaleLayout on _PosSaleState {
  Widget _buildLayout(BuildContext context) {
    final basket = c.basket!;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f2): this._search,
        const SingleActivator(LogicalKeyboardKey.f4): () =>
            this._dialog(() => showPosCustomer(context, c)),
        const SingleActivator(LogicalKeyboardKey.f6): () => this._discount(),
        const SingleActivator(LogicalKeyboardKey.f8): this._pay,
        const SingleActivator(LogicalKeyboardKey.f9): this._hold,
        if (!_textEditing && !modal) ...{
          const SingleActivator(LogicalKeyboardKey.numpadAdd): () =>
              this._adjust(true),
          const SingleActivator(LogicalKeyboardKey.numpadSubtract): () =>
              this._adjust(false),
          const SingleActivator(LogicalKeyboardKey.delete): () {
            if (!_textEditing &&
                !modal &&
                c.editable &&
                selected >= 0 &&
                selected < c.basket!.lines.length) {
              this._remove(selected);
            }
          },
        },
        // Dialogs/sheets own their focused subtree. With no overlay open a
        // cashier must use the explicit exit action; Escape is harmless.
        const SingleActivator(LogicalKeyboardKey.escape): () {},
      },
      child: PosLayout(
        header: _buildHeader(context),
        scanInput: basket.pending == null
            ? AppScanInput(
                scanService: widget.scanService,
                onScan: this._scan,
                focusNode: scanFocus,
                enabled: c.editable,
                labelKey: PosKeys.scan,
              )
            : null,
        cartHeader: basket.pending == null ? _buildCartHeader(context) : null,
        cart: PosCart(
          controller: c,
          selected: selected,
          onSelected: (i) {
            setState(() => selected = i);
            _focus();
          },
          onQuantity: this._qty,
          onDiscount: this._discount,
          onStock: this._stock,
          onRemove: this._remove,
          onVariant: this._variant,
        ),
        catalog: basket.pending == null
            ? PosCatalog(
                key: ValueKey((basket.listId, basket.currency)),
                controller: c,
                focus: searchFocus,
                onAdded: _focus,
              )
            : null,
        mobileCatalogAction: basket.pending == null
            ? AppButton(
                PosKeys.search,
                icon: AppIcons.search,
                expand: true,
                onPressed: c.editable ? this._search : null,
                size: AppButtonSize.large,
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
    return AppCard(
      padding: AppSpacing.sm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (discountAmount > Decimal.zero) ...[
            PosSummaryRow(
              label: PosKeys.discount,
              muted: true,
              value: posMoney(c, Money(discountAmount, basket.currency)),
            ),
            context.ui.spacing.gap(AppSpacing.xs),
          ],
          if (c.draft?['tax'] case final Object tax) ...[
            PosSummaryRow(
              label: PosKeys.tax,
              muted: true,
              value: posMoney(c, Money.fromRaw(tax, basket.currency)),
            ),
            context.ui.spacing.gap(AppSpacing.xs),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: AppText(
                  PosKeys.estimated,
                  type: AppTextType.bodySmall,
                  color: muted,
                ),
              ),
              SizedBox(width: context.ui.spacing.sm),
              posMoney(c, basket.estimate, large: true, approx: true),
            ],
          ),
          if (basket.pending != null) ...[
            context.ui.spacing.gap(AppSpacing.sm),
            PosAction(
              PosKeys.recover,
              icon: AppIcons.refresh,
              primary: true,
              large: true,
              expand: true,
              onPressed: c.busy || !c.online ? null : c.recover,
            ),
          ] else ...[
            context.ui.spacing.gap(AppSpacing.sm),
            Wrap(
              spacing: context.ui.spacing.xs,
              runSpacing: context.ui.spacing.xs,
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
                    icon: AppIcons.payment,
                    onPressed: c.editable ? () => this._discount() : null,
                    variant: AppButtonVariant.outlined,
                    size: AppButtonSize.small,
                  ),
                AppButton(
                  PosKeys.hold,
                  icon: AppIcons.block,
                  onPressed: c.editable && hasLines ? this._hold : null,
                  variant: AppButtonVariant.outlined,
                  size: AppButtonSize.small,
                ),
                AppButton(
                  PosKeys.refreshPrices,
                  icon: AppIcons.refresh,
                  onPressed: c.editable && hasLines
                      ? () async {
                          await this._dialog(() async {
                            if (await posConfirm(context, PosKeys.priceChanged))
                              await c.refreshPrices();
                          });
                        }
                      : null,
                  variant: AppButtonVariant.outlined,
                  size: AppButtonSize.small,
                ),
                AppButton(
                  PosKeys.clear,
                  icon: AppIcons.deleteSweep,
                  onPressed: c.editable && hasLines
                      ? () async {
                          await this._dialog(() async {
                            if (await posConfirm(context, PosKeys.clearConfirm))
                              await c.clear();
                          });
                        }
                      : null,
                  variant: AppButtonVariant.outlined,
                  size: AppButtonSize.small,
                ),
              ],
            ),
            if (!c.online) ...[
              context.ui.spacing.gap(AppSpacing.sm),
              const InlineBanner(
                messageKey: PosKeys.offline,
                variant: InlineBannerVariant.warning,
                selectable: false,
              ),
            ] else if (!c.can('sales.post') ||
                !c.can('finance.payments') ||
                !c.can('sales.create')) ...[
              context.ui.spacing.gap(AppSpacing.sm),
              const InlineBanner(
                messageKey: PosKeys.payNotAllowed,
                variant: InlineBannerVariant.warning,
                selectable: false,
              ),
            ] else if (!hasLines) ...[
              context.ui.spacing.gap(AppSpacing.xs),
              AppText(
                PosKeys.payEmpty,
                type: AppTextType.bodySmall,
                color: muted,
              ),
            ],
            context.ui.spacing.gap(AppSpacing.sm),
            PosAction(
              PosKeys.pay,
              icon: AppIcons.payment,
              primary: true,
              large: true,
              expand: true,
              onPressed: c.canPay ? this._pay : null,
            ),
          ],
          if (!PosLayout.compact(context)) ...[
            context.ui.spacing.gap(AppSpacing.xs),
            AppText(
              PosKeys.shortcuts,
              type: AppTextType.bodySmall,
              color: muted,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
