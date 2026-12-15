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
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_composer_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';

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

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductPricingCubit>();
    final rows = state.variants.where(_matches).toList();
    final selectedList = state.selectedPriceList ?? state.priceLists.firstOrNull;
    final displayedLists = _showAllLists
        ? state.priceLists
        : selectedList == null
            ? const <ProductPricingPriceList>[]
            : [selectedList];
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
        AppDataView<ProductVariantPricing>(
          columns: _columns(context, displayedLists),
          rows: rows,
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
