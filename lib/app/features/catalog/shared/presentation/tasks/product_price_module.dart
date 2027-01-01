import '../../domain/manual_prices.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_pricing_contracts.dart';
import '../../domain/allowed_price_list.dart';
import '../../domain/product_variant_facts_repository.dart';
import '../../domain/variant_scope.dart';
import 'product_module.dart';
import 'product_price_panel.dart';
import 'product_task_keys.dart';

void registerProductPriceModule(
  ProductModuleRegistry registry, {
  ManualPrices? prices,
  AccessCubit? access,
  required ProductPricingRepository pricing,
  required AllowedPriceListsRepository lists,
  required ProductVariantFactsRepository facts,
  required int? Function() branch,
}) {
  registry.register(
    ProductModule(
      id: 'price',
      readOnly: !AppConfig.workPanelPriceBatch,
      title: ProductTaskKeys.price,
      view: const Permission('pricing.manage'),
      act: const Permission('pricing.manage'),
      scopes: VariantScopeKind.values.toSet(),
      load: (_) async =>
          (await lists.load(branchId: branch())).map<Object?>((data) => data),
      buildPanel: (request, data) {
        Widget panel(AccessState? state) => ProductPricePanel(
          key: ValueKey(state), request: request, pricing: pricing, facts: facts,
          branchId: branch, lists: data as List<AllowedPriceList>,
          prices: prices, access: access,
        );
        if (access == null) return panel(null);
        return BlocBuilder<AccessCubit, AccessState>(
          bloc: access,
          builder: (_, state) => access.can(const Permission('pricing.manage'))
              ? panel(state) : const SizedBox.shrink(),
        );
      },
      activityModule: 'price',
    ),
  );
}
