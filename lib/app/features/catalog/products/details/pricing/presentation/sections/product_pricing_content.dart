import 'dart:async';

import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_variants_bulk_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/product_pricing_dialogs.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_collapsible/app_collapsible.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/actions/pricing_price_cards_print_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_header.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_status_banners.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_rules_management_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_summary.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_variant_row_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_overview_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_matrix_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/widgets/product_pricing_sales_units_split_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_price_filters.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_variant_labels.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_side_panel_host.dart';
import 'package:accounting_software/app/features/pricing/price_alerts/presentation/price_alerts_screen.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';

part 'product_pricing_content_sales_units.part.dart';
part 'product_pricing_content_sales_units_body.part.dart';

class ProductPricingContent extends StatefulWidget {
  const ProductPricingContent({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  State<ProductPricingContent> createState() => _ProductPricingContentState();
}

class _ProductPricingContentState extends State<ProductPricingContent> {
  @override
  void dispose() {
    widget.scope.setSalesUnitsPrimaryAction(SalesUnitsTab.price, null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final access = sl<AccessCubit>();
    final canManage =
        access.can(const Permission('pricing.manage')) && !widget.scope.readOnly;
    final canViewCatalog = access.can(const Permission('catalog.manage'));
    final canViewCosts = access.can(const Permission('costs.view'));
    final canManageCosts =
        access.can(const Permission('costs.manage')) && !widget.scope.readOnly;
    final controller = widget.scope.salesUnitsViewController;
    if (controller == null) {
      return AnimatedBuilder(
        animation: widget.scope.previewRevision,
        builder: (context, _) => BlocBuilder<ProductPricingCubit, ProductPricingState>(
        builder: (context, state) => _content(
          context,
          state,
          canManage,
          canViewCatalog,
          canViewCosts,
          canManageCosts,
          null,
        ),
      ),
      );
    }
    return AnimatedBuilder(
      animation: Listenable.merge([controller, widget.scope.previewRevision]),
      builder: (context, _) =>
          BlocBuilder<ProductPricingCubit, ProductPricingState>(
            builder: (context, state) => _content(
              context,
              state,
              canManage,
              canViewCatalog,
              canViewCosts,
              canManageCosts,
              controller.state.query,
            ),
          ),
    );
  }

}