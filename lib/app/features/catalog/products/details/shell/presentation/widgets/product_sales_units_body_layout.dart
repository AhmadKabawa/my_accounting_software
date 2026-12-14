import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_entry_points.dart';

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
  Widget build(BuildContext context) {
    if (!context.ui.screen.isDesktop) return tabs;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: tabs),
        SizedBox(width: context.ui.spacing.lg),
        SizedBox(
          width: context.ui.size.width(
            AppComponentSize.detailsPanelWidth,
            mode: ResponsiveMode.adaptiveOnly,
          ),
          child: ValueListenableBuilder<WidgetBuilder?>(
            valueListenable: scope.desktopSidePanel,
            builder: (context, panelBuilder, _) => panelBuilder == null
                ? previewColumnBuilder(isDesktop: true)
                : panelBuilder(context),
          ),
        ),
      ],
    );
  }
}
