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
        cartHeader: basket.pending == null
            ? _buildCartHeader(context)
            : null,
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
                onPressed: c.editable ? this._search : null,
                size: AppButtonSize.large,
              )
            : null,
        summary: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppText(PosKeys.estimated),
            context.ui.spacing.gap(AppSpacing.xs),
            posMoney(c, basket.estimate, large: true, approx: true),
            if (c.draft?['tax'] case final Object tax) ...[
              context.ui.spacing.gap(AppSpacing.sm),
              const AppText(PosKeys.tax),
              context.ui.spacing.gap(AppSpacing.xs),
              posMoney(c, Money.fromRaw(tax, basket.currency)),
            ],
            if (basket.pending != null)
              PosAction(
                PosKeys.recover,
                primary: true,
                large: true,
                onPressed: c.busy || !c.online ? null : c.recover,
              )
            else ...[
              context.ui.spacing.gap(AppSpacing.sm),
              Wrap(
                spacing: context.ui.spacing.sm,
                runSpacing: context.ui.spacing.xs,
                children: [
                  if (c.removed != null)
                    AppButton(
                      PosKeys.undo,
                      onPressed: c.editable ? c.undo : null,
                      variant: AppButtonVariant.outlined,
                    ),
                  if (c.can('sales.discount'))
                    AppButton(
                      PosKeys.discount,
                      onPressed: c.editable ? () => this._discount() : null,
                      variant: AppButtonVariant.outlined,
                    ),
                  AppButton(
                    PosKeys.hold,
                    onPressed: c.editable && basket.lines.isNotEmpty
                        ? this._hold
                        : null,
                    variant: AppButtonVariant.outlined,
                  ),
                  AppButton(
                    PosKeys.refreshPrices,
                    onPressed: c.editable && basket.lines.isNotEmpty
                        ? () async {
                            await this._dialog(() async {
                              if (await posConfirm(
                                context,
                                PosKeys.priceChanged,
                              ))
                                await c.refreshPrices();
                            });
                          }
                        : null,
                    variant: AppButtonVariant.outlined,
                  ),
                  AppButton(
                    PosKeys.clear,
                    onPressed: c.editable && basket.lines.isNotEmpty
                        ? () async {
                            await this._dialog(() async {
                              if (await posConfirm(
                                context,
                                PosKeys.clearConfirm,
                              ))
                                await c.clear();
                            });
                          }
                        : null,
                    variant: AppButtonVariant.outlined,
                  ),
                ],
              ),
              context.ui.spacing.gap(AppSpacing.sm),
              if (!c.online)
                const AppText(PosKeys.offline)
              else if (!c.can('sales.post') ||
                  !c.can('finance.payments') ||
                  !c.can('sales.create'))
                const AppText(PosKeys.payNotAllowed)
              else if (basket.lines.isEmpty)
                const AppText(PosKeys.payEmpty),
              context.ui.spacing.gap(AppSpacing.sm),
              PosAction(
                PosKeys.pay,
                primary: true,
                large: true,
                onPressed: c.canPay ? this._pay : null,
              ),
            ],
            if (!PosLayout.compact(context))
              const AppText(PosKeys.shortcuts, type: AppTextType.bodySmall),
          ],
        ),
      ),
    );
  }
}
