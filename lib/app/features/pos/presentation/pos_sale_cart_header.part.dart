part of 'pos_sale.dart';

extension _PosSaleCartHeader on _PosSaleState {
  String _pricingChipLabel(BuildContext context, PosBasket basket) {
    final currencyCode = posCurrencyName(c, basket.currency);
    final matches = c.priceLists.where(
      (p) => p['price_list_id'] == basket.listId,
    );
    if (matches.isEmpty) return currencyCode;
    final list = matches.first;
    final name = list['name']?.toString() ?? '';
    return name.isEmpty ? currencyCode : '$name · $currencyCode';
  }

  Widget _buildCartHeader(BuildContext context) {
    final basket = c.basket!;
    final hasCustomer = basket.customerName != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PosBasketTabs(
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
        ),
        context.ui.spacing.gap(AppSpacing.xs),
        Row(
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
        ),
        context.ui.spacing.gap(AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: AppButton.raw(
                _pricingChipLabel(context, basket),
                icon: showPricingControls ? AppIcons.collapse : AppIcons.expand,
                size: AppButtonSize.small,
                variant: showPricingControls
                    ? AppButtonVariant.primary
                    : AppButtonVariant.outlined,
                onPressed: () =>
                    _updateUi(() => showPricingControls = !showPricingControls),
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
        if (showPricingControls) ...[
          context.ui.spacing.gap(AppSpacing.xs),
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
                    await _reprice(list, list['currency_id'] as int);
                  },
                ),
              ),
              SizedBox(width: context.ui.spacing.xs),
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
                    if (id != null && id != basket.currency) {
                      await _reprice(
                        c.priceLists.firstWhere(
                          (p) => p['price_list_id'] == basket.listId,
                        ),
                        id,
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
