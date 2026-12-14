import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_toolbar_filters.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_toolbar_support.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/view_mode_switcher.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/navigation/product_details_sales_tabs_mapper.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/variants_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';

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

  Future<void> _generateInternalForSelected() async {
    final controller = widget.scope.salesUnitsViewController;
    if (controller == null) return;
    final selectedIds = controller.state.selectedRowKeys
        .where((key) => key.startsWith('id:'))
        .map((key) => int.tryParse(key.substring(3)))
        .whereType<int>()
        .toSet();
    if (selectedIds.isEmpty) return;
    final manager = widget.scope.barcodeManager;
    if (manager == null) return;
    if (!manager.isDirty) await manager.load();
    if (!mounted) return;
    final targets = selectedIds
        .where((id) => !manager.hasActivePrimary(id))
        .toSet();
    if (targets.isEmpty) return;
    final confirmed = await showConfirmDialog(
      context,
      titleKey: SalesUnitsKeys.confirmBulkBarcodeTitle,
      messageKey: SalesUnitsKeys.confirmBulkBarcodeMessage,
      messageArgs: {'count': targets.length.toString()},
      severity: ConfirmDialogSeverity.warning,
      impactKeys: [SalesUnitsKeys.confirmBulkBarcodeImpact],
    );
    if (!confirmed || !mounted) return;
    for (final id in targets) {
      manager.useInternalAsPrimary(id);
    }
  }

  void _openSalesTab(SalesUnitsTab tab) {
    widget.scope.navigateTo(
      ProductDetailsSalesTabsMapper.locationForTab(tab),
    );
  }

  Widget _variantSplitButton() {
    final canManagePricing = sl<AccessCubit>().can(
      const Permission('pricing.manage'),
    );
    final canManageCosts = sl<AccessCubit>().can(
      const Permission('costs.manage'),
    );
    final canManageCatalog = widget.scope.canManage && !widget.scope.readOnly;
    final entries = <AppMenuEntry>[
      AppMenuEntry(
        label: SalesUnitsKeys.addNewVariant,
        icon: AppIcons.add,
        onSelected: () => _variants?.addSelectedVariant(),
        enabled: _variants != null,
      ),
      if (canManageCatalog || canManagePricing)
        AppMenuEntry(
          label: SalesUnitsKeys.tabPrice,
          icon: AppIcons.sale,
          onSelected: () => _openSalesTab(SalesUnitsTab.price),
        ),
      if (canManageCatalog)
        AppMenuEntry(
          label: SalesUnitsKeys.scanFactoryBarcode,
          icon: AppIcons.scan,
          onSelected: () => _openSalesTab(SalesUnitsTab.barcode),
        ),
      if (canManageCatalog)
        AppMenuEntry(
          label: SalesUnitsKeys.generateInternalBarcode,
          icon: AppIcons.check,
          onSelectedAsync: _generateInternalForSelected,
          enabled: widget.scope.salesUnitsViewController?.state.selectedRowKeys
                  .any((key) => key.startsWith('id:')) ??
              false,
        ),
      if (canManageCosts)
        AppMenuEntry(
          label: SalesUnitsKeys.addMarketCost,
          icon: AppIcons.cash,
          onSelected: () => _openSalesTab(SalesUnitsTab.price),
        ),
    ];
    return AppSplitButton(
      labelKey: SalesUnitsKeys.addNewVariant,
      icon: AppIcons.add,
      onPressed: _variants == null ? null : () => _variants!.addSelectedVariant(),
      entries: entries,
      menuTooltipKey: SalesUnitsKeys.addMenuTooltip,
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
    final canManagePricing = sl<AccessCubit>().can(
      const Permission('pricing.manage'),
    );
    final canViewInventory = sl<AccessCubit>().can(
      const Permission('inventory.view'),
    );
    final canManageCatalog = widget.scope.canManage && !widget.scope.readOnly;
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
      filterControls: [
        ProductSalesUnitsToolbarFilters.build(context, controller, variants, canViewCosts),
      ],
      trailing: viewState.activeTab == SalesUnitsTab.variants && canManageCatalog
          ? _variantSplitButton()
          : (viewState.activeTab == SalesUnitsTab.price && canManagePricing) ||
                (viewState.activeTab == SalesUnitsTab.barcode && canManageCatalog) ||
                (viewState.activeTab == SalesUnitsTab.quantity && canViewInventory)
          ? AppButton(
              viewState.selectionMode
                  ? SalesUnitsKeys.finishSelection
                  : SalesUnitsKeys.selectRows,
              size: AppButtonSize.small,
              variant: AppButtonVariant.outlined,
              onPressed: controller.toggleSelectionMode,
            )
          : null,
    );
  }


}
