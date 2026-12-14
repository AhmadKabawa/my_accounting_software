import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_toolbar_filters.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_toolbar_support.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/view_mode_switcher.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variants_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_variant_quick_add_dialog.dart';

class ProductSalesUnitsToolbar extends StatefulWidget {
  const ProductSalesUnitsToolbar({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  State<ProductSalesUnitsToolbar> createState() =>
      _ProductSalesUnitsToolbarState();
}

class _ProductSalesUnitsToolbarState extends State<ProductSalesUnitsToolbar> {
  late final TextEditingController _search;
  VariantsSectionCubit? _variants;
  ProductDetailsBarcodeManager? _barcodes;
  bool _barcodeLoadStarted = false;
  int? _requestedInternalCount;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(
      text: widget.scope.salesUnitsViewController?.state.query.search ?? '',
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final productId = widget.scope.productId;
    if (productId == null || !widget.scope.canManage || _variants != null) {
      return;
    }
    _variants = widget.scope.ensure(ProductSectionKey.variants, () {
      final cubit = VariantsSectionCubit(
        productId: productId,
        repository: sl<VariantsRepository>(),
        scope: widget.scope,
        previewSnapshots: context.read<ProductPreviewSnapshotStore>(),
      );
      unawaited(cubit.load());
      return cubit;
    }) as VariantsSectionCubit;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.scope.salesUnitsViewController;
    if (controller == null) return const SizedBox.shrink();
    final variants = _variants;
    if (variants == null) {
      return AnimatedBuilder(
        animation: controller,
        builder: (context, _) => _toolbar(context, controller, null),
      );
    }
    return BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
      bloc: variants,
      builder: (context, state) => AnimatedBuilder(
        animation: controller,
        builder: (context, _) => _toolbar(context, controller, state),
      ),
    );
  }

  Widget _toolbar(
    BuildContext context,
    SalesUnitsViewController controller,
    VariantsSectionState? variants,
  ) {
    final viewState = controller.state;
    final query = viewState.query;
    if (_search.text != query.search) _search.value = TextEditingValue(
      text: query.search,
      selection: TextSelection.collapsed(offset: query.search.length),
    );
    final canViewCosts = sl<AccessCubit>().can(const Permission('costs.view'));
    final colors = variants?.colors ?? const [];
    final sizes = variants?.sizes ?? const [];
    final sortOptions = ProductSalesUnitsToolbarSupport.sortOptions(viewState.activeTab, canViewCosts);
    final matrixAvailable = colors.isNotEmpty && sizes.isNotEmpty;
    final modes = switch (viewState.activeTab) {
      SalesUnitsTab.variants => [
        if (matrixAvailable) AppViewMode.grid,
        AppViewMode.table,
      ],
      SalesUnitsTab.quantity => [
        AppViewMode.table,
        AppViewMode.cards,
        if (matrixAvailable) AppViewMode.grid,
      ],
      _ => const <AppViewMode>[],
    };
    final selectedMode = viewState.viewMode ??
        (viewState.activeTab == SalesUnitsTab.variants && matrixAvailable
            ? AppViewMode.grid
            : AppViewMode.table);
    return FilterBar(
      searchController: _search,
      searchHintKey: SalesUnitsKeys.searchHint,
      onSearchChanged: controller.setSearch,
      activeFilters: ProductSalesUnitsToolbarSupport.activeFilters(context, controller),
      onClearAll: controller.clearFilters,
      sorts: query.sorts,
      sortOptions: sortOptions,
      defaultSorts: ProductSalesUnitsToolbarSupport.defaultSorts(viewState.activeTab),
      maxSorts: sortOptions.length,
      onSortsChanged: controller.setSorts,
      leading: modes.length > 1
          ? ViewModeSwitcher(
              modes: modes,
              selected: modes.contains(selectedMode) ? selectedMode : modes.first,
              onChanged: controller.setViewMode,
            )
          : null,
      trailing: _trailing(context, controller, variants, canViewCosts),
      searchSuffix: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            viewState.selectionMode
                ? SalesUnitsKeys.finishSelection
                : SalesUnitsKeys.selectRows,
            size: AppButtonSize.small,
            variant: AppButtonVariant.outlined,
            onPressed: controller.toggleSelectionMode,
          ),
          if (viewState.selectionMode &&
              viewState.selectedRowKeys.isNotEmpty) ...[
            SizedBox(width: context.ui.spacing.xs),
            AppText.raw(
              SalesUnitsKeys.selectedRows.tr(
                context: context,
                namedArgs: {
                  'count': viewState.selectedRowKeys.length.toString(),
                },
              ),
              type: AppTextType.labelMedium,
            ),
          ],
        ],
      ),
      filterControls: [
        ProductSalesUnitsToolbarFilters.build(context, controller, variants, canViewCosts),
      ],
    );
  }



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
            enabled: widget.scope.canManage,
            onSelected: _openBarcodeTab,
          ),
          AppMenuEntry(
            label: SalesUnitsKeys.menuGenerateInternal,
            icon: AppIcons.check,
            enabled: widget.scope.canManage,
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
        onPressed: widget.scope.canManage && missingCount > 0
            ? () => unawaited(_generateInternalBarcodes())
            : null,
        menuTooltipKey: SalesUnitsKeys.pricingToolsMenu,
        entries: [
          AppMenuEntry(
            label: SalesUnitsKeys.menuFactoryBarcode,
            icon: AppIcons.scan,
            enabled: widget.scope.canManage,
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
