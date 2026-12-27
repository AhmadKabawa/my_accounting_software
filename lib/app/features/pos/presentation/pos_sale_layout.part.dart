// ignore_for_file: invalid_use_of_protected_member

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
            setState(() => showInlineDiscount = !showInlineDiscount);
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
        header: _buildHeader(context),
        scanInput: basket.pending == null && PosLayout.compact(context)
            ? AppScanInput(
                scanService: widget.scanService,
                onScan: _scan,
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
          onQuantity: _qty,
          onDiscount: _discount,
          onStock: _stock,
          onRemove: _remove,
          onVariant: _variant,
        ),
        catalog: basket.pending == null
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppScanInput(
                    scanService: widget.scanService,
                    onScan: _scan,
                    focusNode: scanFocus,
                    enabled: c.editable,
                    labelKey: PosKeys.scan,
                  ),
                  context.ui.spacing.gap(AppSpacing.xs),
                  Expanded(
                    child: PosCatalog(
                      key: ValueKey((basket.listId, basket.currency)),
                      controller: c,
                      focus: searchFocus,
                      onAdded: _focus,
                    ),
                  ),
                ],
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
    return AppCard(
      padding: AppSpacing.xs,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showInlineDiscount && c.can('sales.discount')) ...[
            PosInlineDiscount(
              controller: c,
              onApplied: () => setState(() => showInlineDiscount = false),
            ),
            context.ui.spacing.gap(AppSpacing.xs),
          ],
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
              posMoney(c, basket.estimate, large: true, approx: true),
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
                    icon: AppIcons.payment,
                    onPressed: c.editable
                        ? () => setState(
                            () => showInlineDiscount = !showInlineDiscount,
                          )
                        : null,
                    variant: showInlineDiscount
                        ? AppButtonVariant.primary
                        : AppButtonVariant.outlined,
                    size: AppButtonSize.small,
                  ),
                AppButton(
                  PosKeys.hold,
                  icon: AppIcons.block,
                  onPressed: c.editable && hasLines ? _hold : null,
                  variant: AppButtonVariant.outlined,
                  size: AppButtonSize.small,
                ),
                AppButton(
                  PosKeys.refreshPrices,
                  icon: AppIcons.refresh,
                  onPressed: c.editable && hasLines
                      ? () async {
                          await _dialog(() async {
                            if (await posConfirm(
                              context,
                              PosKeys.priceChanged,
                            )) {
                              await c.refreshPrices();
                            }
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
                          await _dialog(() async {
                            if (await posConfirm(
                              context,
                              PosKeys.clearConfirm,
                            )) {
                              await c.clear();
                            }
                          });
                        }
                      : null,
                  variant: AppButtonVariant.outlined,
                  size: AppButtonSize.small,
                ),
              ],
            ),
            context.ui.spacing.gap(AppSpacing.xs),
            PosAction(
              PosKeys.pay,
              icon: AppIcons.payment,
              primary: true,
              large: true,
              expand: true,
              onPressed: c.canPay ? _pay : null,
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
