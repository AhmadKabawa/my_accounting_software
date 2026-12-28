part of 'pos_sale.dart';

extension _PosSaleCartHeader on _PosSaleState {
  Widget _buildCartHeader(BuildContext context) {
    final basket = c.basket!;
    final hasCustomer = basket.customerName != null;
    final lists = c.priceLists;
    final currentLists = lists.where(
      (p) => p['price_list_id'] == basket.listId,
    );
    final currentList = currentLists.isEmpty ? null : currentLists.first;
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
                  PosKeys.cashCustomer,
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
            onPressed: c.editable ? () => c.customer(null, null) : null,
          ),
        ],
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (PosLayout.compact(context)) ...[
          tabs,
          context.ui.spacing.gap(AppSpacing.xs),
          customer,
        ] else
          Row(
            children: [
              Expanded(child: tabs),
              SizedBox(width: context.ui.spacing.xs),
              Expanded(child: customer),
            ],
          ),
        context.ui.spacing.gap(AppSpacing.xs),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: AppDropdownMenu(
                anchorBuilder: (context, toggle, open) => AppButton.raw(
                  currentList?['name']?.toString() ??
                      PosKeys.priceList.tr(context: context),
                  icon: AppIcons.expand,
                  expand: true,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.outlined,
                  onPressed: c.editable && lists.isNotEmpty ? toggle : null,
                ),
                children: [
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
                ],
              ),
            ),
            SizedBox(width: context.ui.spacing.xs),
            Expanded(
              flex: 2,
              child: AppDropdownMenu(
                anchorBuilder: (context, toggle, open) => Tooltip(
                  message: PosKeys.invoiceCurrency.tr(context: context),
                  child: AppButton.raw(
                    posCurrencyName(c, basket.currency),
                    key: const ValueKey('pos.invoice.currency'),
                    icon: AppIcons.expand,
                    expand: true,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.outlined,
                    onPressed: c.editable && currentList != null
                        ? toggle
                        : null,
                  ),
                ),
                children: [
                  for (final currency in c.currencies.values)
                    if (currency['is_active'] == true)
                      AppDropdownItem.raw(
                        label: currency['code'].toString(),
                        selected: currency['id'] == basket.currency,
                        onPressed: () async {
                          if (currentList != null &&
                              currency['id'] != basket.currency) {
                            await _reprice(currentList, currency['id'] as int);
                          }
                        },
                      ),
                ],
              ),
            ),
            SizedBox(width: context.ui.spacing.xs),
            AppIconButton(
              c.sound ? AppIcons.notifications : AppIcons.block,
              tooltipKey: PosKeys.sound,
              size: AppButtonSize.small,
              variant: c.sound
                  ? AppButtonVariant.primary
                  : AppButtonVariant.outlined,
              onPressed: () {
                _updateUi(() => c.sound = !c.sound);
                _focus();
              },
            ),
          ],
        ),
        if (hasCustomer && c.customerContext != null)
          PosCustomerBalances(controller: c),
      ],
    );
  }
}
