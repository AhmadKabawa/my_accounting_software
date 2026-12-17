import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/product_details_sales_tabs_mapper.dart';

class ProductSalesUnitsSummaryActions {
  const ProductSalesUnitsSummaryActions(this.scope);

  final ProductDetailsScope scope;

  void openPriceList(PriceListSummaryRow row) {
    _open(SalesUnitsTab.price, (controller) {
      controller.setPriceListFilter(row.priceList.id);
      if (row.missingCount > 0) {
        controller.setPriceIssueFilter(SalesUnitsPriceIssueFilter.missingPrice);
      } else if (row.noRateCount > 0) {
        controller.setPriceIssueFilter(SalesUnitsPriceIssueFilter.noRate);
      } else if (row.belowCostCount > 0) {
        controller.setPriceIssueFilter(SalesUnitsPriceIssueFilter.belowCost);
      }
    });
  }

  void openMissingPrice(PriceListSummaryRow row) => _open(
    SalesUnitsTab.price,
    (controller) {
      controller.setPriceListFilter(row.priceList.id);
      controller.setPriceIssueFilter(SalesUnitsPriceIssueFilter.missingPrice);
    },
  );

  void openNoRateForList(PriceListSummaryRow row) => _open(
    SalesUnitsTab.price,
    (controller) {
      controller.setPriceListFilter(row.priceList.id);
      controller.setPriceIssueFilter(SalesUnitsPriceIssueFilter.noRate);
    },
  );

  void openBelowCostForList(PriceListSummaryRow row) => _open(
    SalesUnitsTab.price,
    (controller) {
      controller.setPriceListFilter(row.priceList.id);
      controller.setPriceIssueFilter(SalesUnitsPriceIssueFilter.belowCost);
    },
  );

  void openMissingBarcode() => _open(
    SalesUnitsTab.barcode,
    (controller) => controller.setBarcodePresenceFilter(
      SalesUnitsBarcodePresenceFilter.missingOnly,
    ),
  );

  void openMissingCost() => _open(
    SalesUnitsTab.price,
    (controller) => controller.setPriceIssueFilter(
      SalesUnitsPriceIssueFilter.missingCost,
    ),
  );

  void openBelowCost() => _open(
    SalesUnitsTab.price,
    (controller) => controller.setPriceIssueFilter(
      SalesUnitsPriceIssueFilter.belowCost,
    ),
  );

  void openInactive() => _open(
    SalesUnitsTab.variants,
    (controller) => controller.setStatusFilter(
      SalesUnitsStatusFilter.inactive,
    ),
  );

  void _open(
    SalesUnitsTab tab,
    void Function(SalesUnitsViewController controller) updateFilter,
  ) {
    final controller = scope.salesUnitsViewController;
    if (controller != null) {
      updateFilter(controller);
      if (!controller.state.showFilters) controller.toggleFilters();
    }
    scope.navigateTo(ProductDetailsSalesTabsMapper.locationForTab(tab));
  }
}
