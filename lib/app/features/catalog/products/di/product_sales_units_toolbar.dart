import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/view_mode_switcher.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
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
    final sortOptions = _sortOptions(viewState.activeTab, canViewCosts);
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
      activeFilters: _activeFilters(context, controller),
      onClearAll: controller.clearFilters,
      sorts: query.sorts,
      sortOptions: sortOptions,
      defaultSorts: _defaultSorts(viewState.activeTab),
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
        _filters(context, controller, variants, canViewCosts),
      ],
    );
  }

  Widget _filters(
    BuildContext context,
    SalesUnitsViewController controller,
    VariantsSectionState? variants,
    bool canViewCosts,
  ) {
    final query = controller.state.query;
    final controls = <Widget>[
      if (variants?.colors.isNotEmpty ?? false) ...[
        const AppText(SalesUnitsKeys.filterColor),
        AppChipSelect<String>(
          multiple: false,
          options: [
            for (final color in variants!.colors)
              AppChipOption(value: color.key, label: color.name),
          ],
          selected: query.colorKey == null ? {} : {query.colorKey!},
          onChanged: (selected) => controller.setColorFilter(
            selected.isEmpty ? null : selected.first,
          ),
        ),
      ],
      if (variants?.sizes.isNotEmpty ?? false) ...[
        const AppText(SalesUnitsKeys.filterSize),
        AppChipSelect<int>(
          multiple: false,
          options: [
            for (final size in variants!.sizes)
              AppChipOption(value: size.id, label: size.name),
          ],
          selected: query.sizeId == null ? {} : {query.sizeId!},
          onChanged: (selected) => controller.setSizeFilter(
            selected.isEmpty ? null : selected.first,
          ),
        ),
      ],
      const AppText(SalesUnitsKeys.filterStatus),
      AppChipSelect<SalesUnitsStatusFilter>(
        multiple: false,
        options: [
          AppChipOption(
            value: SalesUnitsStatusFilter.active,
            label: SalesUnitsKeys.statusActive.tr(context: context),
          ),
          AppChipOption(
            value: SalesUnitsStatusFilter.inactive,
            label: SalesUnitsKeys.statusInactive.tr(context: context),
          ),
        ],
        selected: query.status == SalesUnitsStatusFilter.all
            ? {}
            : {query.status},
        onChanged: (selected) => controller.setStatusFilter(
          selected.isEmpty ? SalesUnitsStatusFilter.all : selected.first,
        ),
      ),
    ];
    switch (controller.state.activeTab) {
      case SalesUnitsTab.variants:
        controls.addAll([
          const AppText(SalesUnitsKeys.filterRecordState),
          AppChipSelect<SalesUnitsVariantRecordFilter>(
            multiple: false,
            options: [
              AppChipOption(
                value: SalesUnitsVariantRecordFilter.draft,
                label: SalesUnitsKeys.recordDraft.tr(context: context),
              ),
              AppChipOption(
                value: SalesUnitsVariantRecordFilter.saved,
                label: SalesUnitsKeys.recordSaved.tr(context: context),
              ),
            ],
            selected: query.variantRecord == SalesUnitsVariantRecordFilter.all
                ? {}
                : {query.variantRecord},
            onChanged: (selected) => controller.setVariantRecordFilter(
              selected.isEmpty
                  ? SalesUnitsVariantRecordFilter.all
                  : selected.first,
            ),
          ),
          AppChipSelect<bool>(
            multiple: false,
            options: [
              AppChipOption(
                value: true,
                label: SalesUnitsKeys.filterBrokenRef.tr(context: context),
              ),
            ],
            selected: query.brokenReferenceOnly ? {true} : {},
            onChanged: (selected) =>
                controller.setBrokenReferenceOnly(selected.contains(true)),
          ),
        ]);
      case SalesUnitsTab.price:
        controls.addAll([
          const AppText(SalesUnitsKeys.filterPriceSource),
          AppChipSelect<SalesUnitsPriceSourceFilter>(
            multiple: false,
            options: [
              AppChipOption(
                value: SalesUnitsPriceSourceFilter.manual,
                label: SalesUnitsKeys.sourceManual.tr(context: context),
              ),
              AppChipOption(
                value: SalesUnitsPriceSourceFilter.rule,
                label: SalesUnitsKeys.sourceRule.tr(context: context),
              ),
            ],
            selected: query.priceSource == SalesUnitsPriceSourceFilter.all
                ? {}
                : {query.priceSource},
            onChanged: (selected) => controller.setPriceSourceFilter(
              selected.isEmpty
                  ? SalesUnitsPriceSourceFilter.all
                  : selected.first,
            ),
          ),
          const AppText(SalesUnitsKeys.filterMissingPrice),
          AppChipSelect<SalesUnitsPriceIssueFilter>(
            multiple: false,
            options: [
              AppChipOption(
                value: SalesUnitsPriceIssueFilter.missingPrice,
                label: SalesUnitsKeys.filterMissingPrice.tr(context: context),
              ),
              if (canViewCosts) ...[
                AppChipOption(
                  value: SalesUnitsPriceIssueFilter.belowCost,
                  label: SalesUnitsKeys.filterBelowCost.tr(context: context),
                ),
                AppChipOption(
                  value: SalesUnitsPriceIssueFilter.missingCost,
                  label: SalesUnitsKeys.filterMissingCost.tr(context: context),
                ),
              ],
              AppChipOption(
                value: SalesUnitsPriceIssueFilter.noRate,
                label: SalesUnitsKeys.filterNoRate.tr(context: context),
              ),
            ],
            selected: query.priceIssue == SalesUnitsPriceIssueFilter.all
                ? {}
                : {query.priceIssue},
            onChanged: (selected) => controller.setPriceIssueFilter(
              selected.isEmpty
                  ? SalesUnitsPriceIssueFilter.all
                  : selected.first,
            ),
          ),
        ]);
      case SalesUnitsTab.barcode:
        controls.addAll([
          const AppText(SalesUnitsKeys.filterNoBarcode),
          AppChipSelect<SalesUnitsBarcodePresenceFilter>(
            multiple: false,
            options: [
              AppChipOption(
                value: SalesUnitsBarcodePresenceFilter.missingOnly,
                label: SalesUnitsKeys.filterNoBarcode.tr(context: context),
              ),
            ],
            selected: query.barcodePresence ==
                    SalesUnitsBarcodePresenceFilter.missingOnly
                ? {query.barcodePresence}
                : {},
            onChanged: (selected) => controller.setBarcodePresenceFilter(
              selected.isEmpty
                  ? SalesUnitsBarcodePresenceFilter.all
                  : selected.first,
            ),
          ),
          const AppText(SalesUnitsKeys.filterBarcodeSource),
          AppChipSelect<SalesUnitsBarcodeSourceFilter>(
            multiple: false,
            options: [
              AppChipOption(
                value: SalesUnitsBarcodeSourceFilter.factory,
                label: SalesUnitsKeys.sourceFactory.tr(context: context),
              ),
              AppChipOption(
                value: SalesUnitsBarcodeSourceFilter.internal,
                label: SalesUnitsKeys.sourceInternal.tr(context: context),
              ),
            ],
            selected: query.barcodeSource == SalesUnitsBarcodeSourceFilter.all
                ? {}
                : {query.barcodeSource},
            onChanged: (selected) => controller.setBarcodeSourceFilter(
              selected.isEmpty
                  ? SalesUnitsBarcodeSourceFilter.all
                  : selected.first,
            ),
          ),
        ]);
      case SalesUnitsTab.quantity:
        controls.add(
          AppChipSelect<SalesUnitsQuantityFilter>(
            multiple: false,
            options: [
              AppChipOption(
                value: SalesUnitsQuantityFilter.outOfStock,
                label: SalesUnitsKeys.filterOutOfStock.tr(context: context),
              ),
              AppChipOption(
                value: SalesUnitsQuantityFilter.inStock,
                label: SalesUnitsKeys.filterInStock.tr(context: context),
              ),
            ],
            selected: query.quantity == SalesUnitsQuantityFilter.all
                ? {}
                : {query.quantity},
            onChanged: (selected) => controller.setQuantityFilter(
              selected.isEmpty
                  ? SalesUnitsQuantityFilter.all
                  : selected.first,
            ),
          ),
        );
      case SalesUnitsTab.summary:
        break;
    }
    return Wrap(
      spacing: context.ui.spacing.sm,
      runSpacing: context.ui.spacing.sm,
      children: controls,
    );
  }

  List<FilterBarFilter> _activeFilters(
    BuildContext context,
    SalesUnitsViewController controller,
  ) {
    final query = controller.state.query;
    return [
      if (query.search.trim().isNotEmpty)
        FilterBarFilter(
          id: FilterBar.searchFilterId,
          label: SalesUnitsKeys.searchHint,
          value: query.search,
          onRemove: () => controller.setSearch(''),
        ),
      if (query.colorKey != null)
        FilterBarFilter(
          id: 'color',
          label: SalesUnitsKeys.filterColor,
          value: query.colorKey!,
          onRemove: () => controller.setColorFilter(null),
        ),
      if (query.sizeId != null)
        FilterBarFilter(
          id: 'size',
          label: SalesUnitsKeys.filterSize,
          value: query.sizeId.toString(),
          onRemove: () => controller.setSizeFilter(null),
        ),
      if (query.status != SalesUnitsStatusFilter.all)
        FilterBarFilter(
          id: 'status',
          label: SalesUnitsKeys.filterStatus,
          value: query.status == SalesUnitsStatusFilter.active
              ? SalesUnitsKeys.statusActive.tr(context: context)
              : SalesUnitsKeys.statusInactive.tr(context: context),
          onRemove: () =>
              controller.setStatusFilter(SalesUnitsStatusFilter.all),
        ),
    ];
  }

  List<FilterBarSortOption> _sortOptions(
    SalesUnitsTab tab,
    bool canViewCosts,
  ) {
    final keys = SalesUnitsSortKeys.allowedFor(
      tab,
      canViewCosts: canViewCosts,
    );
    final labels = <String, AppKey>{
      SalesUnitsSortKeys.color: SalesUnitsKeys.sortColor,
      SalesUnitsSortKeys.size: SalesUnitsKeys.sortSize,
      SalesUnitsSortKeys.sku: SalesUnitsKeys.sortSku,
      SalesUnitsSortKeys.status: SalesUnitsKeys.sortStatus,
      SalesUnitsSortKeys.draftsFirst: SalesUnitsKeys.sortDraftsFirst,
      SalesUnitsSortKeys.price: SalesUnitsKeys.sortPrice,
      SalesUnitsSortKeys.margin: SalesUnitsKeys.sortMargin,
      SalesUnitsSortKeys.cost: SalesUnitsKeys.sortCost,
      SalesUnitsSortKeys.missingFirst: SalesUnitsKeys.sortMissingFirst,
      SalesUnitsSortKeys.lowestFirst: SalesUnitsKeys.sortLowestFirst,
    };
    return [
      for (final key in keys)
        FilterBarSortOption(key: key, label: labels[key]!),
    ];
  }

  List<FilterBarSort> _defaultSorts(SalesUnitsTab tab) => switch (tab) {
    SalesUnitsTab.variants => const [
      FilterBarSort(SalesUnitsSortKeys.draftsFirst, true),
    ],
    SalesUnitsTab.barcode => const [
      FilterBarSort(SalesUnitsSortKeys.missingFirst, true),
    ],
    SalesUnitsTab.quantity => const [
      FilterBarSort(SalesUnitsSortKeys.lowestFirst, true),
    ],
    _ => const [],
  };
}
