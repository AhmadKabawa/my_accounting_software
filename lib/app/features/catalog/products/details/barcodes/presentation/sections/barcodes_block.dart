import 'dart:async';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/barcode_format.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcodes_block_content.dart';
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
  final Map<int, String> _manualBarcodeTypes = {};
  bool _duplicateFactory = false;
  bool _duplicateInternal = false;
  bool _invalidFactory = false;
  bool _hasUnsavedVariantChanges = false;
  int? _bulkRequestedCount;
  int? _advancedVariantId;
  StreamSubscription<ProductDetailsEvent>? _eventsSubscription;
  StreamSubscription<ProductPreviewSlice>? _previewSubscription;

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
    _section!.addListener(_onBarcodeSectionChanged);
    _hasUnsavedVariantChanges = _variantsAreDirty(scope);
    unawaited(_section!.load());
    _eventsSubscription = scope.events?.stream.listen((event) {
      final section = _section;
      if (event is SaveCompleted && section != null && !section.isDirty) {
        _refreshUnsavedVariantChanges();
        unawaited(section.load());
      }
    });
    _previewSubscription = scope.previewHub?.stream.listen((_) {
      _refreshUnsavedVariantChanges();
    });
  }

  void _onBarcodeSectionChanged() {
    widget.scope?.events?.publish(const BarcodesChanged());
  }

  bool _variantsAreDirty(ProductDetailsScope scope) =>
      scope.registry.dirtyKeys.contains(ProductSectionKey.variants);

  void _refreshUnsavedVariantChanges() {
    final scope = widget.scope;
    if (scope == null || !mounted) return;
    final dirty = _variantsAreDirty(scope);
    if (dirty != _hasUnsavedVariantChanges) {
      setState(() => _hasUnsavedVariantChanges = dirty);
    }
  }

  TextEditingController _controllerFor(int variantId) =>
      _factoryControllers.putIfAbsent(variantId, TextEditingController.new);

  String _barcodeTypeFor(int variantId) {
    final manual = _manualBarcodeTypes[variantId];
    if (manual != null) return manual;
    final value = _controllerFor(variantId).text.trim();
    return value.isEmpty ? BarcodeFormat.ean13 : BarcodeFormat.detectType(value);
  }

  void _onFactoryBarcodeChanged(int variantId, String value) {
    final normalized = value.trim();
    final clearsError =
        normalized.isEmpty || BarcodeFormat.hasValidCheckDigit(
          normalized,
          barcodeType: _barcodeTypeFor(variantId),
        );
    if (clearsError) _section?.markInvalidFactoryDraft(false);
    if (_invalidFactory && clearsError) {
      setState(() => _invalidFactory = false);
    } else if (!_manualBarcodeTypes.containsKey(variantId)) {
      setState(() {});
    }
  }

  void _addFactoryBarcode(int variantId) {
    final section = _section;
    if (section == null) return;
    final value = _controllerFor(variantId).text.trim();
    if (value.isEmpty || !BarcodeFormat.hasValidCheckDigit(
      value,
      barcodeType: _barcodeTypeFor(variantId),
    )) {
      section.markInvalidFactoryDraft(value.isNotEmpty);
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

  void _generateInternalForEmptyVariants() {
    final count = _section?.requestInternalForEmptyVariants() ?? 0;
    setState(() => _bulkRequestedCount = count);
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
        final scope = widget.scope!;
        return BarcodesBlockContent(
          section: section,
          readOnly: scope.readOnly || !scope.canManage,
          hasUnsavedVariants: _hasUnsavedVariantChanges ||
              _variantsAreDirty(scope),
          duplicateFactory: _duplicateFactory,
          duplicateInternal: _duplicateInternal,
          invalidFactory: _invalidFactory,
          bulkRequestedCount: _bulkRequestedCount,
          barcodeTypes: _barcodeTypes,
          controllerFor: _controllerFor,
          barcodeTypeFor: _barcodeTypeFor,
          isManualType: (id) => _manualBarcodeTypes.containsKey(id),
          onBarcodeTypeChanged: (id) => (type) =>
              setState(() => _manualBarcodeTypes[id] = type),
          onBarcodeChanged: (id) => (value) =>
              _onFactoryBarcodeChanged(id, value),
          onAddFactory: (id) => () => _addFactoryBarcode(id),
          onGenerateInternal: (id) => () => _generateInternalBarcode(id),
          onGenerateInternalForEmpty: _generateInternalForEmptyVariants,
          advancedVariantId: _advancedVariantId,
          onAdvancedVariantChanged: (id) =>
              setState(() => _advancedVariantId = id),
        );
      },
    );
  }

  @override
  void dispose() {
    _section?.markInvalidFactoryDraft(false);
    _section?.removeListener(_onBarcodeSectionChanged);
    _eventsSubscription?.cancel();
    _previewSubscription?.cancel();
    for (final controller in _factoryControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }
}
