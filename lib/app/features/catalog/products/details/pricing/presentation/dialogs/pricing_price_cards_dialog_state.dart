part of 'pricing_price_cards_dialog.dart';

extension _PricingPriceCardsDialogData on _PricingPriceCardsDialogState {
  String get _productName => widget.cubit.state.productName?.trim() ?? '';

  List<ProductDetailsBarcode> get _activeBarcodes =>
      _barcodeEntries.where((entry) => entry.isActive).toList();

  Map<int, ProductDetailsBarcode> get _primaryBarcodes => {
    for (final entry in _barcodeEntries)
      if (entry.isActive && entry.isPrimary) entry.variantId: entry,
  };

  List<ProductVariantPricing> get _selectedRows =>
      PriceCardSelection.filter(
        variants: widget.state.variants,
        mode: _mode,
        isActive: (row) => row.isActive,
        idOf: (row) => row.variantId,
        colorOf: (row) => row.colorName,
        sizeOf: (row) => row.sizeName,
        color: _color,
        size: _size,
        manualIds: _manualIds,
        scannedIds: _scannedIds,
      );

  List<String> get _colors => widget.state.variants
      .map((row) => row.colorName)
      .whereType<String>()
      .where((value) => value.trim().isNotEmpty)
      .toSet()
      .toList()
    ..sort();

  List<String> get _sizes => widget.state.variants
      .map((row) => row.sizeName)
      .whereType<String>()
      .where((value) => value.trim().isNotEmpty)
      .toSet()
      .toList()
    ..sort();

  List<PricingPriceCard> get _cards {
    final base = widget.state.selectedPriceList;
    if (base == null || _productName.isEmpty) return const [];
    final baseRows = {
      for (final row in widget.state.pricesByPriceList[base.id] ?? const <ProductVariantPricing>[])
        row.variantId: row,
    };
    final secondRows = _secondList == null
        ? const <int, ProductVariantPricing>{}
        : {
            for (final row in widget.state.pricesByPriceList[_secondList!.id] ?? const <ProductVariantPricing>[])
              row.variantId: row,
          };
    final barcodes = _primaryBarcodes;
    final cards = <PricingPriceCard>[];
    for (final selected in _selectedRows) {
      final priced = baseRows[selected.variantId];
      if (priceCardExclusionReason(
            hasPrice: priced?.effectivePrice != null,
            hasApprovedExchangeRate: priced?.priceSource.toUpperCase() != 'NO_RATE',
          ) !=
          null) {
        continue;
      }
      final second = secondRows[selected.variantId];
      if (_withSecondPrice &&
          priceCardExclusionReason(
                hasPrice: second?.effectivePrice != null,
                hasApprovedExchangeRate: second?.priceSource.toUpperCase() != 'NO_RATE',
              ) !=
              null) {
        continue;
      }
      final barcode = barcodes[selected.variantId];
      cards.add(PricingPriceCard(
        productName: _productName,
        sku: selected.sku,
        colorName: selected.colorName,
        sizeName: selected.sizeName,
        barcode: barcode?.barcode,
        barcodeType: barcode?.barcodeType,
        price: priced!.effectivePrice!,
        currencyCode: base.currencyCode,
        secondPrice: _withSecondPrice ? second!.effectivePrice : null,
        secondCurrencyCode: _withSecondPrice ? _secondList!.currencyCode : null,
        fixedNonBase: priced.fixedNonBase,
        originalAmount: priced.originalAmount,
        originalCurrencyCode: priced.originalCurrencyId == null
            ? null
            : widget.state.currenciesById[priced.originalCurrencyId]?.code ?? priced.originalCurrencyId.toString(),
        fixedNonBaseLabel: widget.fixedNonBaseLabel,
        originalPriceLabel: widget.originalPriceLabel,
        secondFixedNonBase: _withSecondPrice && second!.fixedNonBase,
        secondOriginalAmount: _withSecondPrice ? second!.originalAmount : null,
        secondOriginalCurrencyCode: _withSecondPrice && second!.originalCurrencyId != null
            ? widget.state.currenciesById[second!.originalCurrencyId]?.code ?? second!.originalCurrencyId.toString()
            : null,
      ));
    }
    return cards;
  }

  List<String> get _exclusions {
    final base = widget.state.selectedPriceList;
    if (base == null) return const [];
    final baseRows = {
      for (final row in widget.state.pricesByPriceList[base.id] ?? const <ProductVariantPricing>[])
        row.variantId: row,
    };
    final secondRows = _secondList == null
        ? const <int, ProductVariantPricing>{}
        : {
            for (final row in widget.state.pricesByPriceList[_secondList!.id] ?? const <ProductVariantPricing>[])
              row.variantId: row,
          };
    final reasons = <String>[];
    for (final row in _selectedRows) {
      final price = baseRows[row.variantId];
      final baseReason = priceCardExclusionReason(
        hasPrice: price?.effectivePrice != null,
        hasApprovedExchangeRate: price?.priceSource.toUpperCase() != 'NO_RATE',
      );
      if (baseReason == PriceCardExclusionReason.missingPrice) {
        reasons.add('${row.sku}: ${widget.priceMissingLabel}');
      } else if (baseReason == PriceCardExclusionReason.missingExchangeRate) {
        reasons.add('${row.sku}: ${widget.rateMissingLabel}');
      } else if (_withSecondPrice) {
        final second = secondRows[row.variantId];
        final secondReason = priceCardExclusionReason(
          hasPrice: second?.effectivePrice != null,
          hasApprovedExchangeRate: second?.priceSource.toUpperCase() != 'NO_RATE',
        );
        if (secondReason == PriceCardExclusionReason.missingPrice) {
          reasons.add('${row.sku}: ${widget.priceMissingLabel}');
        } else if (secondReason == PriceCardExclusionReason.missingExchangeRate) {
          reasons.add('${row.sku}: ${widget.rateMissingLabel}');
        }
      }
    }
    return reasons;
  }
}
