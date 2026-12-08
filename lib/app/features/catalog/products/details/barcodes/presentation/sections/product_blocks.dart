import 'dart:async';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';

class BarcodesBlock extends StatefulWidget {
  const BarcodesBlock({super.key, this.scope});

  final ProductDetailsScope? scope;

  @override
  State<BarcodesBlock> createState() => _BarcodesBlockState();
}

class _BarcodesBlockState extends State<BarcodesBlock> {
  ProductBarcodesSection? _section;
  final Map<int, TextEditingController> _factoryControllers = {};
  final Map<int, String> _factoryBarcodeTypes = {};
  static const _barcodeTypes = <String>[
    'EAN13',
    'EAN8',
    'UPC',
    'UPCE',
    'CODE128',
    'CODE39',
    'ITF14',
  ];
  bool _duplicateFactory = false;
  bool _duplicateInternal = false;
  bool _invalidFactory = false;
  StreamSubscription<ProductDetailsEvent>? _eventsSubscription;

  @override
  void initState() {
    super.initState();
    final scope = widget.scope;
    final productId = scope?.productId;
    if (scope != null && productId != null) {
      _section =
          scope.ensure(
                ProductSectionKey.barcodes,
                () => ProductBarcodesSection(
                  productId: productId,
                  api: sl<IApiClient>(),
                ),
              )
              as ProductBarcodesSection;
      unawaited(_section!.load());
      _eventsSubscription = scope.events?.stream.listen((event) {
        if (event is SaveCompleted && !_section!.isDirty) {
          unawaited(_section!.load());
        }
      });
    }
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
        if (section.loading) {
          return const AppSkeleton.tableRow(columns: 2);
        }
        if (section.failed) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InlineBanner(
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
            for (final variant in section.variants) ...[
              AppText.raw(
                variant.sku,
                type: AppTextType.titleSmall,
              ),
              SizedBox(height: context.ui.spacing.xs),
              for (final entry in section.entries.where(
                (item) => item.variantId == variant.id,
              ))
                Padding(
                  padding: EdgeInsets.symmetric(vertical: context.ui.spacing.xs),
                  child: Row(
                    children: [
                      Expanded(
                        child: entry.generateInternal
                            ? const AppText(ProductBarcodesKeys.pendingGeneration)
                            : AppText.raw(entry.barcode),
                      ),
                      AppText(
                        entry.source == 'internal'
                            ? ProductBarcodesKeys.internalSource
                            : ProductBarcodesKeys.factorySource,
                        type: AppTextType.bodySmall,
                      ),
                      SizedBox(width: context.ui.spacing.xs),
                      AppText.raw(entry.barcodeType),
                      if (entry.isPrimary && entry.isActive)
                        const AppText(
                          ProductBarcodesKeys.primaryBarcode,
                          type: AppTextType.bodySmall,
                        ),
                      if (!entry.isActive)
                        AppText(
                          ProductBarcodesKeys.inactiveBarcode,
                          type: AppTextType.bodySmall,
                        ),
                      if (!widget.scope!.readOnly &&
                          entry.isActive &&
                          !entry.isPrimary)
                        AppButton(
                          ProductBarcodesKeys.makePrimaryBarcode,
                          size: AppButtonSize.small,
                          variant: AppButtonVariant.text,
                          onPressed: () => section.setPrimary(
                            id: entry.id,
                            tempId: entry.tempId,
                          ),
                        ),
                      if (!widget.scope!.readOnly && entry.isActive)
                        AppButton(
                          ProductBarcodesKeys.deactivateBarcode,
                          size: AppButtonSize.small,
                          variant: AppButtonVariant.text,
                          onPressed: () =>
                              section.deactivate(entry.id, entry.tempId),
                        ),
                    ],
                  ),
                ),
              if (section.entries.every(
                (item) => item.variantId != variant.id,
              ))
                const AppText(ProductBarcodesKeys.noBarcodes),
              if (!widget.scope!.readOnly) ...[
                SizedBox(height: context.ui.spacing.xs),
                AppTextField(
                  controller: _controllerFor(variant.id),
                  labelKey: ProductBarcodesKeys.factoryBarcodeLabel,
                  textDirection: TextDirection.ltr,
                ),
                SizedBox(height: context.ui.spacing.xs),
                Wrap(
                  spacing: context.ui.spacing.xs,
                  runSpacing: context.ui.spacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AppText(
                      ProductBarcodesKeys.barcodeTypeLabel,
                      type: AppTextType.bodySmall,
                    ),
                    DropdownButton<String>(
                      value: _barcodeTypeFor(variant.id),
                      items: [
                        for (final type in _barcodeTypes)
                          DropdownMenuItem<String>(
                            value: type,
                            child: Text(type),
                          ),
                      ],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _factoryBarcodeTypes[variant.id] = value);
                      },
                    ),
                    AppButton(
                      ProductBarcodesKeys.addFactoryBarcode,
                      size: AppButtonSize.small,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => _addFactoryBarcode(variant.id),
                    ),
                    AppButton(
                      ProductBarcodesKeys.generateInternalBarcode,
                      size: AppButtonSize.small,
                      variant: AppButtonVariant.secondary,
                      onPressed: section.entries.any(
                        (item) =>
                            item.variantId == variant.id &&
                            item.source == 'internal' &&
                            item.isActive,
                      )
                          ? null
                          : () => _generateInternalBarcode(variant.id),
                    ),
                  ],
                ),
              ],
              SizedBox(height: context.ui.spacing.md),
            ],
          ],
        );
      },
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
