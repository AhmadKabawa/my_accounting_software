import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_panel.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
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
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_price_card_batch.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_price_cards_selection.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

part 'pricing_price_cards_dialog_state.dart';
part 'pricing_price_cards_dialog_view.dart';
part 'pricing_price_cards_dialog_preview.part.dart';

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
    required this.fixedNonBaseLabel,
    required this.originalPriceLabel,
    this.onSubmitRequest,
  });

  final ProductPricingState state;
  final ProductPricingCubit cubit;
  final ProductDetailsBarcodeSource barcodeRepository;
  final ProductDetailsScope scope;
  final ScanService scanService;
  final AppKey titleKey;
  final String selectionLabel, colorLabel, sizeLabel, manualLabel, scanLabel;
  final String sizeLabelText, layoutLabel;
  final String thermalLabel, a4Label, previewLabel;
  final String excludedLabel,
      missingBarcodeLabel,
      priceMissingLabel,
      rateMissingLabel;
  final String invalidCopiesLabel, noEligibleVariantsLabel;
  final String fixedNonBaseLabel, originalPriceLabel;
  final Future<void> Function(PriceCardsRequest request)? onSubmitRequest;

  @override
  State<PricingPriceCardsDialog> createState() =>
      _PricingPriceCardsDialogState();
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
  List<ProductDetailsBarcode> _barcodeEntries = const [];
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

  void updateDialogState(VoidCallback callback) => setState(callback);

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
        _barcodeError = ProductPricingKeys.priceCardsBarcodeLoadFailed.tr(
          context: context,
        );
      });
      return;
    }
    setState(() {
      _barcodeLoading = true;
      _barcodeError = null;
    });
    final result = await widget.barcodeRepository.loadActiveBarcodes(productId);
    if (!mounted) return;
    result.fold(
      (_) => setState(() {
        _barcodeLoading = false;
        _barcodeError = ProductPricingKeys.priceCardsBarcodeLoadFailed.tr(
          context: context,
        );
      }),
      (entries) => setState(() {
        _barcodeEntries = entries.where((entry) => entry.isActive).toList();
        _barcodeLoading = false;
        _barcodeError = null;
      }),
    );
  }

  void _scan(ScanEvent event) {
    final value = event.value.trim().toLowerCase();
    final barcodeMatch = _activeBarcodes
        .where((entry) => entry.barcode.trim().toLowerCase() == value)
        .map((entry) => entry.variantId)
        .toSet();
    final match = widget.state.variants
        .where(
          (row) =>
              row.sku.toLowerCase() == value ||
              barcodeMatch.contains(row.variantId),
        )
        .toList();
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
    if (_productName.isEmpty ||
        _barcodeLoading ||
        _barcodeError != null ||
        widget.cubit.state.productNameLoading ||
        widget.cubit.state.productNameFailure != null) {
      setState(
        () => _error = ProductPricingKeys.priceCardsDataRequired.tr(
          context: context,
        ),
      );
      return;
    }
    final cards = _cards;
    if (cards.isEmpty || cards.length * copies > 500) {
      setState(() => _error = widget.noEligibleVariantsLabel);
      return;
    }
    final request = PriceCardsRequest(
      batch: PriceCardBatch(
        cards: cards,
        copies: copies,
        size: _cardSize,
        layout: _layout,
      )..validate(),
    );
    final submit = widget.onSubmitRequest;
    if (submit != null) {
      await submit(request);
      return;
    }
    Navigator.of(context).pop(request);
  }

  @override
  Widget build(BuildContext context) => buildView(context);
}
