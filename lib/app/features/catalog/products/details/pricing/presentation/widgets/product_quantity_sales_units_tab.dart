import 'package:flutter/material.dart';

part 'product_quantity_sales_units_tab_content.part.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_view_mode.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/widgets/product_quantity_matrix_view.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_quantity_filters.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_table_row.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/columns/variants_barcode_quantity_column_sets.dart';

/// Read-only inventory quantity tab. It deliberately has no mutation surface.
class ProductQuantitySalesUnitsTab extends StatelessWidget {
  const ProductQuantitySalesUnitsTab({
    super.key,
    required this.controller,
    required this.state,
    required this.canViewInventory,
    required this.onRetry,
    this.tableController,
    this.pendingDraftRows = const [],
    this.colorNamesByKey = const {},
    this.sizeNamesById = const {},
    this.pendingNewVariantCount = 0,
  });

  final SalesUnitsViewController controller;
  final ProductPricingState state;
  final bool canViewInventory;
  final VoidCallback onRetry;
  final SalesUnitsTableController? tableController;
  final List<Map<String, Object?>> pendingDraftRows;
  final Map<String, String> colorNamesByKey;
  final Map<int, String> sizeNamesById;
  final int pendingNewVariantCount;


  @override
  Widget build(BuildContext context) => _buildContent(context);

}
