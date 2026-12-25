import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_side_panel_host.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/actions/pricing_price_cards_print_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_panel_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_selection_scope.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/price_target_fields.dart';

part 'pricing_control_panel_bodies.part.dart';
part 'pricing_control_panel_market_cost.part.dart';
part 'pricing_control_panel_host.part.dart';
part 'pricing_control_panel_price_tasks.part.dart';
part 'pricing_control_panel_target_list.part.dart';
part 'pricing_control_panel_accounting_cost.part.dart';

List<int> _savedIds(SalesUnitsActionPlan plan) => [
  for (final target in plan.targets)
    if (target.key is SavedSalesUnitsRowKey)
      (target.key as SavedSalesUnitsRowKey).id,
];

void openPricingControlPanel({
  required ProductDetailsScope scope,
  required SalesUnitsViewController controller,
  required ProductPricingCubit cubit,
  required List<ProductVariantPricing> rows,
  required ProductPricingPriceList list,
  SalesUnitsAction? action,
  bool chooseTargetList = false,
  Set<SalesUnitsAction>? allowedActions,
}) {
  final visibleRowKeys =
      scope.salesUnitsTableController?.visibleRowKeysFor(SalesUnitsTab.price) ??
      const <String>{};
  scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.tasks;
  controller.panelAction = action;
  scope.desktopSidePanel.value = (context) => _PricingControlPanelHost(
    initialTargetListId: chooseTargetList ? null : list.id,
    builder: (context, selectedTargetListId, onTargetChanged) =>
        AppDetailsPanel(
          width: double.infinity,
          outline: true,
          flexibleBody: true,
          titleKey: SalesUnitsKeys.panelTitle,
          closeLabelKey: SalesUnitsKeys.panelClose,
          onClose: () {
            scope.desktopSidePanel.value = null;
          },
          child: SalesUnitsControlPanel(
            controller: controller,
            tab: SalesUnitsTab.price,
            initialAction: action,
            header: chooseTargetList
                ? _PriceListTargetPicker(
                    lists: cubit.state.priceLists,
                    selectedId: selectedTargetListId,
                    onChanged: onTargetChanged,
                  )
                : null,
            items: [
              for (final row in rows)
                SalesUnitsPanelItem(
                  row: SalesUnitsSelectionRow(
                    key: SavedSalesUnitsRowKey(row.variantId),
                    colorKey: row.colorName,
                  ),
                  label: [row.colorName, row.sizeName].nonNulls.join(' · '),
                  color: row.colorName,
                  size: row.sizeName,
                  isVisible: visibleRowKeys.contains(
                    SavedSalesUnitsRowKey(row.variantId).value,
                  ),
                  isMissing:
                      row.effectivePrice == null ||
                      row.effectivePrice!.trim().isEmpty,
                ),
            ],
            tasks:
                _priceTasks(context, scope, cubit, rows, selectedTargetListId)
                    .where(
                      (task) => allowedActions?.contains(task.action) ?? true,
                    )
                    .toList(growable: false),
          ),
        ),
  );
}
