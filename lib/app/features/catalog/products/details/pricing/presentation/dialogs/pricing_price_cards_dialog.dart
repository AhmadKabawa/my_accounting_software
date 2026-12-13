import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_price_cards_document.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_price_cards_selection.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

part 'pricing_price_cards_dialog_state.dart';

class PriceCardsRequest {
  const PriceCardsRequest({required this.batch});
  final PriceCardBatch batch;
}

class PricingPriceCardsDialog extends StatefulWidget {
  const PricingPriceCardsDialog({
    super.key,
    required this.state,
    required this.cubit,
    required this.barcodeRepository,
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
    required this.excludedLabel,
    required this.missingBarcodeLabel,
    required this.priceMissingLabel,
    required this.rateMissingLabel,
    required this.invalidCopiesLabel,
    required this.noEligibleVariantsLabel,
  });

  final ProductPricingState state;
  final ProductPricingCubit cubit;
  final ProductBarcodesRepository barcodeRepository;
  final ProductDetailsScope scope;
  final ScanService scanService;
  final AppKey titleKey;
  final String selectionLabel, colorLabel, sizeLabel, manualLabel, scanLabel;
  final String copiesLabel, secondPriceLabel, sizeLabelText, layoutLabel;
  final String thermalLabel, a4Label, previewLabel;
  final String excludedLabel, missingBarcodeLabel, priceMissingLabel, rateMissingLabel;
  final String invalidCopiesLabel, noEligibleVariantsLabel;

  @override
  State<PricingPriceCardsDialog> createState() => _PricingPriceCardsDialogState();
}

class _PricingPriceCardsDialogState extends State<PricingPriceCardsDialog> {
  PriceCardSelectionMode _mode = PriceCardSelectionMode.all;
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
  List<ProductBarcodeEntry> _barcodeEntries = const [];
  bool _barcodeLoading = true;
  String? _barcodeError;

  @override
  void initState() {
    super.initState();
    _loadBarcodes();
    if (widget.cubit.state.productName == null) _retryProductName();
  }

  Future<void> _retryProductName() async {
    await widget.cubit.retryProductName();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _copies.dispose();
    super.dispose();
  }

  Future<void> _loadBarcodes() async {
    final productId = widget.scope.productId;
    if (productId == null) {
      setState(() {
        _barcodeLoading = false;
        _barcodeError = ProductPricingKeys.priceCardsBarcodeLoadFailed.tr(context: context);
      });
      return;
    }
    setState(() {
      _barcodeLoading = true;
      _barcodeError = null;
    });
    final result = await widget.barcodeRepository.load(productId);
    if (!mounted) return;
    result.fold(
      (_) => setState(() {
        _barcodeLoading = false;
        _barcodeError = ProductPricingKeys.priceCardsBarcodeLoadFailed.tr(context: context);
      }),
      (data) => setState(() {
        _barcodeEntries = data.entries.where((entry) => entry.isActive && entry.isPrimary).toList();
        _barcodeLoading = false;
        _barcodeError = null;
      }),
    );
  }

  void _scan(ScanEvent event) {
    final value = event.value.trim().toLowerCase();
    final barcodeMatch = _primaryBarcodes.entries
        .where((entry) => entry.value.barcode.trim().toLowerCase() == value)
        .map((entry) => entry.key)
        .toSet();
    final match = widget.state.variants.where((row) =>
      row.sku.toLowerCase() == value || barcodeMatch.contains(row.variantId),
    ).toList();
    if (match.isEmpty) {
      MessageViewWidgets.showMessage(
        context,
        messageKey: ProductPricingKeys.priceCardsUnknownBarcode,
        type: MessageType.warning,
      );
      return;
    }
    setState(() {
      _mode = PriceCardSelectionMode.scan;
      _scannedIds.add(match.first.variantId);
      _error = null;
    });
  }

  Future<void> _submit() async {
    final copies = int.tryParse(_copies.text.trim());
    if (copies == null || copies < 1 || copies > 50) {
      setState(() => _error = widget.invalidCopiesLabel);
      return;
    }
    if (_productName.isEmpty || _barcodeLoading || _barcodeError != null ||
        widget.cubit.state.productNameLoading || widget.cubit.state.productNameFailure != null) {
      setState(() => _error = ProductPricingKeys.priceCardsDataRequired.tr(context: context));
      return;
    }
    final cards = _cards;
    if (cards.isEmpty || cards.length * copies > 500) {
      setState(() => _error = widget.noEligibleVariantsLabel);
      return;
    }
    Navigator.of(context).pop(PriceCardsRequest(
      batch: PriceCardBatch(cards: cards, copies: copies, size: _cardSize, layout: _layout)..validate(),
    ));
  }

  @override
  Widget build(BuildContext context) {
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
            onChanged: (value) { if (value.isNotEmpty) setState(() => _mode = value.first); },
          ),
          if (_mode == PriceCardSelectionMode.color && _colors.isNotEmpty)
            AppChipSelect<String>(
              options: [for (final value in _colors) AppChipOption(value: value, label: value)],
              selected: _color == null ? const {} : {_color!},
              multiple: false,
              searchable: _colors.length > 8,
              onChanged: (value) => setState(() => _color = value.isEmpty ? null : value.first),
            ),
          if (_mode == PriceCardSelectionMode.size && _sizes.isNotEmpty)
            AppChipSelect<String>(
              options: [for (final value in _sizes) AppChipOption(value: value, label: value)],
              selected: _size == null ? const {} : {_size!},
              multiple: false,
              searchable: _sizes.length > 8,
              onChanged: (value) => setState(() => _size = value.isEmpty ? null : value.first),
            ),
          if (_mode == PriceCardSelectionMode.manual)
            AppChipSelect<int>(
              options: manualOptions,
              selected: _manualIds,
              onChanged: (value) => setState(() { _manualIds..clear()..addAll(value); }),
              searchable: true,
            ),
          if (_mode == PriceCardSelectionMode.scan) ...[
            AppScanInput(onScan: _scan, scanService: widget.scanService),
            if (scannedOptions.isNotEmpty)
              AppChipSelect<int>(
                options: scannedOptions,
                selected: _scannedIds,
                onChanged: (value) => setState(() { _scannedIds..clear()..addAll(value); }),
              ),
          ],
          AppTextField(
            controller: _copies,
            labelKey: ProductPricingKeys.priceCardsCopies,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
          ),
          AppSwitch(
            value: _withSecondPrice,
            labelKey: ProductPricingKeys.priceCardsSecondPrice,
            onChanged: (value) => setState(() { _withSecondPrice = value; if (!value) _secondList = null; }),
          ),
          if (_withSecondPrice)
            SearchableDropdown<ProductPricingPriceList>(
              options: widget.state.priceLists.where((list) => list.id != widget.state.selectedPriceList?.id).toList(),
              labelKey: ProductPricingKeys.priceCardsSecondPrice,
              optionLabel: (list) => '${list.name} · ${list.currencyCode}',
              value: _secondList,
              onChanged: (value) => setState(() => _secondList = value),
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
            onChanged: (value) { if (value.isNotEmpty) setState(() => _cardSize = value.first); },
          ),
          AppText.raw(widget.layoutLabel),
          AppChipSelect<PriceCardLayout>(
            options: [
              AppChipOption(value: PriceCardLayout.thermalPage, label: widget.thermalLabel),
              AppChipOption(value: PriceCardLayout.a4Grid, label: widget.a4Label),
            ],
            selected: {_layout},
            multiple: false,
            onChanged: (value) { if (value.isNotEmpty) setState(() => _layout = value.first); },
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
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  AppText.raw(productName, type: AppTextType.titleSmall, maxLines: 2),
                  AppText.raw('${cards.first.colorName ?? ''} · ${cards.first.sizeName ?? ''} · ${cards.first.sku}'),
                  if (cards.first.barcode != null) AppText.raw(cards.first.barcode!),
                  AppText.raw('${cards.first.price} ${cards.first.currencyCode}', type: AppTextType.titleMedium),
                  if (cards.first.secondPrice != null)
                    AppText.raw('${cards.first.secondPrice} ${cards.first.secondCurrencyCode}', type: AppTextType.bodyMedium),
                  AppText.raw('${_cardSize == PriceCardSize.mm50x30 ? '50 × 30 mm' : '70 × 50 mm'} · ${_layout == PriceCardLayout.a4Grid ? widget.a4Label : widget.thermalLabel}'),
                ],
              ),
            ),
          if (_error != null) AppText.raw(_error!),
        ],
      ),
    );
  }
}
