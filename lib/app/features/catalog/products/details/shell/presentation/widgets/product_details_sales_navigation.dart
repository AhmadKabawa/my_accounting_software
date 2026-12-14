import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_tabs/app_tabs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/sales_units_view_contracts.dart';

/// Five-tab navigation for the Sales Units workspace.
///
/// The tab content remains owned by the page composition; this widget only
/// maps the selected route to the shared view-state contract and emits the
/// destination when the user changes tabs.
class ProductDetailsSalesNavigation extends StatelessWidget {
  const ProductDetailsSalesNavigation({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final ProductDetailsLocation selected;
  final ValueChanged<ProductDetailsLocation> onSelected;

  static const _tabs = <SalesUnitsTab>[
    SalesUnitsTab.summary,
    SalesUnitsTab.variants,
    SalesUnitsTab.price,
    SalesUnitsTab.barcode,
    SalesUnitsTab.quantity,
  ];

  static const _locations = <ProductDetailsLocation>[
    ProductDetailsLocation(
      tab: ProductDetailsTab.variants,
      subTab: 'summary',
    ),
    ProductDetailsLocation(tab: ProductDetailsTab.variants),
    ProductDetailsLocation(tab: ProductDetailsTab.pricing),
    ProductDetailsLocation(
      tab: ProductDetailsTab.details,
      section: ProductDetailsSection.barcodes,
    ),
    ProductDetailsLocation(
      tab: ProductDetailsTab.variants,
      subTab: 'quantity',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final activeTab = SalesUnitsViewController.tabFromLocation(selected);
    final selectedIndex = _tabs.indexOf(activeTab);

    return AppTabs(
      selectedIndex: selectedIndex < 0 ? 1 : selectedIndex,
      onChanged: (index) => onSelected(_locations[index]),
      tabs: [
        for (final tab in _tabs)
          AppTab(
            label: switch (tab) {
              SalesUnitsTab.summary => SalesUnitsKeys.tabSummary,
              SalesUnitsTab.variants => SalesUnitsKeys.tabVariants,
              SalesUnitsTab.price => SalesUnitsKeys.tabPrice,
              SalesUnitsTab.barcode => SalesUnitsKeys.tabBarcode,
              SalesUnitsTab.quantity => SalesUnitsKeys.tabQuantity,
            },
            child: const SizedBox.shrink(),
          ),
      ],
    );
  }
}
