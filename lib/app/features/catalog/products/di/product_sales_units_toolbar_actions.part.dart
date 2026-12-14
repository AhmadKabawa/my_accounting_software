part of 'product_sales_units_toolbar.dart';

extension _ProductSalesUnitsToolbarActions on _ProductSalesUnitsToolbarState {
Widget? _trailing(
  BuildContext context,
  SalesUnitsViewController controller,
  VariantsSectionState? variants,
  bool canViewCosts,
) {
  final canViewPrice =
      widget.scope.canManage ||
      sl<AccessCubit>().can(const Permission('pricing.manage')) ||
      canViewCosts;
  if (controller.state.activeTab == SalesUnitsTab.variants) {
    final ready = variants?.status == VariantsLoadStatus.ready;
    final canAdd = widget.scope.canManage &&
          !widget.scope.readOnly &&
        ready &&
        (variants?.colors.isNotEmpty ?? false) &&
        (variants?.sizes.isNotEmpty ?? false);
    Future<void> addVariant() async {
      final cubit = _variants;
      if (cubit == null || !canAdd) return;
      await showProductSalesUnitsVariantQuickAddDialog(
        context,
        cubit: cubit,
      );
    }

    return AppSplitButton.raw(
      ProductVariantsKeys.addVariant.tr(context: context),
      icon: AppIcons.add,
      onPressed: canAdd ? () => unawaited(addVariant()) : null,
      menuTooltipKey: SalesUnitsKeys.pricingToolsMenu,
      entries: [
        AppMenuEntry(
          label: SalesUnitsKeys.menuPrice,
          icon: AppIcons.sale,
          enabled: canViewPrice,
          onSelected: () => widget.scope.navigateTo(
            const ProductDetailsLocation(tab: ProductDetailsTab.pricing),
          ),
        ),
        AppMenuEntry(
          label: SalesUnitsKeys.menuFactoryBarcode,
          icon: AppIcons.scan,
          enabled: widget.scope.canManage && !widget.scope.readOnly,
          onSelected: _openBarcodeTab,
        ),
        AppMenuEntry(
          label: SalesUnitsKeys.menuGenerateInternal,
          icon: AppIcons.check,
          enabled: widget.scope.canManage && !widget.scope.readOnly,
          onSelected: () => unawaited(_generateInternalBarcodes()),
        ),
        AppMenuEntry(
          label: SalesUnitsKeys.menuMarketCost,
          icon: AppIcons.cash,
          enabled: sl<AccessCubit>().can(const Permission('costs.manage')),
          onSelected: () => widget.scope.navigateTo(
            const ProductDetailsLocation(tab: ProductDetailsTab.pricing),
          ),
        ),
      ],
    );
  }
  if (controller.state.activeTab == SalesUnitsTab.barcode) {
    final manager = _ensureBarcodeManager();
    final missingCount = manager?.missingPrimaryCount ?? 0;
    final action = AppSplitButton.raw(
      SalesUnitsKeys.completeBarcodesCount.tr(
        context: context,
        namedArgs: {'count': missingCount.toString()},
      ),
      icon: AppIcons.scan,
      onPressed: widget.scope.canManage && !widget.scope.readOnly && missingCount > 0
          ? () => unawaited(_generateInternalBarcodes())
          : null,
      menuTooltipKey: SalesUnitsKeys.pricingToolsMenu,
      entries: [
        AppMenuEntry(
          label: SalesUnitsKeys.menuFactoryBarcode,
          icon: AppIcons.scan,
          enabled: widget.scope.canManage && !widget.scope.readOnly,
          onSelected: _openBarcodeTab,
        ),
        AppMenuEntry(
          label: SalesUnitsKeys.menuPrice,
          icon: AppIcons.sale,
          enabled: canViewPrice,
          onSelected: () => widget.scope.navigateTo(
            const ProductDetailsLocation(tab: ProductDetailsTab.pricing),
          ),
        ),
        AppMenuEntry(
          label: SalesUnitsKeys.menuMarketCost,
          icon: AppIcons.cash,
          enabled: sl<AccessCubit>().can(const Permission('costs.manage')),
          onSelected: () => widget.scope.navigateTo(
            const ProductDetailsLocation(tab: ProductDetailsTab.pricing),
          ),
        ),
      ],
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        action,
        if (_requestedInternalCount != null) ...[
          SizedBox(width: context.ui.spacing.xs),
          AppText.raw(
            _requestedInternalCount == 0
                ? ProductBarcodesKeys.bulkNoEmptyVariants.tr(context: context)
                : ProductBarcodesKeys.bulkInternalRequested.tr(
                    context: context,
                    namedArgs: {'count': _requestedInternalCount.toString()},
                  ),
            type: AppTextType.bodySmall,
          ),
        ],
      ],
    );
  }
  return null;
}

ProductDetailsBarcodeManager? _ensureBarcodeManager() {
  final manager = _barcodes ??= widget.scope.barcodeManager;
  if (manager != null && !_barcodeLoadStarted) {
    _barcodeLoadStarted = true;
    unawaited(
      manager.load().then((_) {
        if (mounted) setState(() {});
      }),
    );
  }
  return manager;
}

Future<void> _generateInternalBarcodes() async {
  final manager = _ensureBarcodeManager();
  if (manager == null) return;
  await manager.load();
  if (!mounted) return;
  final count = manager.requestInternalForEmptyVariants();
  widget.scope.onDraftChanged?.call();
  setState(() => _requestedInternalCount = count);
}

void _openBarcodeTab() => widget.scope.navigateTo(
  const ProductDetailsLocation(
    tab: ProductDetailsTab.details,
    section: ProductDetailsSection.barcodes,
  ),
);
}
