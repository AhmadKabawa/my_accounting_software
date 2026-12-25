import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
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
part 'product_pricing_overview_section_table.part.dart';
part 'product_pricing_overview_section_query.part.dart';
part 'product_pricing_overview_section_content.part.dart';

// Keep this host focused; table/content builders live in bounded part files for P-06.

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
    this.sharedSelectionEnabled,
    this.onPricePressed,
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
  final bool? sharedSelectionEnabled;
  final void Function(ProductVariantPricing row, ProductPricingPriceList list)?
  onPricePressed;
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

  ProductPricingState get state => widget.state;

  void _updateState(VoidCallback update) => setState(update);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  ProductVariantPricing? _priceIn(int listId, int variantId) => state
      .pricesByPriceList[listId]
      ?.where((row) => row.variantId == variantId)
      .firstOrNull;

  Money? _displayMoney(ProductVariantPricing row, int listCurrencyId) {
    if (row.priceSource.toUpperCase() == 'NO_RATE') return null;
    final original = row.fixedNonBase && row.originalCurrencyId != null;
    final text = original ? row.originalAmount : row.effectivePrice;
    if (text == null) return null;
    final amount = ProductPricingFormatters.tryDecimal(text);
    if (amount == null) return null;
    return Money(
      amount,
      original
          ? row.originalCurrencyId!
          : row.effectiveCurrencyId ?? listCurrencyId,
    );
  }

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
  Widget build(BuildContext context) => AppMoneyDisplayBatch(
    amounts: [
      for (final list in state.priceLists)
        for (final row
            in state.pricesByPriceList[list.id] ??
                const <ProductVariantPricing>[])
          ?_displayMoney(row, list.currencyId),
    ],
    kind: AppMoneyBatchKind.price,
    child: _buildContent(context),
  );
}
