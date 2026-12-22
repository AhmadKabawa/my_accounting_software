import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/foundation/costs/accounting_cost_operations.dart';
import 'package:accounting_software/app/core/foundation/costs/cost_currency.dart';
import '../../domain/variant_scope.dart';
import 'product_module.dart';
import 'product_task_keys.dart';
import 'product_cost_panel.dart';

void registerProductCostModule(
  ProductModuleRegistry registry,
  AccountingCostOperations costs,
) {
  registry.register(
    ProductModule(
      id: 'cost',
      title: ProductTaskKeys.accountingCost,
      view: const Permission('costs.view'),
      act: const Permission('costs.manage'),
      scopes: VariantScopeKind.values.toSet(),
      load: (id) async =>
          (await costs.getActiveCurrencies()).map<Object?>((data) => data),
      buildPanel: (request, data) => ProductCostPanel(
        request: request,
        costs: costs,
        currencies: data as List<CostCurrency>,
      ),
      activityModule: 'cost',
    ),
  );
}
