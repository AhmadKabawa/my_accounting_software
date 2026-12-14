import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/presentation/sales_units_summary_content.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_read_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/navigation/product_details_sales_tabs_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variants_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';

class ProductSalesUnitsSummaryBlock extends StatefulWidget {
  const ProductSalesUnitsSummaryBlock({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  State<ProductSalesUnitsSummaryBlock> createState() =>
      _ProductSalesUnitsSummaryBlockState();
}

class _ProductSalesUnitsSummaryBlockState
    extends State<ProductSalesUnitsSummaryBlock> {
  ProductPricingCubit? _pricing;
  VariantsSectionCubit? _variants;
  ProductBarcodesSection? _barcodes;
  StreamSubscription<ProductDetailsEvent>? _events;

  AccessCubit get _access => sl<AccessCubit>();
  bool get _canViewCatalog =>
      _access.can(const Permission('catalog.manage'));
  bool get _canViewCosts => _access.can(const Permission('costs.view'));
  bool get _canViewPricing =>
      _canViewCatalog ||
      _canViewCosts ||
      _access.can(const Permission('pricing.manage'));

  @override
  void initState() {
    super.initState();
    final productId = widget.scope.productId;
    if (productId == null) return;
    if (_canViewPricing) {
      _pricing = sl<ProductPricingCubit>(param1: productId)..load();
    }
    if (_canViewCatalog) {
      final manager = widget.scope.barcodeManager;
      _barcodes = manager is ProductBarcodesSection ? manager : null;
      if (_barcodes != null) unawaited(_barcodes!.load());
    }
    _events = widget.scope.events?.stream.listen((event) {
      if (event is! SaveCompleted) return;
      _pricing?.load();
      _variants?.load();
      _barcodes?.load();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final productId = widget.scope.productId;
    if (!_canViewCatalog || productId == null || _variants != null) return;
    _variants = widget.scope.ensure(
      ProductSectionKey.variants,
      () {
        final cubit = VariantsSectionCubit(
          productId: productId,
          repository: sl<VariantsRepository>(),
          scope: widget.scope,
          previewSnapshots: context.read<ProductPreviewSnapshotStore>(),
        );
        unawaited(cubit.load());
        return cubit;
      },
    ) as VariantsSectionCubit;
    if (_variants!.state.status == VariantsLoadStatus.initial) {
      unawaited(_variants!.load());
    }
  }

  @override
  void dispose() {
    _events?.cancel();
    _pricing?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_canViewCatalog && !_canViewCosts && !_canViewPricing) {
      return const InlineBanner(
        messageKey: SalesUnitsKeys.summaryNoPermission,
        variant: InlineBannerVariant.warning,
      );
    }
    final pricing = _pricing;
    final variants = _variants;
    if ((_canViewPricing && pricing == null) ||
        (_canViewCatalog && variants == null)) {
      return const InlineBanner(
        messageKey: SalesUnitsKeys.viewStateUnavailable,
        variant: InlineBannerVariant.error,
      );
    }

    if (pricing != null && variants != null) {
      return BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
        bloc: variants,
        builder: (context, variantState) =>
            BlocBuilder<ProductPricingCubit, ProductPricingState>(
              bloc: pricing,
              builder: (context, pricingState) =>
                  _buildWithBarcodes(context, variantState, pricingState),
            ),
      );
    }
    if (variants != null) {
      return BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
        bloc: variants,
        builder: (context, variantState) => _buildWithBarcodes(
          variantState,
          const ProductPricingState(),
        ),
      );
    }
    if (pricing != null) {
      return BlocBuilder<ProductPricingCubit, ProductPricingState>(
        bloc: pricing,
        builder: (context, pricingState) => _buildWithBarcodes(
          const VariantsSectionState(),
          pricingState,
        ),
      );
    }
    return _buildWithBarcodes(
      const VariantsSectionState(),
      const ProductPricingState(),
    );
  }

  Widget _buildWithBarcodes(
    BuildContext context,
    VariantsSectionState variants,
    ProductPricingState pricing,
  ) {
    if ((_canViewCatalog &&
            (variants.status == VariantsLoadStatus.initial ||
                variants.status == VariantsLoadStatus.loading ||
                (_barcodes?.loading ?? false))) ||
        (_canViewPricing && pricing.loading && pricing.priceLists.isEmpty)) {
      return const AppSkeleton.tableRow(columns: 2);
    }
    final barcodes = _barcodes;
    if (_canViewCatalog && barcodes != null) {
      return AnimatedBuilder(
        animation: barcodes,
        builder: (context, _) => _summary(variants, pricing, barcodes),
      );
    }
    return _summary(context, variants, pricing, barcodes);
  }

  Widget _summary(
    BuildContext context,
    VariantsSectionState variants,
    ProductPricingState pricing,
    ProductBarcodesSection? barcodes,
  ) {
    final variantsAvailable =
        !_canViewCatalog || variants.status == VariantsLoadStatus.ready;
    final barcodesAvailable =
        !_canViewCatalog || (barcodes != null && !barcodes.failed);
    final pricingAvailable = !_canViewPricing ||
        pricing.failure == null ||
        pricing.priceLists.isNotEmpty;
    final source = SalesUnitsSummaryRead(
      priceLists: pricing.priceLists,
      pricesByPriceList: pricing.pricesByPriceList,
      priceListLoadFailures: pricing.priceListLoadFailures,
      activePersistedVariantIds: {
        if (_canViewCatalog)
          for (final row in variants.rows)
            if (row.id != null && row.isActive) row.id!,
      },
      inactiveVariantsCount: _canViewCatalog
          ? variants.rows
              .where((row) => row.id != null && !row.isActive)
              .length
          : 0,
      barcodeEntries: [
        if (_canViewCatalog && barcodesAvailable)
          for (final row in barcodes!.activeBarcodes)
            SalesUnitsBarcodeRead(
              variantId: row.variantId,
              barcode: row.barcode,
              barcodeType: row.barcodeType,
              isPrimary: row.isPrimary,
              isActive: row.isActive,
            ),
      ],
      activePricingRows: [
        if (_canViewPricing)
          for (final rows in pricing.pricesByPriceList.values)
            for (final row in rows)
              if (row.isActive) row,
      ],
      variantsAvailable: variantsAvailable,
      barcodesAvailable: barcodesAvailable,
      pricingAvailable: pricingAvailable,
    );
    final report = SalesUnitsSummaryCalculator.compute(
      source: source,
      canViewCatalog: _canViewCatalog,
      canViewCosts: _canViewCosts,
      canViewPricing: _canViewPricing,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_canViewCatalog && variants.failure != null) ...[
          InlineBanner(
            messageKey: variants.failure!.messageKey,
            variant: InlineBannerVariant.error,
          ),
          SizedBox(height: context.ui.spacing.sm),
        ],
        SalesUnitsSummaryContent(
          report: report,
          canViewPricing: _canViewPricing,
          pricingAvailable: pricingAvailable,
          hasUnavailableSources: !variantsAvailable ||
              !barcodesAvailable ||
              !pricingAvailable,
          onOpenPriceList: _openPriceList,
          onOpenMissingBarcode: () => _open(
            SalesUnitsTab.barcode,
            (controller) => controller.setBarcodePresenceFilter(
              SalesUnitsBarcodePresenceFilter.missingOnly,
            ),
          ),
          onOpenMissingCost: () => _open(
            SalesUnitsTab.price,
            (controller) => controller.setPriceIssueFilter(
              SalesUnitsPriceIssueFilter.missingCost,
            ),
          ),
          onOpenBelowCost: () => _open(
            SalesUnitsTab.price,
            (controller) => controller.setPriceIssueFilter(
              SalesUnitsPriceIssueFilter.belowCost,
            ),
          ),
          onOpenNoRate: () => _open(
            SalesUnitsTab.price,
            (controller) => controller.setPriceIssueFilter(
              SalesUnitsPriceIssueFilter.noRate,
            ),
          ),
          onOpenInactive: () => _open(
            SalesUnitsTab.variants,
            (controller) => controller.setStatusFilter(
              SalesUnitsStatusFilter.inactive,
            ),
          ),
        ),
      ],
    );
  }

  void _openPriceList(PriceListSummaryRow row) {
    _open(SalesUnitsTab.price, (controller) {
      controller.setPriceListFilter(row.priceList.id);
      if (row.kind == PriceListUniformityKind.missing) {
        controller.setPriceIssueFilter(SalesUnitsPriceIssueFilter.missingPrice);
      } else if (row.kind == PriceListUniformityKind.noRate) {
        controller.setPriceIssueFilter(SalesUnitsPriceIssueFilter.noRate);
      }
    });
  }

  void _open(
    SalesUnitsTab tab,
    void Function(SalesUnitsViewController controller) updateFilter,
  ) {
    final controller = widget.scope.salesUnitsViewController;
    if (controller != null) {
      updateFilter(controller);
      if (!controller.state.showFilters) controller.toggleFilters();
    }
    widget.scope.navigateTo(ProductDetailsSalesTabsMapper.locationForTab(tab));
  }
}
