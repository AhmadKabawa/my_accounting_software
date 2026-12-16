import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_composer_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_row.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_column_set.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_column_widths.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_identity_column.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_price_filters.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';

part 'product_pricing_overview_section_cells.part.dart';

/// One place to read every price list side by side.
class ProductPricingOverviewSection extends StatefulWidget {
  const ProductPricingOverviewSection({
    super.key,
    required this.state,
    required this.canManage,
    required this.canViewCosts,
    this.unified = false,
    this.barcodes,
    this.showLocalFilters = true,
    this.selectedIds,
    this.onSelectionChanged,
    this.rowActionsBuilder,
    this.tableController,
    this.salesUnitsQuery,
    this.pendingDraftRows = const [],
    this.colorNamesByKey = const {},
    this.sizeNamesById = const {},
  });

  final ProductPricingState state;
  final bool canManage;
  final bool canViewCosts;

  /// Sales-units board: the same table can show data, barcodes or quantity.
  final bool unified;

  /// Active barcodes by variant id; null while unknown.
  final Map<int, List<String>>? barcodes;

  /// False when a shared toolbar and page action already exist.
  final bool showLocalFilters;

  /// Owned by the shared toolbar when [showLocalFilters] is false; a null
  /// [onSelectionChanged] then hides the checkboxes.
  final Set<int>? selectedIds;
  final ValueChanged<Set<int>>? onSelectionChanged;
  final Widget Function(BuildContext context, ProductVariantPricing row)?
  rowActionsBuilder;
  final SalesUnitsTableController? tableController;
  final SalesUnitsQuery? salesUnitsQuery;
  final List<Map<String, Object?>> pendingDraftRows;
  final Map<String, String> colorNamesByKey;
  final Map<int, String> sizeNamesById;

  @override
  State<ProductPricingOverviewSection> createState() => _OverviewState();
}

class _OverviewState extends State<ProductPricingOverviewSection> {
  final _search = TextEditingController();
  String _filter = 'all';
  String _view = 'price';
  bool _showAllLists = false;

  ProductPricingState get state => widget.state;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  ProductVariantPricing? _priceIn(int listId, int variantId) =>
      state.pricesByPriceList[listId]
          ?.where((row) => row.variantId == variantId)
          .firstOrNull;

  bool _matches(ProductVariantPricing row) {
    final query = _search.text.trim().toLowerCase();
    final text = '${row.colorName ?? ''} ${row.sizeName ?? ''} ${row.sku}';
    if (!text.toLowerCase().contains(query)) return false;
    final prices = [
      for (final list in state.priceLists) _priceIn(list.id, row.variantId),
    ];
    return switch (_filter) {
      'missing' => prices.any((price) => price?.effectivePrice == null),
      'below' => prices.any(
        (price) => (num.tryParse(price?.profitMargin ?? '') ?? 0) < 0,
      ),
      _ => true,
    };
  }

  bool _draftMatchesSharedQuery(
    Map<String, Object?> row,
    SalesUnitsQuery? query,
  ) {
    if (query == null) return true;
    if (query.variantRecord == SalesUnitsVariantRecordFilter.saved) return false;
    final color = row['product_color_name']?.toString() ?? '';
    final size = row['size_name']?.toString() ?? '';
    final sku = row['sku']?.toString() ?? '';
    final variantName = row['variant_name']?.toString() ?? '';
    final search = query.search.trim().toLowerCase();
    if (search.isNotEmpty &&
        ![color, size, sku, variantName]
            .any((value) => value.toLowerCase().contains(search))) {
      return false;
    }
    final colorId = row['product_color_id']?.toString();
    final colorTempId = row['product_color_temp_id']?.toString();
    if (query.colorKey != null &&
        query.colorKey != 'id:$colorId' &&
        query.colorKey != 'draft:$colorTempId' &&
        query.colorKey != colorId &&
        query.colorKey != colorTempId) {
      return false;
    }
    final sizeId = row['size_id'];
    if (query.sizeId != null && sizeId?.toString() != query.sizeId.toString()) {
      return false;
    }
    if (query.brokenReferenceOnly && color.isNotEmpty && size.isNotEmpty) return false;
    final active = row['is_active'] != false;
    if (query.status == SalesUnitsStatusFilter.active && !active) return false;
    if (query.status == SalesUnitsStatusFilter.inactive && active) return false;
    if (query.priceSource != SalesUnitsPriceSourceFilter.all) return false;
    if (query.priceIssue != SalesUnitsPriceIssueFilter.all &&
        query.priceIssue != SalesUnitsPriceIssueFilter.missingPrice) {
      return false;
    }
    return true;
  }

  SalesUnitsColumnSet<SalesUnitsTableRow<Object>> _sharedColumnSet(
    BuildContext context,
    List<ProductPricingPriceList> displayedLists,
  ) {
    SalesUnitsColumn<SalesUnitsTableRow<Object>> textColumn({
      required String id,
      required AppKey titleKey,
      String? titleText,
      required Widget Function(BuildContext, SalesUnitsTableRow<Object>) builder,
      double width = SalesUnitsColumnWidths.standard,
      SalesUnitsControlState Function(SalesUnitsTableRow<Object>)? stateForRow,
    }) => SalesUnitsColumn(
      id: id,
      titleKey: titleKey,
      titleText: titleText,
      width: width,
      controlStateForRow: stateForRow ??
          (_) => const SalesUnitsControlState.enabled(),
      displayCellBuilder: builder,
    );

    return SalesUnitsColumnSet<SalesUnitsTableRow<Object>>(
      identityColumn: salesUnitsIdentityColumn<Object>(),
      columns: [
        if (_view == 'data')
          textColumn(
            id: 'status',
            titleKey: ProductPricingKeys.status,
            builder: (context, row) => AppText(
              row.isActive ? ProductPricingKeys.active : ProductPricingKeys.inactive,
            ),
          ),
        if (_view == 'barcode')
          textColumn(
            id: 'barcode',
            titleKey: ProductPricingKeys.viewBarcode,
            builder: (context, row) {
              final data = row.data;
              if (data is! ProductVariantPricing) return const AppText(ProductPricingKeys.noBarcode);
              final codes = widget.barcodes?[data.variantId];
              return _ltr(codes?.join('\\n') ?? ProductPricingKeys.notAvailable.tr(context: context));
            },
          ),
        if (_view == 'quantity')
          textColumn(
            id: 'quantity',
            titleKey: ProductPricingKeys.viewQuantity,
            builder: (context, row) => _ltr(
              row.quantity ?? ProductPricingKeys.notAvailable.tr(context: context),
            ),
            width: SalesUnitsColumnWidths.compact,
          ),
        if (_view == 'price')
          for (final list in displayedLists)
            textColumn(
              id: 'price-${list.id}',
              titleKey: ProductPricingKeys.price,
              titleText: '${list.name} (${list.currencyCode})',
              builder: (context, row) {
                final data = row.data;
                return data is ProductVariantPricing
                    ? _priceCell(context, list, data.variantId)
                    : _ltr(ProductPricingKeys.notAvailable.tr(context: context));
              },
              stateForRow: (row) => row.isDraft
                  ? const SalesUnitsControlState.disabled(
                      SalesUnitsKeys.bulkSkipDraftRequiresSave,
                    )
                  : const SalesUnitsControlState.enabled(),
            ),
        if (widget.canViewCosts && _view == 'price') ...[
          textColumn(
            id: 'averageCost',
            titleKey: ProductPricingKeys.averageCost,
            builder: (context, row) => _ltr(
              row.averageCost ?? ProductPricingKeys.notAvailable.tr(context: context),
            ),
            stateForRow: (row) => row.isDraft
                ? const SalesUnitsControlState.disabled(SalesUnitsKeys.bulkSkipDraftRequiresSave)
                : const SalesUnitsControlState.enabled(),
          ),
          textColumn(
            id: 'lastPurchaseCost',
            titleKey: ProductPricingKeys.lastPurchaseCost,
            builder: (context, row) => _ltr(
              row.lastPurchaseCost ?? ProductPricingKeys.notAvailable.tr(context: context),
            ),
            stateForRow: (row) => row.isDraft
                ? const SalesUnitsControlState.disabled(SalesUnitsKeys.bulkSkipDraftRequiresSave)
                : const SalesUnitsControlState.enabled(),
          ),
          textColumn(
            id: 'margin',
            titleKey: ProductPricingKeys.margin,
            builder: (context, row) {
              final data = row.data;
              if (data is! ProductVariantPricing) {
                return _ltr(ProductPricingKeys.marginUnavailable.tr(context: context));
              }
              final margin = ProductPricingFormatters.calculateMarginPercent(
                sellingPrice: data.effectivePrice,
                costInBaseCurrency: data.averageCost ?? data.lastPurchaseCost,
                priceIsBaseCurrency: state.showBaseCurrencyPrices ||
                    (state.selectedPriceList != null && state.baseCurrency != null &&
                        state.selectedPriceList!.currencyId == state.baseCurrency!.id),
                exchangeRate: state.exchangeRate,
                rateIsPriceToBase: state.exchangeRateIsPriceToBase,
              );
              return _ltr(
                margin == null
                    ? ProductPricingKeys.marginUnavailable.tr(context: context)
                    : ProductPricingFormatters.formatMargin(context, margin),
              );
            },
            stateForRow: (row) => row.isDraft
                ? const SalesUnitsControlState.disabled(SalesUnitsKeys.bulkSkipDraftRequiresSave)
                : const SalesUnitsControlState.enabled(),
          ),
        ],
        if (_view == 'price')
          textColumn(
            id: 'status',
            titleKey: ProductPricingKeys.status,
            builder: (context, row) => AppBadge(
              label: row.isActive ? ProductPricingKeys.active : ProductPricingKeys.inactive,
              tone: row.isActive ? AppBadgeTone.success : AppBadgeTone.neutral,
              size: AppBadgeSize.small,
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductPricingCubit>();
    final query = widget.salesUnitsQuery;
    final rows = widget.showLocalFilters
        ? state.variants.where(_matches).toList()
        : query == null
            ? state.variants
            : SalesUnitsPriceFilters.applyRows(
                state.variants,
                query: query,
                canViewCosts: widget.canViewCosts,
                colorNamesByKey: widget.colorNamesByKey,
                sizeNamesById: widget.sizeNamesById,
              );
    final visibleRows = query?.variantRecord == SalesUnitsVariantRecordFilter.draft
        ? <ProductVariantPricing>[]
        : rows.where((row) =>
            query?.brokenReferenceOnly != true ||
            row.colorName == null || row.sizeName == null).toList();
    final tableRows = <SalesUnitsTableRow<Object>>[
      for (final row in visibleRows)
        SalesUnitsTableRow<Object>(
          key: SavedSalesUnitsRowKey(row.variantId),
          data: row,
          isActive: row.isActive,
          identityLabel: [
            row.colorName ?? '',
            row.sizeName ?? '',
            row.sku,
          ].where((value) => value.isNotEmpty).join(' · '),
          colorName: row.colorName,
          sizeName: row.sizeName,
          sku: row.sku,
          price: row.effectivePrice,
          priceSource: row.priceSource,
          quantity: row.quantityOnHand,
          cost: row.averageCost ?? row.lastPurchaseCost,
          averageCost: row.averageCost,
          lastPurchaseCost: row.lastPurchaseCost,
          margin: row.profitMargin,
        ),
      for (final draft in widget.pendingDraftRows)
        if (_draftMatchesSharedQuery(draft, query))
          SalesUnitsTableRow<Object>(
            key: DraftSalesUnitsRowKey(draft['temp_id']?.toString() ?? draft['key']?.toString() ?? ''),
            data: draft,
            isActive: draft['is_active'] != false,
            identityLabel: [
              draft['product_color_name']?.toString() ?? '',
              draft['size_name']?.toString() ?? '',
              draft['sku']?.toString() ?? '',
            ].where((value) => value.isNotEmpty).join(' · '),
            colorName: draft['product_color_name']?.toString(),
            sizeName: draft['size_name']?.toString(),
            sku: draft['sku']?.toString(),
            variantName: draft['variant_name']?.toString(),
            isDefault: draft['is_default'] == true,
          ),
    ];
    final selectedList = state.selectedPriceList ?? state.priceLists.firstOrNull;
    final displayedLists = _showAllLists
        ? state.priceLists
        : selectedList == null
            ? const <ProductPricingPriceList>[]
            : [selectedList];
    final sharedColumnSet = _sharedColumnSet(context, displayedLists);
    final gap = SizedBox(height: context.ui.spacing.sm);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(
          ProductPricingKeys.overview,
          type: AppTextType.titleMedium,
        ),
        gap,
        if (_view == 'price' && state.priceLists.length > 1) ...[
          AppChipSelect<String>(
            multiple: false,
            options: [
              AppChipOption(
                value: 'selected',
                label: ProductPricingKeys.selectedListView.tr(context: context),
              ),
              AppChipOption(
                value: 'all',
                label: ProductPricingKeys.allListsView.tr(context: context),
              ),
            ],
            selected: {_showAllLists ? 'all' : 'selected'},
            onChanged: (values) => setState(() => _showAllLists = values.contains('all')),
          ),
          gap,
        ],
        if (widget.unified) ...[
          AppChipSelect<String>(
            multiple: false,
            options: [
              for (final (value, key) in const [
                ('price', ProductPricingKeys.price),
                ('data', ProductPricingKeys.viewData),
                ('barcode', ProductPricingKeys.viewBarcode),
                ('quantity', ProductPricingKeys.viewQuantity),
              ])
                AppChipOption(value: value, label: key.tr(context: context)),
            ],
            selected: {_view},
            onChanged: (values) => setState(() => _view = values.firstOrNull ?? _view),
          ),
          gap,
        ],
        if (widget.showLocalFilters && widget.canManage && _view == 'price') ...[
          AppButton(
            ProductPricingKeys.newPricing,
            onPressed: state.saving || state.variants.isEmpty
                ? null
                : () => showProductPricingComposer(context),
          ),
          gap,
        ],
        if (widget.showLocalFilters) ...[
        AppTextField(
          controller: _search,
          labelKey: ProductPricingKeys.searchVariants,
          onChanged: (_) => setState(() {}),
        ),
        gap,
        AppChipSelect<String>(
          multiple: false,
          options: [
            AppChipOption(value: 'all', label: ProductPricingKeys.filterAll.tr(context: context)),
            AppChipOption(value: 'missing', label: ProductPricingKeys.missingPriceTitle.tr(context: context)),
            if (widget.canViewCosts)
              AppChipOption(value: 'below', label: ProductPricingKeys.belowCostTitle.tr(context: context)),
          ],
          selected: {_filter},
          onChanged: (values) => setState(() => _filter = values.firstOrNull ?? 'all'),
        ),
        gap,
        ],
        if (state.failure != null) ...[
          InlineBanner(
            messageKey: state.failure!.messageKey,
            variant: InlineBannerVariant.error,
          ),
          gap,
        ],
        if (widget.tableController != null)
          SalesUnitsTable<SalesUnitsTableRow<Object>>(
              tab: SalesUnitsTab.price,
            columnSet: sharedColumnSet,
            rows: tableRows,
            rowKeyFor: (row) => row.key,
            controller: widget.tableController!,
            loading: state.loading,
            selectionEnabled: widget.onSelectionChanged != null,
            onSelectionChanged: widget.onSelectionChanged == null
                ? null
                : (ids) => widget.onSelectionChanged!(
                    ids
                        .map((id) => SalesUnitsRowKey.tryParse(id.toString()))
                        .whereType<SavedSalesUnitsRowKey>()
                        .map((key) => key.id)
                        .toSet(),
                  ),
            rowActionsBuilder: widget.rowActionsBuilder == null
                ? null
                : (context, row) {
                    final data = row.data;
                    if (data is! ProductVariantPricing) return const SizedBox.shrink();
                    return widget.rowActionsBuilder!(context, data);
                  },
          )
        else
          AppDataView<ProductVariantPricing>(
            columns: _columns(context, displayedLists),
            rows: visibleRows,
            rowId: (row) => row.variantId,
            loading: state.loading,
            selectedIds: (widget.selectedIds ?? state.selectedVariantIds)
                .map<Object>((id) => id)
                .toSet(),
            onSelectionChanged: !widget.showLocalFilters
                ? (widget.onSelectionChanged == null
                      ? null
                      : (ids) => widget.onSelectionChanged!(ids.cast<int>()))
                : widget.canManage || widget.unified
                ? (ids) => cubit.setSelectedVariantIds(ids.cast<int>())
                : null,
            rowActionsBuilder: widget.rowActionsBuilder,
            emptyState: const AppEmptyState(
              icon: AppIcons.products,
              titleKey: ProductPricingKeys.noVariants,
              descriptionKey: ProductPricingKeys.noVariantsDescription,
            ),
          ),
      ],
    );
  }

}
