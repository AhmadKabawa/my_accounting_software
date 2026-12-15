import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/barcode_format.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/barcode_scan_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_draft_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_scan_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcodes_block_content.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_type_options.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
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
  BarcodeDraftActions? _draftActions;
  bool _hasUnsavedVariantChanges = false;
  int _pendingNewVariantCount = 0;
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
            scope: scope,
          ),
        )
        as ProductBarcodesSection;
    _scanCubit = sl<BarcodeScanCubit>(
      param1: _section!,
      param2: scope.canManage && !scope.readOnly,
    );
    _draftActions = BarcodeDraftActions(_section!);
    _section!.addListener(_onBarcodeSectionChanged);
    _hasUnsavedVariantChanges = _variantsAreDirty(scope);
    _pendingNewVariantCount = _pendingVariantsCount(scope);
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
  int _pendingVariantsCount(ProductDetailsScope scope) =>
      scope.latestPreviewSlice<VariantsPreviewSlice>()?.values
          .where((row) => row['id'] == null)
          .length ??
      0;

  void _refreshUnsavedVariantChanges() {
    final scope = widget.scope;
    if (scope == null || !mounted) return;
    final dirty = _variantsAreDirty(scope);
    final pending = _pendingVariantsCount(scope);
    if (dirty != _hasUnsavedVariantChanges ||
        pending != _pendingNewVariantCount) {
      setState(() {
        _hasUnsavedVariantChanges = dirty;
        _pendingNewVariantCount = pending;
      });
    }
  }
  BarcodeDraftActions get _actions => _draftActions!;

  Future<void> _generateInternalForEmptyVariants() async {
    final section = _section;
    if (section == null) return;
    final count = section.activeVariants
        .where((variant) => !section.hasActivePrimary(variant.id))
        .length;
    if (count == 0) {
      setState(() => _bulkRequestedCount = 0);
      return;
    }
    final confirmed = await showConfirmDialog(
      context,
      titleKey: SalesUnitsKeys.confirmBulkBarcodeTitle,
      messageKey: SalesUnitsKeys.confirmBulkBarcodeMessage,
      messageArgs: {'count': count.toString()},
      severity: ConfirmDialogSeverity.warning,
      impactKeys: [SalesUnitsKeys.confirmBulkBarcodeImpact],
    );
    if (!confirmed || !mounted) return;
    final requested = _actions.generateInternalForEmptyVariants();
    setState(() => _bulkRequestedCount = requested);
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
        Widget buildContent() => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_pendingNewVariantCount > 0) ...[
              InlineBanner(
                messageKey: SalesUnitsKeys.pendingNewVariantsBanner,
                messageArgs: {
                  'count': _pendingNewVariantCount.toString(),
                },
                variant: InlineBannerVariant.info,
              ),
              SizedBox(height: context.ui.spacing.sm),
            ],
            BlocBuilder<ProductDraftCoordinatorCubit, ProductDraftCoordinatorState>(
              builder: (context, saveState) => BarcodesBlockContent(
            section: section,
            scope: scope,
            salesUnitsQuery: scope.salesUnitsViewController?.state.query ??
                const SalesUnitsQuery(),
            salesUnitsController: scope.salesUnitsViewController,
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
            errorsByVariant: Map.unmodifiable(_actions.errorsByVariant),
            isSaving: saveState.status == SaveStatus.saving,
            onSave: scope.onSave,
            bulkRequestedCount: _bulkRequestedCount,
            barcodeTypes: productBarcodeTypeOptions,
            controllerFor: _actions.controllerFor,
            barcodeTypeFor: _actions.barcodeTypeFor,
            isManualType: (id) => _actions.manualBarcodeTypes.containsKey(id),
            onBarcodeTypeChanged: (id) => (type) => setState(() {
              _actions.manualBarcodeTypes[id] = type;
              final value = _actions.controllerFor(id).text.trim();
              final valid = value.isEmpty ||
                  BarcodeFormat.hasValidCheckDigit(value, barcodeType: type);
              _actions.setVariantError(
                id,
                valid ? null : ProductBarcodesKeys.invalidCheckDigit,
              );
            }),
            onBarcodeChanged: (id) => (value) => setState(
              () => _actions.onFactoryBarcodeChanged(id, value),
            ),
            onAddFactory: (id) => () => setState(() => _actions.addFactoryBarcode(id)),
            onGenerateInternal: (id) => () => setState(() => _actions.generateInternalBarcode(id)),
            onGenerateInternalForEmpty: _generateInternalForEmptyVariants,
            advancedVariantId: _advancedVariantId,
            onAdvancedVariantChanged: (id) =>
                setState(() => _advancedVariantId = id),
              ),
            ),
          ],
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
    _draftActions?.dispose();
    _section?.removeListener(_onBarcodeSectionChanged);
    _eventsSubscription?.cancel();
    _previewSubscription?.cancel();
    super.dispose();
  }
}
