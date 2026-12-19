import '../../../shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_shell_keys.dart';

class ProductPricingSalesUnitsLabelsTaskFactory
    implements ProductDetailsSalesUnitsLabelsTaskFactory {
  const ProductPricingSalesUnitsLabelsTaskFactory();

  @override
  SalesUnitsPanelTask build(ProductDetailsScope scope) {
    return SalesUnitsPanelTask(
      action: SalesUnitsAction.labels,
      labelKey: SalesUnitsShellKeys.primaryLabels,
      body: (plan) => AppButton(
        SalesUnitsShellKeys.primaryLabels,
        onPressed: plan.canRun
            ? () => scope.openPrint(
                plan.targets
                    .map((t) => t.key)
                    .whereType<SavedSalesUnitsRowKey>()
                    .map((k) => k.id),
              )
            : null,
      ),
    );
  }
}
