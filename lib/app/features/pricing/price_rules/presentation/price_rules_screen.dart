import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/pricing/presentation/routing/pricing_routes.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'price_rule_editor_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rules_list_config.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

class PriceRulesScreen extends StatelessWidget {
  const PriceRulesScreen({super.key, this.editor});

  final PriceRuleRouteArgs? editor;
  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    builder: (context, state) {
      final access = context.read<AccessCubit>();
      if (!access.canAny([
        Permissions.pricing.manage,
        Permissions.costs.view,
      ])) {
        return const Scaffold(
          body: Center(child: AppText(PricingKeys.permissionRequired)),
        );
      }
      final request = editor;
      if (request == null) return CrudListScreen(config: priceRulesListConfig);
      final canManage = access.can(Permissions.pricing.manage);
      if (request.ruleId == null && !canManage) {
        return const Scaffold(
          body: Center(child: AppText(PricingKeys.permissionRequired)),
        );
      }
      return Scaffold(
        body: SafeArea(
          child: PricingRuleEditorLoader(
            repository: sl<PricingRepository>(),
            ruleId: request.ruleId,
            productId: request.productId,
            priceListId: request.priceListId,
            readOnly: !canManage,
            embedded: true,
          ),
        ),
      );
    },
  );
}
