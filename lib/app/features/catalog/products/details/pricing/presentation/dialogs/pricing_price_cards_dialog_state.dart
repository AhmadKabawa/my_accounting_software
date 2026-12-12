part of 'pricing_price_cards_dialog.dart';

extension _PricingPriceCardsDialogData on _PricingPriceCardsDialogState {
  String get _productName {
    final identity = widget.scope.latestPreviewSlice<IdentityPreviewSlice>();
    return (identity?.values['name'] as String?)?.trim().isNotEmpty == true
        ? (identity!.values['name'] as String).trim()
        : '';
  }

  Map<int, Map<String, Object?>> get _primaryBarcodes {
    final slice = widget.scope.latestPreviewSlice<BarcodesPreviewSlice>();
    final result = <int, Map<String, Object?>>{};
    for (final entry in slice?.values ?? const <Map<String, Object?>>[]) {
      final id = int.tryParse(entry['variant_id']?.toString() ?? '');
      if (id == null || entry['is_primary'] != true || entry['is_active'] != true) continue;
      result[id] = entry;
    }
    return result;
  }

  List<ProductVariantPricing> get _selectedRows {
    final rows = widget.state.variants.where((row) => row.isActive);
    return switch (_mode) {
      _PriceCardSelectionMode.all => rows.toList(),
      _PriceCardSelectionMode.color => rows.where((row) => row.colorName == _color).toList(),
      _PriceCardSelectionMode.size => rows.where((row) => row.sizeName == _size).toList(),
      _PriceCardSelectionMode.manual => rows.where((row) => _manualIds.contains(row.variantId)).toList(),
      _PriceCardSelectionMode.scan => rows.where((row) => _scannedIds.contains(row.variantId)).toList(),
    };
  }

  List<String> get _colors => widget.state.variants.map((row) => row.colorName).whereType<String>().where((v) => v.trim().isNotEmpty).toSet().toList()..sort();
  List<String> get _sizes => widget.state.variants.map((row) => row.sizeName).whereType<String>().where((v) => v.trim().isNotEmpty).toSet().toList()..sort();

  List<PricingPriceCard> get _cards {
    final base = widget.state.selectedPriceList;
    if (base == null) return const [];
    final baseRows = {for (final row in widget.state.pricesByPriceList[base.id] ?? const <ProductVariantPricing>[]) row.variantId: row};
    final secondRows = _secondList == null ? const <int, ProductVariantPricing>{} : {
      for (final row in widget.state.pricesByPriceList[_secondList!.id] ?? const <ProductVariantPricing>[]) row.variantId: row,
    };
    final barcodes = _primaryBarcodes;
    final cards = <PricingPriceCard>[];
    for (final selected in _selectedRows) {
      final priced = baseRows[selected.variantId];
      if (priced == null || priced.effectivePrice == null || priced.priceSource.toUpperCase() == 'NO_RATE') continue;
      final second = secondRows[selected.variantId];
      if (_withSecondPrice && (second == null || second.effectivePrice == null || second.priceSource.toUpperCase() == 'NO_RATE')) continue;
      final barcode = barcodes[selected.variantId];
      cards.add(PricingPriceCard(
        productName: _productName,
        sku: selected.sku,
        colorName: selected.colorName,
        sizeName: selected.sizeName,
        barcode: barcode?['barcode']?.toString(),
        barcodeType: barcode?['barcode_type']?.toString(),
        price: priced.effectivePrice!,
        currencyCode: base.currencyCode,
        secondPrice: _withSecondPrice ? second!.effectivePrice : null,
        secondCurrencyCode: _withSecondPrice ? _secondList!.currencyCode : null,
      ));
    }
    return cards;
  }

  List<String> get _exclusions {
    final base = widget.state.selectedPriceList;
    if (base == null) return const [];
    final baseRows = {for (final row in widget.state.pricesByPriceList[base.id] ?? const <ProductVariantPricing>[]) row.variantId: row};
    final secondRows = _secondList == null ? const <int, ProductVariantPricing>{} : {
      for (final row in widget.state.pricesByPriceList[_secondList!.id] ?? const <ProductVariantPricing>[]) row.variantId: row,
    };
    final reasons = <String>[];
    for (final row in _selectedRows) {
      final price = baseRows[row.variantId];
      if (price == null || price.effectivePrice == null) {
        reasons.add('${row.sku}: ${widget.priceMissingLabel}');
      } else if (price.priceSource.toUpperCase() == 'NO_RATE') {
        reasons.add('${row.sku}: ${widget.rateMissingLabel}');
      } else if (_withSecondPrice) {
        final second = secondRows[row.variantId];
        if (second == null || second.effectivePrice == null) {
          reasons.add('${row.sku}: ${widget.priceMissingLabel}');
        } else if (second.priceSource.toUpperCase() == 'NO_RATE') {
          reasons.add('${row.sku}: ${widget.rateMissingLabel}');
        }
      }
    }
    return reasons;
  }

  void _scan(ScanEvent event) {
    final barcodeMatch = _primaryBarcodes.entries
        .where((entry) => entry.value['barcode']?.toString().toLowerCase() == event.value.toLowerCase())
        .map((entry) => entry.key)
        .toSet();
    final match = widget.state.variants.where((row) =>
      row.sku.toLowerCase() == event.value.toLowerCase() ||
      barcodeMatch.contains(row.variantId),
    ).toList();
    if (match.isEmpty) return;
    setState(() {
      _mode = _PriceCardSelectionMode.scan;
      _scannedIds.add(match.first.variantId);
    });
  }

  Future<void> _submit() async {
    final copies = int.tryParse(_copies.text.trim());
    if (_productName.isEmpty || copies == null || copies < 1 || copies > 50) {
      setState(() => _error = 'Enter a product name and copies from 1 to 50.');
      return;
    }
    final cards = _cards;
    if (cards.isEmpty || cards.length * copies > 500) {
      setState(() => _error = 'Select at least one priced variant; total cards cannot exceed 500.');
      return;
    }
    Navigator.of(context).pop(PriceCardsRequest(
      productName: _productName,
      batch: PriceCardBatch(cards: cards, copies: copies, size: _cardSize, layout: _layout)..validate(),
    ));
  }

}
