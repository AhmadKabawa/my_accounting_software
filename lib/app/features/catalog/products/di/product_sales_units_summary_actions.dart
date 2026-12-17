import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_summary_calculator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/product_details_sales_tabs_mapper.dart';

class ProductSalesUnitsSummaryActions {
  const ProductSalesUnitsSummaryActions(this.scope);

  final ProductDetailsScope scope;

  void openPriceAlerts(PriceListSummaryRow row) => _open(
    SalesUnitsTab.price,
    (controller) {
      controller.clearFilters();
      controller.setPriceListFilter({row.priceList.id});
      controller.setPriceIssueFilter(SalesUnitsPriceIssueFilter.priceAlerts);
    },
  );

  void openMissingPrice(PriceListSummaryRow row) => _open(
    SalesUnitsTab.price,
    (controller) {
      controller.clearFilters();
      controller.setPriceListFilter({row.priceList.id});
      controller.setPriceIssueFilter(SalesUnitsPriceIssueFilter.missingPrice);
    },
  );

  void openNoRateForList(PriceListSummaryRow row) => _open(
    SalesUnitsTab.price,
    (controller) {
      controller.clearFilters();
      controller.setPriceListFilter({row.priceList.id});
      controller.setPriceIssueFilter(SalesUnitsPriceIssueFilter.noRate);
    },
  );

  void openBelowCostForList(PriceListSummaryRow row) => _open(
    SalesUnitsTab.price,
    (controller) {
      controller.clearFilters();
      controller.setPriceListFilter({row.priceList.id});
      controller.setPriceIssueFilter(SalesUnitsPriceIssueFilter.belowCost);
    },
  );

  void openMissingBarcode() => _open(
    SalesUnitsTab.barcode,
    (controller) {
      controller.clearFilters();
      controller.setBarcodePresenceFilter(
      SalesUnitsBarcodePresenceFilter.missingOnly,
      );
    },
  );

  void openMissingCost() => _open(
    SalesUnitsTab.price,
    (controller) {
      controller.clearFilters();
      controller.setPriceIssueFilter(SalesUnitsPriceIssueFilter.missingCost);
    },
  );

  void openInactive() => _open(
    SalesUnitsTab.variants,
    (controller) {
      controller.clearFilters();
      controller.setStatusFilter(SalesUnitsStatusFilter.inactive);
    },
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
