part of 'product_price_panel.dart';

extension _PricePanelView on _ProductPricePanelState {
  Widget _buildPanel(BuildContext context) {
    final product = widget.request.product;
    final ids = _ids;
    return WorkPanelShell(
      showSizeControls: false,
      title: ProductTaskKeys.price,
      identity:
          widget.request.header?.call(_busy) ??
          ProductIdentityStrip(product: product),
      scope: ScopePicker<int>(
        scope: _scope,
        colors: [
          for (final color in product.colors)
            ScopeOption(color.id, color.name, swatchHex: color.swatchHex),
        ],
        sizes: [
          for (final size in product.sizes) ScopeOption(size.id, size.name),
        ],
        variants: [
          for (final variant in product.variants)
            ScopeOption(variant.id, variant.sku),
        ],
        readOnly: _busy || widget.request.readOnly,
        onChanged: (scope) {
          _scope = scope;
          widget.request.onScopeChanged?.call(scope);
          _dirty();
        },
      ),
      controller: widget.request.controller,
      saveMode: WorkPanelSaveMode.immediate,
      busy: _busy,
      onClose: widget.request.onClose,
      onExecute: widget.request.readOnly ? null : _execute,
      executionEnabled: _valid && _previewReady,
      executeLabel: ProductPriceKeys.apply,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          if (widget.request.readOnly) const AppText(ProductTaskKeys.readOnly),
          if (widget.lists.isEmpty) const AppText(ProductPriceKeys.noLists),
          ProductPriceListField(
            options: [
              for (final list in widget.lists)
                AppEntityOption(
                  value: list.id,
                  label: list.name,
                  code: list.code,
                ),
            ],
            selectedId: _list?.id,
            enabled: !_busy,
            readOnly: widget.request.readOnly,
            onChanged: (id) => _selectList([?id]),
          ),
          if (_list != null && _currencies.isNotEmpty)
            ProductPriceCurrencyField(
              currencies: [
                for (final item in _currencies) (id: item.id, code: item.code),
              ],
              selectedId: _currency?.id,
              enabled: !_busy,
              readOnly: widget.request.readOnly,
              onChanged: _selectCurrency,
            )
          else if (_list != null) ...[
            const AppText(ProductPriceKeys.unresolved),
            AppButton(
              ProductPriceKeys.loadCurrency,
              onPressed: _busy ? null : _resolveCurrency,
            ),
          ],
          AppMoneyInput.amount(
            controller: _amount,
            amountLabel: ProductPriceKeys.amount,
            enabled: !_busy && !widget.request.readOnly && _currency != null,
            onAmountChanged: (_) => _dirty(),
          ),
          if (ids.length > 500) const AppText(ProductPriceKeys.maxTargets),
          if (!widget.request.readOnly && !_previewReady)
            AppButton(
              ProductPriceKeys.preview,
              variant: AppButtonVariant.secondary,
              onPressed: _valid && !_busy ? _previewImpact : null,
            ),
          if (_previewAttempted && _preview == null && _failure == null)
            const AppText(ProductPriceKeys.previewUnavailable),
          if (_failure case final failure?) AppText(failure.messageKey),
        ],
      ),
      impact: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          ScopeSummary(
            total: product.variants.length,
            selectedLabels: [
              for (final row in product.variants)
                if (ids.contains(row.id)) row.sku,
            ],
          ),
          if (_previewReady)
            ProductPricePreviewTable(
              preview: _preview!,
              currencyCode: _currency!.code,
              labels: {for (final row in product.variants) row.id: row.sku},
            ),
        ],
      ),
    );
  }
}
