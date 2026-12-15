import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_entry_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_side_panel_host.dart';

class ProductSalesUnitsBodyLayout extends StatelessWidget {
  const ProductSalesUnitsBodyLayout({
    super.key,
    required this.tabs,
    required this.scope,
    required this.previewColumnBuilder,
  });

  final Widget tabs;
  final ProductDetailsScope scope;
  final ProductPreviewColumnBuilder previewColumnBuilder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<WidgetBuilder?>(
        valueListenable: scope.desktopSidePanel,
        builder: (context, panelBuilder, _) => SalesUnitsSidePanelHost(
          content: tabs,
          mode: panelBuilder == null
              ? SalesUnitsSidePanelMode.preview
              : SalesUnitsSidePanelMode.rowEdit,
          previewSlot: Builder(
            builder: (context) => previewColumnBuilder(isDesktop: true),
          ),
          rowEditSlot: panelBuilder == null
              ? null
              : Builder(builder: panelBuilder),
        ),
      );

}
