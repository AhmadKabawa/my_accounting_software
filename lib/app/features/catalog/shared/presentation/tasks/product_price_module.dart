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
      buildPanel: (request, data) => ProductPricePanel(
        request: request,
        pricing: pricing,
        facts: facts,
        branchId: branch,
        lists: data as List<AllowedPriceList>,
      ),
      activityModule: 'price',
    ),
  );
}
