import 'dart:async';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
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

  @override
  void initState() {
    super.initState();
    final productId = widget.scope.productId;
    if (productId == null) return;
    _pricing = sl<ProductPricingCubit>(param1: productId)..load();
    final manager = widget.scope.barcodeManager;
    _barcodes = manager is ProductBarcodesSection ? manager : null;
    if (_barcodes != null) unawaited(_barcodes!.load());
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
    if (productId == null || _variants != null) return;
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
    final pricing = _pricing;
    final variants = _variants;
    if (pricing == null || variants == null) {
      return const InlineBanner(
        messageKey: SalesUnitsKeys.viewStateUnavailable,
        variant: InlineBannerVariant.error,
      );
    }
    return BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
      bloc: variants,
      builder: (context, variantState) =>
          BlocBuilder<ProductPricingCubit, ProductPricingState>(
            bloc: pricing,
            builder: (context, pricingState) {
              final barcodes = _barcodes;
              if (barcodes == null) {
                return _summary(context, variantState, pricingState, null);
              }
              return AnimatedBuilder(
                animation: barcodes,
                builder: (context, _) => _summary(
                  context,
                  variantState,
                  pricingState,
                  barcodes,
                ),
              );
            },
          ),
    );
  }

  Widget _summary(
    BuildContext context,
    VariantsSectionState variants,
    ProductPricingState pricing,
    ProductBarcodesSection? barcodes,
  ) {
    final canViewCatalog = sl<AccessCubit>().can(
      const Permission('catalog.manage'),
    );
    final canViewCosts = sl<AccessCubit>().can(const Permission('costs.view'));
    final canViewPricing = canViewCatalog ||
        canViewCosts ||
        sl<AccessCubit>().can(const Permission('pricing.manage'));
    if (!canViewCatalog && !canViewCosts && !canViewPricing) {
      return const InlineBanner(
        messageKey: SalesUnitsKeys.quantityPermissionDenied,
        variant: InlineBannerVariant.warning,
      );
    }
    if (variants.status == VariantsLoadStatus.initial ||
        variants.status == VariantsLoadStatus.loading ||
        (pricing.loading && pricing.priceLists.isEmpty) ||
        (barcodes?.loading ?? false)) {
      return const AppSkeleton.tableRow(columns: 2);
    }

    final variantsAvailable = variants.status == VariantsLoadStatus.ready;
    final barcodesAvailable = barcodes != null && !barcodes.failed;
    final pricingAvailable = pricing.failure == null || pricing.priceLists.isNotEmpty;
    final source = SalesUnitsSummaryRead(
      priceLists: pricing.priceLists,
      pricesByPriceList: pricing.pricesByPriceList,
      priceListLoadFailures: pricing.priceListLoadFailures,
      activePersistedVariantIds: {
        for (final row in variants.rows)
          if (row.id != null && row.isActive) row.id!,
      },
      inactiveVariantsCount: variants.rows
          .where((row) => row.id != null && !row.isActive)
          .length,
      barcodeEntries: [
        if (barcodesAvailable)
          for (final row in barcodes.activeBarcodes)
            SalesUnitsBarcodeRead(
              variantId: row.variantId,
              barcode: row.barcode,
              barcodeType: row.barcodeType,
              isPrimary: row.isPrimary,
              isActive: row.isActive,
            ),
      ],
      activePricingRows: [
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
      canViewCatalog: canViewCatalog,
      canViewCosts: canViewCosts,
      canViewPricing: canViewPricing,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!variantsAvailable || !barcodesAvailable || !pricingAvailable)
          const InlineBanner(
            messageKey: SalesUnitsKeys.summaryLoadFailed,
            variant: InlineBannerVariant.warning,
          ),
          SizedBox(height: context.ui.spacing.sm),
        if (variants.failure != null)
          InlineBanner(
            messageKey: variants.failure!.messageKey,
            variant: InlineBannerVariant.error,
          ),
          SizedBox(height: context.ui.spacing.sm),
        if (canViewPricing) ...[
          AppText(
            SalesUnitsKeys.summaryPricesTitle,
            type: AppTextType.titleSmall,
          ),
          SizedBox(height: context.ui.spacing.sm),
          if (pricingAvailable && report.priceListRows.isEmpty)
            const AppText(SalesUnitsKeys.summaryNoLists),
          for (final row in report.priceListRows) ...[
            _priceListCard(context, row),
            SizedBox(height: context.ui.spacing.sm),
          ],
        ],
        if (report.missingBarcodeCount != null) ...[
          _metricCard(
            context,
            SalesUnitsKeys.summaryMissingBarcode,
            report.missingBarcodeCount,
            () => _open(
              SalesUnitsTab.barcode,
              (controller) => controller.setBarcodePresenceFilter(
                SalesUnitsBarcodePresenceFilter.missingOnly,
              ),
            ),
          ),
          SizedBox(height: context.ui.spacing.sm),
        ],
        if (report.missingCostCount != null) ...[
          _metricCard(
            context,
            SalesUnitsKeys.summaryMissingCost,
            report.missingCostCount,
            () => _open(
              SalesUnitsTab.price,
              (controller) => controller.setPriceIssueFilter(
                SalesUnitsPriceIssueFilter.missingCost,
              ),
            ),
          ),
          SizedBox(height: context.ui.spacing.sm),
        ],
        if (report.belowCostCount != null) ...[
          _metricCard(
            context,
            SalesUnitsKeys.summaryBelowCost,
            report.belowCostCount,
            () => _open(
              SalesUnitsTab.price,
              (controller) => controller.setPriceIssueFilter(
                SalesUnitsPriceIssueFilter.belowCost,
              ),
            ),
          ),
          SizedBox(height: context.ui.spacing.sm),
        ],
        if (report.noRateCount != null) ...[
          _metricCard(
            context,
            SalesUnitsKeys.summaryNoRate,
            report.noRateCount,
            () => _open(
              SalesUnitsTab.price,
              (controller) => controller.setPriceIssueFilter(
                SalesUnitsPriceIssueFilter.noRate,
              ),
            ),
          ),
          SizedBox(height: context.ui.spacing.sm),
        ],
        if (report.inactiveVariantsCount != null) ...[
          _metricCard(
            context,
            SalesUnitsKeys.summaryInactive,
            report.inactiveVariantsCount,
            () => _open(
              SalesUnitsTab.variants,
              (controller) => controller.setStatusFilter(
                SalesUnitsStatusFilter.inactive,
              ),
            ),
          ),
          SizedBox(height: context.ui.spacing.sm),
        ],
      ],
    );
  }

  Widget _priceListCard(BuildContext context, PriceListSummaryRow row) {
    final label = switch (row.kind) {
      PriceListUniformityKind.unified => SalesUnitsKeys.summaryUnified,
      PriceListUniformityKind.unifiedExcept => SalesUnitsKeys.summaryUnifiedExcept,
      PriceListUniformityKind.varied => SalesUnitsKeys.summaryVaried,
      PriceListUniformityKind.missing => SalesUnitsKeys.summaryMissing,
      PriceListUniformityKind.noRate => SalesUnitsKeys.summaryNoRate,
      PriceListUniformityKind.loadFailed => SalesUnitsKeys.summaryLoadFailed,
    };
    return AppCard(
      child: Padding(
        padding: context.ui.padding.all(AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText.raw(row.priceList.name, type: AppTextType.titleSmall),
                  SizedBox(height: context.ui.spacing.xs),
                  AppText(label, type: AppTextType.bodySmall),
                  if (row.exceptionLabels.isNotEmpty) ...[
                    SizedBox(height: context.ui.spacing.xs),
                    AppText.raw(row.exceptionLabels.join('، ')),
                  ],
                  if (row.missingCount > 0) ...[
                    SizedBox(height: context.ui.spacing.xs),
                    AppText.raw(row.missingCount.toString()),
                  ],
                ],
              ),
            ),
            SizedBox(width: context.ui.spacing.sm),
            AppButton(
              SalesUnitsKeys.summaryOpen,
              size: AppButtonSize.small,
              variant: AppButtonVariant.secondary,
              onPressed: () => _open(
                SalesUnitsTab.price,
                (controller) {
                  controller.setPriceListFilter(row.priceList.id);
                  if (row.kind == PriceListUniformityKind.missing) {
                    controller.setPriceIssueFilter(
                      SalesUnitsPriceIssueFilter.missingPrice,
                    );
                  } else if (row.kind == PriceListUniformityKind.noRate) {
                    controller.setPriceIssueFilter(
                      SalesUnitsPriceIssueFilter.noRate,
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricCard(
    BuildContext context,
    AppKey title,
    int? count,
    VoidCallback onOpen,
  ) => AppCard(
    child: Padding(
      padding: context.ui.padding.all(AppSpacing.md),
      child: Row(
        children: [
          Expanded(child: AppText(title, type: AppTextType.titleSmall)),
          AppText.raw(count?.toString() ?? '—', type: AppTextType.codeMono),
          SizedBox(width: context.ui.spacing.sm),
          AppButton(
            SalesUnitsKeys.summaryOpen,
            size: AppButtonSize.small,
            variant: AppButtonVariant.secondary,
            onPressed: onOpen,
          ),
        ],
      ),
    ),
  );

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
