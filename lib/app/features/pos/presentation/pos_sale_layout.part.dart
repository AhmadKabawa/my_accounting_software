// ignore_for_file: invalid_use_of_protected_member

part of 'pos_sale.dart';

extension _PosSaleLayout on _PosSaleState {
  Widget _buildLayout(BuildContext context) {
    final basket = c.basket!;
    final elapsed = DateTime.now().difference(
      DateTime.parse(c.shift!['opened_at'] as String),
    );
    final terminal = (c.shift!['pos_terminals'] as Map)['name'].toString();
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
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: context.ui.spacing.sm,
              runSpacing: context.ui.spacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AppText.raw(terminal, type: AppTextType.titleMedium),
                AppText.raw(c.access.state.snapshot!.username),
                AppText.raw(
                  '${elapsed.inHours}:${(elapsed.inMinutes % 60).toString().padLeft(2, '0')}',
                ),
                AppText(c.online ? PosKeys.online : PosKeys.offline),
                AppButton.raw(
                  '${PosKeys.held.tr(context: context)} ($heldCount)',
                  onPressed: c.editable ? this._held : null,
                  variant: AppButtonVariant.outlined,
                ),
                AppButton(
                  PosKeys.exit,
                  onPressed: c.busy ? null : widget.onExit,
                  variant: AppButtonVariant.outlined,
                ),
                if (c.can('reconcile.cash'))
                  AppButton(
                    PosKeys.close,
                    onPressed: c.busy || basket.pending != null
                        ? null
                        : widget.onClose,
                    variant: AppButtonVariant.outlined,
                  ),
              ],
            ),
            if (basket.pending == null) ...[
              AppScanInput(
                scanService: widget.scanService,
                onScan: this._scan,
                focusNode: scanFocus,
                enabled: c.editable,
                labelKey: PosKeys.scan,
              ),
              Wrap(
                spacing: context.ui.spacing.sm,
                children: [
                  AppButton.raw(
                    basket.customerName ??
                        PosKeys.customer.tr(context: context),
                    onPressed: c.editable
                        ? () => this._dialog(() => showPosCustomer(context, c))
                        : null,
                    variant: AppButtonVariant.outlined,
                  ),
                  AppButton(
                    PosKeys.sound,
                    onPressed: () {
                      setState(() => c.sound = !c.sound);
                      _focus();
                    },
                    variant: c.sound
                        ? AppButtonVariant.primary
                        : AppButtonVariant.outlined,
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: PosPicker<int>(
                      label: PosKeys.priceList,
                      selected: basket.listId,
                      enabled: c.editable,
                      options: c.priceLists
                          .map(
                            (p) => AppEntityOption(
                              value: p['price_list_id'] as int,
                              label:
                                  '${p['name']} · ${(p['price_type'] == 'RETAIL'
                                      ? PosKeys.retail
                                      : p['price_type'] == 'WHOLESALE'
                                      ? PosKeys.wholesale
                                      : PosKeys.priceList).tr(context: context)}',
                            ),
                          )
                          .toList(),
                      onChanged: (id) async {
                        if (id == null || id == basket.listId) return;
                        final list = c.priceLists.firstWhere(
                          (p) => p['price_list_id'] == id,
                        );
                        await this._reprice(list, list['currency_id'] as int);
                      },
                    ),
                  ),
                  Expanded(
                    child: PosPicker<int>(
                      label: PosKeys.currency,
                      selected: basket.currency,
                      enabled: c.editable,
                      options: c.currencies.values
                          .where((v) => v['is_active'] == true)
                          .map(
                            (v) => AppEntityOption(
                              value: v['id'] as int,
                              label: v['code'].toString(),
                            ),
                          )
                          .toList(),
                      onChanged: (id) async {
                        if (id != null && id != basket.currency)
                          await this._reprice(
                            c.priceLists.firstWhere(
                              (p) => p['price_list_id'] == basket.listId,
                            ),
                            id,
                          );
                      },
                    ),
                  ),
                ],
              ),
            ],
            if (scanFlash)
              Semantics(
                liveRegion: true,
                child: const AppText(
                  PosKeys.scanned,
                  type: AppTextType.titleSmall,
                ),
              ),
            PosNotice(controller: c),
          ],
        ),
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
            posMoney(c, basket.estimate, large: true, approx: true),
            if (c.draft?['tax'] case final Object tax) ...[
              const AppText(PosKeys.tax),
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
              Wrap(
                spacing: context.ui.spacing.xs,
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
              if (!c.online)
                const AppText(PosKeys.offline)
              else if (!c.can('sales.post') ||
                  !c.can('finance.payments') ||
                  !c.can('sales.create'))
                const AppText(PosKeys.payNotAllowed)
              else if (basket.lines.isEmpty)
                const AppText(PosKeys.payEmpty),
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
