import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_side_panel_host.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/contracts/pricing/pricing_rule_target_actions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/pricing/presentation/routing/pricing_routes.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/pricing_rules_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/pricing_rules_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/pricing_rule_table_presentation.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_panel_keys.dart';

part 'product_pricing_rules_management_body.part.dart';
part 'product_pricing_rules_management_actions.part.dart';
part 'product_pricing_rule_link_panel.part.dart';

class ProductPricingRulesManagementSection extends StatelessWidget {
  const ProductPricingRulesManagementSection({
    super.key,
    required this.productId,
    required this.priceLists,
    required this.applicableRuleIds,
    required this.assignments,
    required this.canManage,
    this.scope,
    this.onRefresh,
  });

  final int productId;
  final List<ProductPricingPriceList> priceLists;
  final Set<int> applicableRuleIds;
  final List<ProductRuleAssignment> assignments;
  final bool canManage;
  final ProductDetailsScope? scope;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<PricingRulesCubit>()..load(productId: productId),
    child: _PricingRulesManagementBody(
      productId: productId,
      priceLists: priceLists,
      applicableRuleIds: applicableRuleIds,
      assignments: assignments,
      canManage: canManage,
      scope: scope,
      onRefresh: onRefresh,
    ),
  );
}

class _PricingRulesManagementBody extends StatefulWidget {
  const _PricingRulesManagementBody({
    required this.productId,
    required this.priceLists,
    required this.applicableRuleIds,
    required this.assignments,
    required this.canManage,
    this.scope,
    this.onRefresh,
  });

  final int productId;
  final List<ProductPricingPriceList> priceLists;
  final Set<int> applicableRuleIds;
  final List<ProductRuleAssignment> assignments;
  final bool canManage;
  final ProductDetailsScope? scope;
  final Future<void> Function()? onRefresh;

  @override
  State<_PricingRulesManagementBody> createState() =>
      _PricingRulesManagementBodyState();
}
