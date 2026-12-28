part of 'pos_sale.dart';

extension _PosSaleCartHeader on _PosSaleState {
  Widget _buildCartHeader(BuildContext context) {
    final basket = c.basket!;
    final hasCustomer = basket.customerName != null;
    final lists = c.priceLists;
    final tabs = PosBasketTabs(
      controller: c,
      onTabSwitched: (index) async {
        _updateUi(() => selected = 0);
        await c.switchBasketTab(index);
        _focus();
      },
      onTabAdded: () async {
        _updateUi(() => selected = 0);
        await c.addBasketTab();
        _focus();
      },
      onTabClosed: (index) async {
        _updateUi(() => selected = 0);
        await c.closeBasketTab(index);
        if (mounted) _heldCount();
        _focus();
      },
    );
    final customer = Row(
      children: [
        Expanded(
          child: hasCustomer
              ? AppButton.raw(
                  basket.customerName!,
                  icon: AppIcons.person,
                  expand: true,
                  size: AppButtonSize.small,
                  onPressed: c.editable
                      ? () => _dialog(() => showPosCustomer(context, c))
                      : null,
                  variant: AppButtonVariant.outlined,
                )
              : AppButton(
                  PosKeys.customer,
                  icon: AppIcons.customers,
                  expand: true,
                  size: AppButtonSize.small,
                  onPressed: c.editable
                      ? () => _dialog(() => showPosCustomer(context, c))
                      : null,
                  variant: AppButtonVariant.outlined,
                ),
        ),
        if (hasCustomer) ...[
          SizedBox(width: context.ui.spacing.xs),
          AppIconButton(
            AppIcons.close,
            tooltipKey: PosKeys.removeCustomer,
            size: AppButtonSize.small,
            variant: AppButtonVariant.text,
            onPressed: c.editable
                ? () => c.perform(() => c.customer(null, null))
                : null,
          ),
        ],
      ],
    );
    final tools = AppDropdownMenu(
      anchorBuilder: (context, toggle, open) => AppIconButton(
        AppIcons.attributes,
        tooltipKey: PosCounterKeys.basketTools,
        onPressed: c.editable ? toggle : null,
      ),
      children: [
        AppDropdownItem(
          label: PosKeys.sound,
          icon: c.sound ? AppIcons.notifications : AppIcons.block,
          selected: c.sound,
          onPressed: () {
            _updateUi(() => c.sound = !c.sound);
            _focus();
          },
        ),
        if (widget.printer != null) ...[
          if (c.lastReceipt != null)
            AppDropdownItem(
              label: PosCounterKeys.reprint,
              icon: AppIcons.salesInvoices,
              onPressed: () => _printSale(draft: false),
            ),
        ],
        const AppText(PosKeys.priceList, type: AppTextType.bodySmall),
        for (final list in lists)
          AppDropdownItem.raw(
            label: list['name'].toString(),
            selected: list['price_list_id'] == basket.listId,
            onPressed: () async {
              if (list['price_list_id'] != basket.listId) {
                await _reprice(list, basket.currency);
              }
            },
          ),
        AppDropdownItem(
          label: PosKeys.refreshPrices,
          icon: AppIcons.refresh,
          onPressed: c.editable && c.basket!.lines.isNotEmpty
              ? () async {
                  await _dialog(() async {
                    if (await posConfirm(context, PosKeys.priceChanged)) {
                      await c.refreshPrices();
                    }
                  });
                }
              : null,
        ),
        AppDropdownItem(
          label: PosKeys.clear,
          icon: AppIcons.deleteSweep,
          onPressed: c.editable && c.basket!.lines.isNotEmpty
              ? () async {
                  await _dialog(() async {
                    if (await posConfirm(context, PosKeys.clearConfirm)) {
                      await c.clear();
                    }
                  });
                }
              : null,
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        tabs,
        SizedBox(height: context.ui.spacing.xs),
        Row(
          children: [
            Expanded(child: customer),
            if (widget.printer != null)
              AppIconButton(
                AppIcons.printer,
                tooltipKey: PosCounterKeys.printDraft,
                onPressed: c.editable && basket.lines.isNotEmpty
                    ? () => _printSale(draft: true)
                    : null,
                size: AppButtonSize.small,
              ),
            tools,
          ],
        ),
        if (hasCustomer && c.customerContext != null)
          PosCustomerBalances(controller: c),
      ],
    );
  }
}
