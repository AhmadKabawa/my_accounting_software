import 'dart:async';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/barcode_format.dart';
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
          ),
        )
        as ProductBarcodesSection;
    _hasUnsavedVariantChanges = scope.registry.dirtyKeys.contains(
      ProductSectionKey.variants,
    );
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

  TextEditingController _controllerFor(int variantId) =>
      _factoryControllers.putIfAbsent(variantId, TextEditingController.new);

  String _barcodeTypeFor(int variantId) {
    final manual = _manualBarcodeTypes[variantId];
    if (manual != null) return manual;
    final value = _controllerFor(variantId).text.trim();
    return value.isEmpty ? BarcodeFormat.ean13 : BarcodeFormat.detectType(value);
  }

  void _refreshUnsavedVariantChanges() {
    final scope = widget.scope;
    if (scope == null || !mounted) return;
    final dirty = scope.registry.dirtyKeys.contains(
      ProductSectionKey.variants,
    );
    if (dirty != _hasUnsavedVariantChanges) {
      setState(() => _hasUnsavedVariantChanges = dirty);
    }
  }

  void _onFactoryBarcodeChanged(int variantId, String value) {
    if (!_manualBarcodeTypes.containsKey(variantId)) setState(() {});
  }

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
    if (!BarcodeFormat.hasValidCheckDigit(value)) {
      section.hasInvalidFactoryDraft = true;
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
        final readOnly = scope.readOnly;
        final hasUnsavedVariants = _hasUnsavedVariantChanges ||
            scope.registry.dirtyKeys.contains(ProductSectionKey.variants);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppText(
              ProductBarcodesKeys.barcodeMeaning,
              type: AppTextType.bodyMedium,
            ),
            SizedBox(height: context.ui.spacing.xs),
            _sourceLegend(context),
            if (hasUnsavedVariants) ...[
              SizedBox(height: context.ui.spacing.sm),
              const InlineBanner(
                messageKey: ProductBarcodesKeys.unsavedVariantsInBarcodes,
                variant: InlineBannerVariant.warning,
              ),
            ],
            if (!readOnly) ...[
              SizedBox(height: context.ui.spacing.sm),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppButton(
                  ProductBarcodesKeys.generateInternalForEmptyVariants,
                  variant: AppButtonVariant.secondary,
                  onPressed: _generateInternalForEmptyVariants,
                ),
              ),
            ],
            if (_bulkRequestedCount != null)
              Padding(
                padding: EdgeInsets.only(top: context.ui.spacing.xs),
                child: AppText.raw(
                  _bulkRequestedCount == 0
                      ? ProductBarcodesKeys.bulkNoEmptyVariants.tr(
                          context: context,
                        )
                      : ProductBarcodesKeys.bulkInternalRequested.tr(
                          context: context,
                          namedArgs: {
                            'count': _bulkRequestedCount.toString(),
                          },
                        ),
                  type: AppTextType.bodySmall,
                ),
              ),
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

  Widget _sourceLegend(BuildContext context) => Wrap(
    spacing: context.ui.spacing.md,
    runSpacing: context.ui.spacing.xs,
    children: [
      _sourceLegendItem(
        context,
        AppIcons.tags,
        ProductBarcodesKeys.factorySource,
      ),
      _sourceLegendItem(
        context,
        AppIcons.scan,
        ProductBarcodesKeys.internalSource,
      ),
    ],
  );

  Widget _sourceLegendItem(
    BuildContext context,
    AppIconData icon,
    ProductBarcodesKeys label,
  ) => Tooltip(
    message: label.tr(context: context),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon),
        SizedBox(width: context.ui.spacing.xs),
        AppText(label, type: AppTextType.bodySmall),
      ],
    ),
  );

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
    isManualType: _manualBarcodeTypes.containsKey(variant.id),
    barcodeTypes: _barcodeTypes,
    onBarcodeTypeChanged: (type) =>
        setState(() => _manualBarcodeTypes[variant.id] = type),
    onBarcodeChanged: (value) => _onFactoryBarcodeChanged(variant.id, value),
    onAddFactory: () => _addFactoryBarcode(variant.id),
    onGenerateInternal: () => _generateInternalBarcode(variant.id),
  );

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
      title: const AppText(ProductBarcodesKeys.advancedBarcodes),
      children: [
        if (section.variants.length > 1)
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
    _previewSubscription?.cancel();
    for (final controller in _factoryControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }
}
