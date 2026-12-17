import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit_provider.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_header.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/actions/pricing_price_cards_print_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcode_print_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_side_panel_host.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_shell_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_tab_spec.dart';

/// The section header is outside AppTabs; tab navigation therefore never
/// pushes the primary action or preview control below the tab strip.
class ProductSalesUnitsPrimaryHeader extends StatefulWidget {
  const ProductSalesUnitsPrimaryHeader({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  State<ProductSalesUnitsPrimaryHeader> createState() =>
      _ProductSalesUnitsPrimaryHeaderState();
}

class _ProductSalesUnitsPrimaryHeaderState
    extends State<ProductSalesUnitsPrimaryHeader> {
  ProductDetailsScope get scope => widget.scope;
  void Function(SalesUnitsAction? action)? _quantityLabelsOpener;

  @override
  void didUpdateWidget(covariant ProductSalesUnitsPrimaryHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.scope, widget.scope)) {
      final opener = _quantityLabelsOpener;
      if (opener != null &&
          identical(
            oldWidget.scope.salesUnitsPanelOpeners[SalesUnitsTab.quantity],
            opener,
          )) {
        oldWidget.scope.salesUnitsPanelOpeners.remove(SalesUnitsTab.quantity);
      }
      _quantityLabelsOpener = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = scope.salesUnitsViewController;
    if (controller == null) return _header(context, null);
    final tableController = scope.salesUnitsTableController;
    final listenables = <Listenable>[
      controller,
      if (tableController != null) tableController,
      scope.salesUnitsPanelOpenersRevision,
    ];
    return AnimatedBuilder(
      animation: Listenable.merge(listenables),
      builder: (context, _) => _header(context, controller.state),
    );
  }

  void _registerQuantityLabelsOpener(ProductPricingCubit cubit) {
    if (scope.salesUnitsPanelOpeners[SalesUnitsTab.quantity] != null) return;
    void openLabels(SalesUnitsAction? action) {
      if (action != null && action != SalesUnitsAction.labels) return;
      scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.bulkEdit;
      scope.desktopSidePanel.value = (panelContext) => BlocProvider.value(
        value: cubit,
        child: AppDetailsPanel(
          titleKey: SalesUnitsShellKeys.primaryLabels,
          closeLabelKey: SalesUnitsKeys.closeDetails,
          onClose: () {
            scope.desktopSidePanel.value = null;
            if (ModalRoute.of(panelContext) is PopupRoute) {
              Navigator.of(panelContext).pop();
            }
          },
          child: Padding(
            padding: EdgeInsets.all(panelContext.ui.spacing.md),
            child: Tooltip(
              message: PricingPriceCardsPrintAction.isSupported
                  ? SalesUnitsShellKeys.primaryLabels.tr(context: panelContext)
                  : ProductPricingKeys.priceCardsUnsupported.tr(context: panelContext),
              child: AppButton.raw(
                SalesUnitsShellKeys.primaryLabels.tr(context: panelContext),
                icon: AppIcons.image,
                onPressed: PricingPriceCardsPrintAction.isSupported
                    ? () {
                        final selectedKeys =
                            scope.salesUnitsViewController?.state.selectedRowKeys ??
                            const <String>{};
                        final selectedIds = selectedKeys
                            .map(SalesUnitsRowKey.tryParse)
                            .whereType<SavedSalesUnitsRowKey>()
                            .map((key) => key.id)
                            .toSet();
                        final selectedRows = selectedKeys.isEmpty
                            ? cubit.state.variants
                            : cubit.state.variants
                                .where((row) => selectedIds.contains(row.variantId))
                                .toList(growable: false);
                        PricingPriceCardsPrintAction.show(
                          panelContext,
                          scope: scope,
                          state: cubit.state.copyWith(variants: selectedRows),
                        );
                      }
                    : null,
              ),
            ),
          ),
        ),
      );
    }

    _quantityLabelsOpener = openLabels;
    scope.salesUnitsPanelOpeners[SalesUnitsTab.quantity] = openLabels;
  }

  Widget _pricingHeader(BuildContext context) {
    final controller = scope.salesUnitsViewController;
    if (!sl.isRegistered<ProductPricingCubit>()) return const SizedBox.shrink();
    final cubit = ProductPricingCubitProvider.obtain(scope);
    return BlocBuilder<ProductPricingCubit, ProductPricingState>(
      bloc: cubit,
      builder: (context, state) => ProductPricingHeader(
        state: state,
        selectedPriceListIds:
            controller?.state.query.priceListIds ?? const <int>{},
        onPriceListIdsChanged: (ids) =>
            controller?.setPriceListFilter(ids),
        onOpenAlerts: () =>
            scope.salesUnitsAlertsOpeners[SalesUnitsTab.price]?.call(),
      ),
    );
  }

  Widget _header(BuildContext context, SalesUnitsViewState? viewState) {
    final tab = viewState?.activeTab ?? SalesUnitsTab.variants;
    final selectedSavedCount = viewState?.selectedRowKeys
            .where((key) => SalesUnitsRowKey.tryParse(key) is SavedSalesUnitsRowKey)
            .length ??
        0;
    final visibleKeys = scope.salesUnitsTableController?.visibleRowKeysFor(tab) ??
        const <String>{};
    final visibleSavedCount = visibleKeys
        .where((key) => SalesUnitsRowKey.tryParse(key) is SavedSalesUnitsRowKey)
        .length;
    final canManageCatalog = scope.canManage && !scope.readOnly;
    final canManagePricing = sl.isRegistered<AccessCubit>() &&
        sl<AccessCubit>().can(const Permission('pricing.manage'));
    final canViewInventory = sl.isRegistered<AccessCubit>() &&
        sl<AccessCubit>().can(const Permission('inventory.view'));
    if (tab == SalesUnitsTab.quantity &&
        scope.productId != null &&
        sl.isRegistered<ProductPricingCubit>()) {
      _registerQuantityLabelsOpener(
        ProductPricingCubitProvider.obtain(scope),
      );
    }
    final panelOpener = scope.salesUnitsPanelOpeners[tab];
    final primaryLabel = switch (tab) {
      SalesUnitsTab.price => SalesUnitsShellKeys.primaryPricing.tr(context: context),
      SalesUnitsTab.barcode => SalesUnitsShellKeys.primaryGenerate.tr(
          context: context,
          namedArgs: {
            'count': (selectedSavedCount > 0
                    ? selectedSavedCount
                    : visibleSavedCount).toString(),
          },
        ),
      SalesUnitsTab.quantity => SalesUnitsShellKeys.primaryLabels.tr(context: context),
      SalesUnitsTab.summary => SalesUnitsShellKeys.primarySummary.tr(context: context),
      SalesUnitsTab.variants => SalesUnitsShellKeys.primaryAdd.tr(context: context),
    };
    final canOpenPanel = switch (tab) {
      SalesUnitsTab.summary => false,
      SalesUnitsTab.variants => canManageCatalog,
      SalesUnitsTab.price => canManagePricing || canManageCatalog,
      SalesUnitsTab.barcode => canManageCatalog,
      SalesUnitsTab.quantity =>
        (canManageCatalog || canManagePricing || canViewInventory) &&
            PricingPriceCardsPrintAction.isSupported,
    };
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.ui.spacing.sm),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: context.ui.spacing.md,
        runSpacing: context.ui.spacing.sm,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppText(
                SalesUnitsShellKeys.sectionTitle,
                type: AppTextType.titleMedium,
              ),
              SizedBox(width: context.ui.spacing.sm),
              if (tab == SalesUnitsTab.price || tab == SalesUnitsTab.variants ||
                  tab == SalesUnitsTab.barcode)
                AppBadge(
                  label: tab == SalesUnitsTab.price
                      ? SalesUnitsShellKeys.statusImmediate
                      : SalesUnitsShellKeys.statusDraft,
                  size: AppBadgeSize.small,
                ),
            ],
          ),
          if (tab == SalesUnitsTab.price && scope.productId != null)
            _pricingHeader(context),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Tooltip(
                message: tab == SalesUnitsTab.summary
                    ? SalesUnitsKeys.controlUnavailable.tr(context: context)
                    : tab == SalesUnitsTab.quantity && !PricingPriceCardsPrintAction.isSupported
                        ? ProductPricingKeys.priceCardsUnsupported.tr(context: context)
                        : primaryLabel,
                child: AppSplitButton.raw(
                primaryLabel,
                size: AppButtonSize.small,
                menuTooltipKey: SalesUnitsKeys.addMenuTooltip,
                onPressed: canOpenPanel && panelOpener != null
                    ? () => invokeSalesUnitsPanelOpener(tab, scope.salesUnitsPanelOpeners)
                    : null,
                entries: switch (tab) {
                  SalesUnitsTab.variants => [
                      AppMenuEntry(
                        label: SalesUnitsKeys.bulkSetUnit,
                        onSelected: () => panelOpener?.call(SalesUnitsAction.unit),
                        enabled: canOpenPanel,
                      ),
                      AppMenuEntry(
                        label: SalesUnitsKeys.filterStatus,
                        onSelected: () => panelOpener?.call(SalesUnitsAction.status),
                        enabled: canOpenPanel,
                      ),
                      AppMenuEntry(
                        label: SalesUnitsShellKeys.primaryLabels,
                        onSelected: () => panelOpener?.call(SalesUnitsAction.labels),
                        enabled: canOpenPanel,
                      ),
                    ],
                  SalesUnitsTab.price => [
                      AppMenuEntry(
                        label: SalesUnitsKeys.completePrices,
                        onSelected: () => panelOpener?.call(SalesUnitsAction.completeMissing),
                        enabled: canOpenPanel,
                      ),
                      AppMenuEntry(
                        label: ProductPricingKeys.addMarketCost,
                        onSelected: () => panelOpener?.call(SalesUnitsAction.marketCost),
                        enabled: canOpenPanel,
                      ),
                      AppMenuEntry(
                        label: ProductPricingKeys.priceCards,
                        onSelected: () => panelOpener?.call(SalesUnitsAction.priceCards),
                        enabled: canOpenPanel && PricingPriceCardsPrintAction.isSupported,
                        description: PricingPriceCardsPrintAction.isSupported
                            ? null
                            : ProductPricingKeys.priceCardsUnsupported,
                      ),
                    ],
                  SalesUnitsTab.barcode => [
                      AppMenuEntry(
                        label: SalesUnitsKeys.scanFactoryBarcode,
                        onSelected: () => panelOpener?.call(SalesUnitsAction.factoryBarcode),
                        enabled: canOpenPanel,
                      ),
                      AppMenuEntry(
                        label: BarcodePrintKeys.printLabels,
                        onSelected: () => panelOpener?.call(SalesUnitsAction.labels),
                        enabled: canOpenPanel,
                      ),
                    ],
                  SalesUnitsTab.quantity || SalesUnitsTab.summary => const [],
                },
                ),
              ),
              SizedBox(width: context.ui.spacing.xs),
              ValueListenableBuilder<bool>(
                valueListenable: scope.salesUnitsPreviewOpen,
                builder: (context, open, _) => AppIconButton(
                  open ? AppIcons.visibilityOff : AppIcons.visibility,
                  tooltipKey:
                      open ? SalesUnitsKeys.hidePreview : SalesUnitsKeys.showPreview,
                  onPressed: () => scope.salesUnitsPreviewOpen.value = !open,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    final opener = _quantityLabelsOpener;
    if (opener != null &&
        identical(
          scope.salesUnitsPanelOpeners[SalesUnitsTab.quantity],
          opener,
        )) {
      scope.salesUnitsPanelOpeners.remove(SalesUnitsTab.quantity);
    }
    super.dispose();
  }
}
