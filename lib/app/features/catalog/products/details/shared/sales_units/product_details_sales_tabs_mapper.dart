import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';

/// Maps legacy product-detail routes to the five unified Sales Units tabs.
abstract final class ProductDetailsSalesTabsMapper {
  static SalesUnitsTab tabFromLocation(ProductDetailsLocation location) {
    if (location.tab == ProductDetailsTab.pricing) {
      return SalesUnitsTab.price;
    }
    if (location.tab == ProductDetailsTab.details &&
        location.section == ProductDetailsSection.barcodes) {
      return SalesUnitsTab.barcode;
    }
    return switch (location.subTab) {
      'summary' => SalesUnitsTab.summary,
      'price' => SalesUnitsTab.price,
      'barcode' => SalesUnitsTab.barcode,
      'print' => SalesUnitsTab.print,
      'quantity' => SalesUnitsTab.quantity,
      _ => SalesUnitsTab.variants,
    };
  }

  static ProductDetailsLocation locationForTab(SalesUnitsTab tab) =>
      switch (tab) {
        SalesUnitsTab.summary => const ProductDetailsLocation(
          tab: ProductDetailsTab.variants,
          subTab: 'summary',
        ),
        SalesUnitsTab.variants => const ProductDetailsLocation(
          tab: ProductDetailsTab.variants,
        ),
        SalesUnitsTab.price => const ProductDetailsLocation(
          tab: ProductDetailsTab.pricing,
        ),
        SalesUnitsTab.barcode => const ProductDetailsLocation(
          tab: ProductDetailsTab.details,
          section: ProductDetailsSection.barcodes,
        ),
        SalesUnitsTab.print => const ProductDetailsLocation(
          tab: ProductDetailsTab.variants,
          subTab: 'print',
        ),
        SalesUnitsTab.quantity => const ProductDetailsLocation(
          tab: ProductDetailsTab.variants,
          subTab: 'quantity',
        ),
      };
}
