import 'dart:async';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/barcode_matrix_binding.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_matrix_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_card.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';

class BarcodesBlock extends StatefulWidget {
  const BarcodesBlock({super.key, this.scope});

  final ProductDetailsScope? scope;

  @override
  State<BarcodesBlock> createState() => _BarcodesBlockState();
}

class _BarcodesBlockState extends State<BarcodesBlock> {
  static const _barcodeTypes = <String>[
    'EAN13',
    'EAN8',
    'UPC',
    'UPCE',
    'CODE128',
    'CODE39',
    'ITF14',
  ];

  ProductBarcodesSection? _section;
  final Map<int, TextEditingController> _factoryControllers = {};
  final Map<int, String> _factoryBarcodeTypes = {};
  bool _duplicateFactory = false;
  bool _duplicateInternal = false;
  bool _invalidFactory = false;
  int? _advancedVariantId;
  StreamSubscription<ProductDetailsEvent>? _eventsSubscription;

  @override
  void initState() {
    super.initState();
    final scope = widget.scope;
    final productId = scope?.productId;
    if (scope == null || productId == null) return;
    _section = scope.ensure(
          ProductSectionKey.barcodes,
          () => ProductBarcodesSection(
            productId: productId,
            api: sl<IApiClient>(),
            previewHub: scope.previewHub,
          ),
        )
        as ProductBarcodesSection;
    unawaited(_section!.load());
    _eventsSubscription = scope.events?.stream.listen((event) {
      final section = _section;
      if (event is SaveCompleted && section != null && !section.isDirty) {
        unawaited(section.load());
      }
    });
  }

  TextEditingController _controllerFor(int variantId) =>
      _factoryControllers.putIfAbsent(variantId, TextEditingController.new);

  String _barcodeTypeFor(int variantId) =>
      _factoryBarcodeTypes[variantId] ?? 'EAN13';

  void _addFactoryBarcode(int variantId) {
    final section = _section;
    if (section == null) return;
    final value = _controllerFor(variantId).text.trim();
    if (value.isEmpty) {
      setState(() {
        _invalidFactory = true;
        _duplicateFactory = false;
        _duplicateInternal = false;
      });
      return;
    }
    final added = section.addFactoryBarcode(
      variantId: variantId,
      barcode: value,
      barcodeType: _barcodeTypeFor(variantId),
    );
    setState(() {
      _duplicateFactory = !added;
      _duplicateInternal = false;
      _invalidFactory = false;
    });
    if (added) _controllerFor(variantId).clear();
  }

  void _generateInternalBarcode(int variantId) {
    final added =
        _section?.requestInternalBarcode(variantId: variantId) ?? false;
    setState(() {
      _duplicateInternal = !added;
      _duplicateFactory = false;
      _invalidFactory = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final section = _section;
    if (section == null) {
      return const ProductDetailsPlaceholder(
        titleKey: ProductBarcodesKeys.barcodesTitle,
        descriptionKey: ProductBarcodesKeys.barcodesDescription,
      );
    }
    return AnimatedBuilder(
      animation: section,
      builder: (context, _) {
        if (section.loading) return const AppSkeleton.tableRow(columns: 2);
        if (section.failed) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const InlineBanner(
                messageKey: ProductBarcodesKeys.loadFailed,
                variant: InlineBannerVariant.error,
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppButton(
                  ProductBarcodesKeys.retry,
                  variant: AppButtonVariant.text,
                  onPressed: section.load,
                ),
              ),
            ],
          );
        }
        if (section.variants.isEmpty) {
          return const AppText(ProductBarcodesKeys.noVariants);
        }
        final readOnly = widget.scope!.readOnly;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_duplicateFactory)
              const InlineBanner(
                messageKey: ProductBarcodesKeys.duplicateBarcode,
                variant: InlineBannerVariant.error,
              ),
            if (_invalidFactory)
              const InlineBanner(
                messageKey: ProductBarcodesKeys.invalidBarcode,
                variant: InlineBannerVariant.error,
              ),
            if (_duplicateInternal)
              const InlineBanner(
                messageKey: ProductBarcodesKeys.duplicateInternalBarcode,
                variant: InlineBannerVariant.error,
              ),
            if (BarcodeMatrixBinding.supports(section.variants)) ...[
              BarcodeMatrixPanel(
                section: section,
                readOnly: readOnly,
                noColorLabel: ProductBarcodesKeys.noColorAxis.tr(
                  context: context,
                ),
                noSizeLabel: ProductBarcodesKeys.noSizeAxis.tr(context: context),
              ),
              SizedBox(height: context.ui.spacing.md),
              _advanced(context, section, readOnly),
            ] else
              for (final variant in section.variants)
                _card(section, variant, readOnly),
          ],
        );
      },
    );
  }

  Widget _card(
    ProductBarcodesSection section,
    ProductBarcodeVariant variant,
    bool readOnly,
  ) => BarcodeVariantCard(
    section: section,
    variant: variant,
    readOnly: readOnly,
    controller: _controllerFor(variant.id),
    barcodeType: _barcodeTypeFor(variant.id),
    barcodeTypes: _barcodeTypes,
    onBarcodeTypeChanged: (type) =>
        setState(() => _factoryBarcodeTypes[variant.id] = type),
    onAddFactory: () => _addFactoryBarcode(variant.id),
    onGenerateInternal: () => _generateInternalBarcode(variant.id),
  );

  /// Extra barcodes, barcode type and deactivation for one chosen variant.
  Widget _advanced(
    BuildContext context,
    ProductBarcodesSection section,
    bool readOnly,
  ) {
    final selected = section.variants.firstWhere(
      (variant) => variant.id == _advancedVariantId,
      orElse: () => section.variants.first,
    );
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: AppText(ProductBarcodesKeys.advancedBarcodes),
      children: [
        AppChipSelect<int>(
          multiple: false,
          options: [
            for (final variant in section.variants)
              AppChipOption(value: variant.id, label: variant.sku),
          ],
          selected: {selected.id},
          onChanged: (value) {
            if (value.isNotEmpty) {
              setState(() => _advancedVariantId = value.first);
            }
          },
        ),
        SizedBox(height: context.ui.spacing.sm),
        _card(section, selected, readOnly),
      ],
    );
  }

  @override
  void dispose() {
    _eventsSubscription?.cancel();
    for (final controller in _factoryControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }
}
