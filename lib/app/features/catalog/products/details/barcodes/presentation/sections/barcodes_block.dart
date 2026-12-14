import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/barcode_format.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/barcode_scan_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_scan_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcodes_block_content.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_type_options.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';
class BarcodesBlock extends StatefulWidget {
  const BarcodesBlock({super.key, this.scope});
  final ProductDetailsScope? scope;
  @override
  State<BarcodesBlock> createState() => _BarcodesBlockState();
}
class _BarcodesBlockState extends State<BarcodesBlock> {
  ProductBarcodesSection? _section;
  BarcodeScanCubit? _scanCubit;
  final Map<int, TextEditingController> _factoryControllers = {};
  final Map<int, String> _manualBarcodeTypes = {};
  final Map<int, AppKey> _errorsByVariant = {};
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
            repository: sl<ProductBarcodesRepository>(),
            previewHub: scope.previewHub,
          ),
        )
        as ProductBarcodesSection;
    _scanCubit = sl<BarcodeScanCubit>(
      param1: _section!,
      param2: scope.canManage && !scope.readOnly,
    );
    _section!.addListener(_onBarcodeSectionChanged);
    _hasUnsavedVariantChanges = _variantsAreDirty(scope);
    // Keep drafts made from the sales-units board.
    if (!_section!.isDirty) unawaited(_section!.load());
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
    _scanCubit?.refreshInitialVariant();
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
  void _setVariantError(int variantId, AppKey? error) {
    if (error == null) {
      _errorsByVariant.remove(variantId);
    } else {
      _errorsByVariant[variantId] = error;
    }
    _section?.markInvalidFactoryDraft(
      _errorsByVariant.values.contains(ProductBarcodesKeys.invalidCheckDigit),
    );
  }
  void _onFactoryBarcodeChanged(int variantId, String value) {
    final normalized = value.trim();
    final type = _barcodeTypeFor(variantId);
    final error = normalized.isNotEmpty &&
            !BarcodeFormat.hasValidCheckDigit(normalized, barcodeType: type)
        ? ProductBarcodesKeys.invalidCheckDigit
        : null;
    setState(() {
      _setVariantError(variantId, error);
    });
  }
  void _addFactoryBarcode(int variantId) {
    final section = _section;
    if (section == null) return;
    final value = _controllerFor(variantId).text.trim();
    if (value.isEmpty) {
      setState(() => _setVariantError(variantId, ProductBarcodesKeys.invalidBarcode));
      return;
    }
    final type = _barcodeTypeFor(variantId);
    if (!BarcodeFormat.hasValidCheckDigit(value, barcodeType: type)) {
      setState(() => _setVariantError(variantId, ProductBarcodesKeys.invalidCheckDigit));
      return;
    }
    final added = section.addFactoryBarcode(
      variantId: variantId,
      barcode: value,
      barcodeType: type,
    );
    setState(() => _setVariantError(
      variantId,
      added ? null : ProductBarcodesKeys.duplicateBarcode,
    ));
    if (added) _controllerFor(variantId).clear();
  }
  void _generateInternalBarcode(int variantId) {
    final added = _section?.requestInternalBarcode(variantId: variantId) ?? false;
    setState(() => _setVariantError(
      variantId,
      added ? null : ProductBarcodesKeys.duplicateInternalBarcode,
    ));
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
        final identity = scope.latestPreviewSlice<IdentityPreviewSlice>();
        final productName = identity?.values['name']?.toString();
        Widget buildContent() => BlocBuilder<ProductDraftCoordinatorCubit, ProductDraftCoordinatorState>(
          builder: (context, saveState) => BarcodesBlockContent(
            section: section,
            salesUnitsQuery: scope.salesUnitsViewController?.state.query ??
                const SalesUnitsQuery(),
            productName: productName,
            scanBarBuilder: (onFoundHere) => BarcodeScanBar(
              cubit: _scanCubit!,
              scanService: sl(),
              readOnly: scope.readOnly || !scope.canManage,
              productId: section.productId,
              onFoundHere: onFoundHere,
            ),
            readOnly: scope.readOnly || !scope.canManage,
            hasUnsavedVariants: _hasUnsavedVariantChanges ||
                _variantsAreDirty(scope),
            errorsByVariant: Map.unmodifiable(_errorsByVariant),
            isSaving: saveState.status == SaveStatus.saving,
            onSave: scope.onSave,
            bulkRequestedCount: _bulkRequestedCount,
            barcodeTypes: productBarcodeTypeOptions,
            controllerFor: _controllerFor,
            barcodeTypeFor: _barcodeTypeFor,
            isManualType: (id) => _manualBarcodeTypes.containsKey(id),
            onBarcodeTypeChanged: (id) => (type) => setState(() {
              _manualBarcodeTypes[id] = type;
              final value = _controllerFor(id).text.trim();
              final valid = value.isEmpty ||
                  BarcodeFormat.hasValidCheckDigit(value, barcodeType: type);
              _setVariantError(
                id,
                valid ? null : ProductBarcodesKeys.invalidCheckDigit,
              );
            }),
            onBarcodeChanged: (id) => (value) =>
                _onFactoryBarcodeChanged(id, value),
            onAddFactory: (id) => () => _addFactoryBarcode(id),
            onGenerateInternal: (id) => () => _generateInternalBarcode(id),
            onGenerateInternalForEmpty: _generateInternalForEmptyVariants,
            advancedVariantId: _advancedVariantId,
            onAdvancedVariantChanged: (id) =>
                setState(() => _advancedVariantId = id),
          ),
        );
        final viewController = scope.salesUnitsViewController;
        return viewController == null
            ? buildContent()
            : AnimatedBuilder(
                animation: viewController,
                builder: (context, _) => buildContent(),
              );
      },
    );
  }
  @override
  void dispose() {
    _scanCubit?.close();
    _section?.markInvalidFactoryDraft(false);
    _errorsByVariant.clear();
    _section?.removeListener(_onBarcodeSectionChanged);
    _eventsSubscription?.cancel();
    _previewSubscription?.cancel();
    for (final controller in _factoryControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }
}
