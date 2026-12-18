import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_shell_keys.dart';

SalesUnitsPanelTask buildVariantLabelsTask(ProductDetailsScope scope) {
  final factory = sl.isRegistered<ProductDetailsSalesUnitsLabelsTaskFactory>()
      ? sl<ProductDetailsSalesUnitsLabelsTaskFactory>()
      : null;
  return factory?.build(scope) ??
      SalesUnitsPanelTask(
        action: SalesUnitsAction.labels,
        labelKey: SalesUnitsShellKeys.primaryLabels,
        body: (_) =>
            AppButton(SalesUnitsShellKeys.primaryLabels, onPressed: null),
      );
}
