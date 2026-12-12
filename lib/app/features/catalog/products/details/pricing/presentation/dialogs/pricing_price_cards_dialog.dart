import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_price_cards_document.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

enum _PriceCardSelectionMode { all, color, size, manual, scan }

class PriceCardsRequest {
  const PriceCardsRequest({required this.batch, required this.productName});
  final PriceCardBatch batch;
  final String productName;
}

class PricingPriceCardsDialog extends StatefulWidget {
  const PricingPriceCardsDialog({
    super.key,
    required this.state,
    required this.scope,
    required this.scanService,
    required this.titleKey,
    required this.selectionLabel,
    required this.colorLabel,
    required this.sizeLabel,
    required this.manualLabel,
    required this.scanLabel,
    required this.copiesLabel,
    required this.secondPriceLabel,
    required this.sizeLabelText,
    required this.layoutLabel,
    required this.thermalLabel,
    required this.a4Label,
    required this.previewLabel,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.excludedLabel,
    required this.missingBarcodeLabel,
    required this.priceMissingLabel,
    required this.rateMissingLabel,
  });

  final ProductPricingState state;
  final ProductDetailsScope scope;
  final ScanService scanService;
  final AppKey titleKey;
  final String selectionLabel, colorLabel, sizeLabel, manualLabel, scanLabel;
  final String copiesLabel, secondPriceLabel, sizeLabelText, layoutLabel;
  final String thermalLabel, a4Label, previewLabel, confirmLabel, cancelLabel;
  final String excludedLabel, missingBarcodeLabel, priceMissingLabel, rateMissingLabel;

  @override
  State<PricingPriceCardsDialog> createState() => _PricingPriceCardsDialogState();
}

class _PricingPriceCardsDialogState extends State<PricingPriceCardsDialog> {
  _PriceCardSelectionMode _mode = _PriceCardSelectionMode.all;
  String? _color;
  String? _size;
  final Set<int> _manualIds = {};
  final Set<int> _scannedIds = {};
  final _copies = TextEditingController(text: '1');
  ProductPricingPriceList? _secondList;
  bool _withSecondPrice = false;
  PriceCardSize _cardSize = PriceCardSize.mm50x30;
  PriceCardLayout _layout = PriceCardLayout.thermalPage;
  String? _error;

  @override
  void dispose() {
    _copies.dispose();
    super.dispose();
  }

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
        if (second == null || second.effectivePrice == null || second.priceSource.toUpperCase() == 'NO_RATE') {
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

  @override
  Widget build(BuildContext context) {
    final selected = _selectedRows;
    final cards = _cards;
    final barcodes = _primaryBarcodes;
    final modes = [
      AppChipOption(value: _PriceCardSelectionMode.all, label: widget.selectionLabel),
      AppChipOption(value: _PriceCardSelectionMode.color, label: widget.colorLabel),
      AppChipOption(value: _PriceCardSelectionMode.size, label: widget.sizeLabel),
      AppChipOption(value: _PriceCardSelectionMode.manual, label: widget.manualLabel),
      AppChipOption(value: _PriceCardSelectionMode.scan, label: widget.scanLabel),
    ];
    return AppFormDialog(
      titleKey: widget.titleKey,
      onSave: _submit,
      saveLabelKey: null,
      cancelLabelKey: null,
      saveEnabled: selected.isNotEmpty && cards.isNotEmpty,
      dirty: false,
      requireDirtyToSave: false,
      errorKey: null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText.raw(widget.selectionLabel),
          AppChipSelect<_PriceCardSelectionMode>(
            options: modes,
            selected: {_mode},
            multiple: false,
            onChanged: (value) { if (value.isNotEmpty) setState(() => _mode = value.first); },
          ),
          if (_mode == _PriceCardSelectionMode.color && _colors.isNotEmpty)
            DropdownButton<String>(isExpanded: true, value: _colors.contains(_color) ? _color : null, hint: Text(widget.colorLabel), items: [for (final value in _colors) DropdownMenuItem(value: value, child: Text(value))], onChanged: (value) => setState(() => _color = value)),
          if (_mode == _PriceCardSelectionMode.size && _sizes.isNotEmpty)
            DropdownButton<String>(isExpanded: true, value: _sizes.contains(_size) ? _size : null, hint: Text(widget.sizeLabel), items: [for (final value in _sizes) DropdownMenuItem(value: value, child: Text(value))], onChanged: (value) => setState(() => _size = value)),
          if (_mode == _PriceCardSelectionMode.manual)
            for (final row in widget.state.variants.where((row) => row.isActive))
              CheckboxListTile(
                dense: true,
                value: _manualIds.contains(row.variantId),
                title: Text('${row.colorName ?? ''} ${row.sizeName ?? ''} · ${row.sku}'),
                onChanged: (checked) => setState(() { if (checked == true) { _manualIds.add(row.variantId); } else { _manualIds.remove(row.variantId); } }),
              ),
          if (_mode == _PriceCardSelectionMode.scan)
            AppScanInput(onScan: _scan, scanService: widget.scanService),
          TextField(controller: _copies, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: widget.copiesLabel), onChanged: (_) => setState(() {})),
          CheckboxListTile(
            dense: true,
            value: _withSecondPrice,
            title: Text(widget.secondPriceLabel),
            onChanged: (value) => setState(() { _withSecondPrice = value ?? false; if (!_withSecondPrice) _secondList = null; }),
          ),
          if (_withSecondPrice)
            DropdownButton<ProductPricingPriceList>(
              isExpanded: true,
              value: _secondList,
              hint: Text(widget.secondPriceLabel),
              items: [
                for (final list in widget.state.priceLists.where((list) => list.id != widget.state.selectedPriceList?.id))
                  DropdownMenuItem(value: list, child: Text('${list.name} · ${list.currencyCode}')),
              ],
              onChanged: (value) => setState(() => _secondList = value),
            ),
          DropdownButton<PriceCardSize>(
            isExpanded: true,
            value: _cardSize,
            items: [
              DropdownMenuItem(value: PriceCardSize.mm50x30, child: Text('50 × 30 mm')),
              DropdownMenuItem(value: PriceCardSize.mm70x50, child: Text('70 × 50 mm')),
            ],
            onChanged: (value) => setState(() => _cardSize = value ?? _cardSize),
          ),
          DropdownButton<PriceCardLayout>(
            isExpanded: true,
            value: _layout,
            items: [
              DropdownMenuItem(value: PriceCardLayout.thermalPage, child: Text(widget.thermalLabel)),
              DropdownMenuItem(value: PriceCardLayout.a4Grid, child: Text(widget.a4Label)),
            ],
            onChanged: (value) => setState(() => _layout = value ?? _layout),
          ),
          AppText.raw('${widget.previewLabel}: ${cards.length * (int.tryParse(_copies.text) ?? 0)}'),
          if (selected.any((row) => !barcodes.containsKey(row.variantId)))
            AppText.raw(widget.missingBarcodeLabel),
          if (_exclusions.isNotEmpty) ...[
            AppText.raw(widget.excludedLabel),
            for (final reason in _exclusions) AppText.raw(reason),
          ],
          for (final card in cards.take(5))
            AppText.raw('${card.productName} · ${card.sku} · ${card.price} ${card.currencyCode}'),
          if (_error != null) AppText.raw(_error!),
        ],
      ),
    );
  }
}
