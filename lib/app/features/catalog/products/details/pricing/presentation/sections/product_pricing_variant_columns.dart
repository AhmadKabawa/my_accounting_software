import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_variant_cells.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_list_price_cell.dart';

class ProductPricingVariantColumns {
  static List<DataTableColumn<ProductVariantPricing>> build(
    ProductPricingState state,
    ProductPricingVariantCells cells,
    Map<int, ProductRulePricing> rules,
    ProductPricingPriceList list, {
    required bool canViewCosts,
    bool showCostsOnly = false,
  }) => [
    DataTableColumn(
      labelKey: ProductPricingKeys.variants,
      priority: DataTableColumnPriority.primary,
      cellBuilder: (context, row) => cells.identity(context, row),
    ),
    if (!showCostsOnly) ...[
    for (final priceList in state.priceLists)
      DataTableColumn(
        labelKey: ProductPricingKeys.price,
        labelText: priceList.name,
        numeric: true,
        cellBuilder: (context, row) {
          final rows = state.pricesByPriceList[priceList.id] ?? const [];
          ProductVariantPricing? priceRow;
          for (final candidate in rows) {
            if (candidate.variantId == row.variantId) {
              priceRow = candidate;
              break;
            }
          }
          if (priceRow == null && priceList.id == list.id) {
            priceRow = row;
          }
          if (priceRow == null) {
            return const AppText(ProductPricingKeys.notAvailable);
          }
          return ProductPricingListPriceCell(
            state: state,
            row: priceRow,
            list: priceList,
          );
        },
      ),
    DataTableColumn(
      labelKey: ProductPricingKeys.rulePrice,
      cellBuilder: (context, row) => cells.rulePrice(
        context, rules[row.variantId], list, canViewCosts: canViewCosts,
      ),
    ),
    DataTableColumn(
      labelKey: ProductPricingKeys.ruleDifference,
      cellBuilder: (context, row) => cells.difference(
        context, row, rules[row.variantId], list,
      ),
    ),
    ],
    if (canViewCosts) ...[
      DataTableColumn(
        labelKey: ProductPricingKeys.averageCost,
        priority: DataTableColumnPriority.hiddenOnMobile,
        numeric: true,
        cellBuilder: (context, row) => cells.ltr(
          ProductPricingFormatters.formatLookupMoney(
            context, row.averageCost, state.baseCurrency,
          ),
        ),
      ),
      DataTableColumn(
        labelKey: ProductPricingKeys.lastPurchaseCost,
        priority: DataTableColumnPriority.hiddenOnMobile,
        numeric: true,
        cellBuilder: (context, row) => cells.ltr(
          ProductPricingFormatters.formatLookupMoney(
            context, row.lastPurchaseCost, state.baseCurrency,
          ),
        ),
      ),
      DataTableColumn(
        labelKey: ProductPricingKeys.margin,
        priority: DataTableColumnPriority.hiddenOnMobile,
        numeric: true,
        cellBuilder: (context, row) => cells.ltr(
          ProductPricingFormatters.formatMargin(context, row.profitMargin),
        ),
      ),
    ],
  ];
}
