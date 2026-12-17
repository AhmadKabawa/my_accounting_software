import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_variant_pricing.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_selection_scope.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';

void openPricingControlPanel({
  required ProductDetailsScope scope,
  required SalesUnitsViewController controller,
  required ProductPricingCubit cubit,
  required List<ProductVariantPricing> rows,
  required ProductPricingPriceList list,
  SalesUnitsAction? action,
}) {
  scope.desktopSidePanel.value = (context) => AppDetailsPanel(
    titleKey: SalesUnitsKeys.panelTitle,
    closeLabelKey: SalesUnitsKeys.panelClose,
    onClose: () {
      scope.desktopSidePanel.value = null;
      // Below desktop the panel is a modal sheet.
      if (ModalRoute.of(context) is PopupRoute) Navigator.of(context).pop();
    },
    child: SalesUnitsControlPanel(
      controller: controller,
      initialAction: action,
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
          ),
      ],
      tasks: [
        SalesUnitsPanelTask(
          action: SalesUnitsAction.price,
          labelKey: SalesUnitsKeys.tabPrice,
          body: (plan) => _PriceBody(
            onApply: plan.canRun
                ? (amount) => cubit.setPrice(
                    [
                      for (final target in plan.targets)
                        (target.key as SavedSalesUnitsRowKey).id,
                    ],
                    amount,
                    currencyId: list.currencyId,
                    priceListId: list.id,
                  )
                : null,
          ),
        ),
      ],
    ),
  );
}

class _PriceBody extends StatefulWidget {
  const _PriceBody({required this.onApply});

  final Future<void> Function(String amount)? onApply;

  @override
  State<_PriceBody> createState() => _PriceBodyState();
}

class _PriceBodyState extends State<_PriceBody> {
  final _amount = TextEditingController();
  bool _busy = false;

  bool get _valid => (double.tryParse(_amount.text.trim()) ?? 0) > 0;

  Future<void> _apply() async {
    final apply = widget.onApply;
    if (apply == null || !_valid || _busy) return;
    setState(() => _busy = true);
    await apply(_amount.text.trim());
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppTextField(
        controller: _amount,
        labelKey: SalesUnitsKeys.panelAmount,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() {}),
        onSubmitted: _apply,
      ),
      AppButton(
        SalesUnitsKeys.panelRun,
        isLoading: _busy,
        onPressed: widget.onApply != null && _valid ? _apply : null,
      ),
    ],
  );

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }
}
