part of 'pricing_price_cards_dialog.dart';

const _compactPriceCardAspectRatio = 50 / 30;
const _standardPriceCardAspectRatio = 70 / 50;

extension _PricingPriceCardsDialogView on _PricingPriceCardsDialogState {
  Widget buildView(BuildContext context) {
    final selected = _selectedRows;
    final cards = _cards;
    final barcodes = _primaryBarcodes;
    final modes = [
      AppChipOption(value: PriceCardSelectionMode.all, label: ProductPricingKeys.priceCardsAll.tr(context: context)),
      AppChipOption(value: PriceCardSelectionMode.color, label: widget.colorLabel),
      AppChipOption(value: PriceCardSelectionMode.size, label: widget.sizeLabel),
      AppChipOption(value: PriceCardSelectionMode.manual, label: widget.manualLabel),
      AppChipOption(value: PriceCardSelectionMode.scan, label: widget.scanLabel),
    ];
    final manualOptions = [
      for (final row in widget.state.variants.where((row) => row.isActive))
        AppChipOption(value: row.variantId, label: '${row.colorName ?? ''} ${row.sizeName ?? ''} · ${row.sku}'),
    ];
    final scannedOptions = [
      for (final row in widget.state.variants.where((row) => _scannedIds.contains(row.variantId)))
        AppChipOption(value: row.variantId, label: row.sku),
    ];
    final productName = _productName;
    return AppFormDialog(
      titleKey: widget.titleKey,
      onSave: _submit,
      saveLabelKey: null,
      cancelLabelKey: null,
      saveEnabled: selected.isNotEmpty && cards.isNotEmpty && !_barcodeLoading && _barcodeError == null,
      dirty: false,
      requireDirtyToSave: false,
      errorKey: null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText.raw(widget.selectionLabel),
          AppChipSelect<PriceCardSelectionMode>(
            options: modes,
            selected: {_mode},
            multiple: false,
            onChanged: (value) { if (value.isNotEmpty) updateDialogState(() => _mode = value.first); },
          ),
          if (_mode == PriceCardSelectionMode.color && _colors.isNotEmpty)
            AppChipSelect<String>(
              options: [for (final value in _colors) AppChipOption(value: value, label: value)],
              selected: _color == null ? const {} : {_color!},
              multiple: false,
              searchable: _colors.length > 8,
              onChanged: (value) => updateDialogState(() => _color = value.isEmpty ? null : value.first),
            ),
          if (_mode == PriceCardSelectionMode.size && _sizes.isNotEmpty)
            AppChipSelect<String>(
              options: [for (final value in _sizes) AppChipOption(value: value, label: value)],
              selected: _size == null ? const {} : {_size!},
              multiple: false,
              searchable: _sizes.length > 8,
              onChanged: (value) => updateDialogState(() => _size = value.isEmpty ? null : value.first),
            ),
          if (_mode == PriceCardSelectionMode.manual)
            AppChipSelect<int>(
              options: manualOptions,
              selected: _manualIds,
              onChanged: (value) => updateDialogState(() { _manualIds..clear()..addAll(value); }),
              searchable: true,
            ),
          if (_mode == PriceCardSelectionMode.scan) ...[
            AppScanInput(
              onScan: _scan,
              scanService: widget.scanService,
              enabled: !_barcodeLoading && _barcodeError == null,
            ),
            if (scannedOptions.isNotEmpty)
              AppChipSelect<int>(
                options: scannedOptions,
                selected: _scannedIds,
                onChanged: (value) => updateDialogState(() { _scannedIds..clear()..addAll(value); }),
              ),
          ],
          AppTextField(
            controller: _copies,
            labelKey: ProductPricingKeys.priceCardsCopies,
            keyboardType: TextInputType.number,
            onChanged: (_) => updateDialogState(() {}),
          ),
          AppSwitch(
            value: _withSecondPrice,
            labelKey: ProductPricingKeys.priceCardsSecondPrice,
            onChanged: (value) => updateDialogState(() { _withSecondPrice = value; if (!value) _secondList = null; }),
          ),
          if (_withSecondPrice)
            SearchableDropdown<ProductPricingPriceList>(
              options: widget.state.priceLists.where((list) => list.id != widget.state.selectedPriceList?.id).toList(),
              labelKey: ProductPricingKeys.priceCardsSecondPrice,
              optionLabel: (list) => '${list.name} · ${list.currencyCode}',
              value: _secondList,
              onChanged: (value) => updateDialogState(() => _secondList = value),
              mode: SearchableDropdownMode.panel,
              showAllOption: false,
              clearable: false,
            ),
          AppText.raw(widget.sizeLabelText),
          AppChipSelect<PriceCardSize>(
            options: const [
              AppChipOption(value: PriceCardSize.mm50x30, label: '50 × 30 mm'),
              AppChipOption(value: PriceCardSize.mm70x50, label: '70 × 50 mm'),
            ],
            selected: {_cardSize},
            multiple: false,
            onChanged: (value) { if (value.isNotEmpty) updateDialogState(() => _cardSize = value.first); },
          ),
          AppText.raw(widget.layoutLabel),
          AppChipSelect<PriceCardLayout>(
            options: [
              AppChipOption(value: PriceCardLayout.thermalPage, label: widget.thermalLabel),
              AppChipOption(value: PriceCardLayout.roll, label: ProductPricingKeys.priceCardsRoll.tr(context: context)),
              AppChipOption(value: PriceCardLayout.a4Grid, label: widget.a4Label),
            ],
            selected: {_layout},
            multiple: false,
            onChanged: (value) { if (value.isNotEmpty) updateDialogState(() => _layout = value.first); },
          ),
          AppText.raw('${widget.previewLabel}: ${cards.length * (int.tryParse(_copies.text) ?? 0)}'),
          if (_barcodeLoading || widget.cubit.state.productNameLoading)
            const InlineBanner(messageKey: ProductPricingKeys.priceCardsBarcodeLoading, variant: InlineBannerVariant.info),
          if (_barcodeError != null) ...[
            const InlineBanner(messageKey: ProductPricingKeys.priceCardsBarcodeLoadFailed, variant: InlineBannerVariant.error),
            AppButton(ProductPricingKeys.priceCardsRetry, variant: AppButtonVariant.secondary, onPressed: _loadBarcodes),
          ],
          if (widget.cubit.state.productNameFailure != null) ...[
            const InlineBanner(messageKey: ProductPricingKeys.priceCardsNameLoadFailed, variant: InlineBannerVariant.error),
            AppButton(ProductPricingKeys.priceCardsRetry, variant: AppButtonVariant.secondary, onPressed: _retryProductName),
          ],
          if (selected.any((row) => !barcodes.containsKey(row.variantId)))
            AppText.raw(widget.missingBarcodeLabel),
          if (_exclusions.isNotEmpty) ...[
            AppText.raw(widget.excludedLabel),
            for (final reason in _exclusions) AppText.raw(reason),
          ],
          if (cards.isNotEmpty)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: SizedBox(
                width: context.ui.size.width(AppComponentSize.tableColumnPrimaryMin),
                child: AspectRatio(
                  aspectRatio: _cardSize == PriceCardSize.mm50x30
                      ? _compactPriceCardAspectRatio
                      : _standardPriceCardAspectRatio,
                  child: AppCard(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                        AppText.raw(productName, type: AppTextType.titleSmall, maxLines: 2),
                        AppText.raw('${cards.first.colorName ?? ''} · ${cards.first.sizeName ?? ''} · ${cards.first.sku}'),
                        if (cards.first.barcode != null) AppText.raw(cards.first.barcode!),
                        AppText.raw('${cards.first.fixedNonBase ? '≈' : ''}${cards.first.price} ${cards.first.currencyCode}', type: AppTextType.titleMedium),
                        if (cards.first.fixedNonBase && cards.first.originalAmount != null && cards.first.originalCurrencyCode != null) ...[
                          AppText.raw(widget.fixedNonBaseLabel),
                          AppText.raw('${widget.originalPriceLabel}: ${cards.first.originalAmount} ${cards.first.originalCurrencyCode}'),
                        ],
                        if (cards.first.secondPrice != null)
                          AppText.raw('${cards.first.secondFixedNonBase ? '≈' : ''}${cards.first.secondPrice} ${cards.first.secondCurrencyCode}', type: AppTextType.bodyMedium),
                        if (cards.first.secondFixedNonBase && cards.first.secondOriginalAmount != null && cards.first.secondOriginalCurrencyCode != null) ...[
                          AppText.raw(widget.fixedNonBaseLabel),
                          AppText.raw('${widget.originalPriceLabel}: ${cards.first.secondOriginalAmount} ${cards.first.secondOriginalCurrencyCode}'),
                        ],
                        AppText.raw('${_cardSize == PriceCardSize.mm50x30 ? '50 × 30 mm' : '70 × 50 mm'} · ${_layout == PriceCardLayout.a4Grid ? widget.a4Label : _layout == PriceCardLayout.roll ? ProductPricingKeys.priceCardsRoll.tr(context: context) : widget.thermalLabel}'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (_error != null) AppText.raw(_error!),
        ],
      ),
    );
  }
}
