import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/actions/pricing_price_cards_print_action.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit_provider.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_bulk_operation_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_selection_scope.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_shell_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variant_draft.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/sections/variant_matrix_unit_picker.dart';

/// Side-panel task surface for variant unit, status, and label operations.
class SalesUnitsVariantControlPanel extends StatelessWidget {
  const SalesUnitsVariantControlPanel({
    super.key,
    required this.scope,
    required this.variants,
  });

  final ProductDetailsScope scope;
  final VariantsSectionCubit variants;

  List<SalesUnitsPanelItem> _items(VariantsSectionState state) => [
    for (final row in state.rows)
      SalesUnitsPanelItem(
        row: SalesUnitsSelectionRow(
          key: SalesUnitsRowKey.tryParse(row.key)!,
          colorKey: row.productColorId != null
              ? 'id:${row.productColorId}'
              : row.productColorTempId == null
                  ? null
                  : 'draft:${row.productColorTempId}',
          sizeId: row.sizeId,
          unitId: row.unitId,
        ),
        label: row.variantName.isNotEmpty ? row.variantName : row.sku,
        color: state.colors
            .where((color) => color.key == (row.productColorId != null
                ? 'id:${row.productColorId}'
                : 'draft:${row.productColorTempId}'))
            .firstOrNull
            ?.name,
        size: state.sizes
            .where((size) => size.id == row.sizeId)
            .firstOrNull
            ?.name,
      ),
  ];

  @override
  Widget build(BuildContext context) => BlocBuilder<VariantsSectionCubit, VariantsSectionState>(
    bloc: variants,
    builder: (context, state) {
      final controller = scope.salesUnitsViewController;
      if (controller == null) {
        return const AppText(SalesUnitsKeys.viewStateUnavailable);
      }
      final pricingCubit = sl.isRegistered<ProductPricingCubit>()
          ? ProductPricingCubitProvider.obtain(scope)
          : null;
      final tasks = <SalesUnitsPanelTask>[
        SalesUnitsPanelTask(
          action: SalesUnitsAction.unit,
          labelKey: SalesUnitsKeys.bulkSetUnit,
          body: (plan) => _UnitTaskBody(
            variants: variants,
            state: state,
            plan: plan,
          ),
        ),
        SalesUnitsPanelTask(
          action: SalesUnitsAction.status,
          labelKey: SalesUnitsKeys.bulkActivate,
          body: (plan) => _StatusTaskBody(
            variants: variants,
            plan: plan,
          ),
        ),
        SalesUnitsPanelTask(
          action: SalesUnitsAction.labels,
          labelKey: ProductPricingKeys.priceCards,
          body: (plan) => _LabelsTaskBody(
            scope: scope,
            pricingCubit: pricingCubit,
            plan: plan,
          ),
        ),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            SalesUnitsShellKeys.addVariant,
            icon: AppIcons.add,
            onPressed: scope.readOnly
                ? null
                : () {
                    if (!variants.addSelectedVariant()) {
                      MessageViewWidgets.showMessage(
                        context,
                        messageKey: SalesUnitsKeys.addVariantFailed,
                        type: MessageType.error,
                      );
                    }
                  },
          ),
          SalesUnitsControlPanel(
            controller: controller,
            items: _items(state),
            tasks: tasks,
          ),
        ],
      );
    },
  );
}

class _UnitTaskBody extends StatefulWidget {
  const _UnitTaskBody({
    required this.variants,
    required this.state,
    required this.plan,
  });

  final VariantsSectionCubit variants;
  final VariantsSectionState state;
  final SalesUnitsActionPlan plan;

  @override
  State<_UnitTaskBody> createState() => _UnitTaskBodyState();
}

class _UnitTaskBodyState extends State<_UnitTaskBody> {
  int? _unitId;

  @override
  void initState() {
    super.initState();
    _unitId = widget.state.selectedUnitId;
  }

  @override
  void didUpdateWidget(covariant _UnitTaskBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.units != widget.state.units) {
      _unitId = widget.state.selectedUnitId;
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      VariantMatrixUnitPicker(
        units: widget.state.units,
        selectedUnitId: _unitId,
        enabled: widget.plan.canRun && widget.state.units.isNotEmpty,
        onChanged: (value) => setState(() => _unitId = value),
      ),
      AppButton(
        SalesUnitsKeys.bulkSetUnit,
        onPressed: !widget.plan.canRun || _unitId == null
            ? null
            : () {
                final result = widget.variants.setUnitRows(
                  widget.plan.targets.map((row) => row.key.value).toSet(),
                  _unitId!,
                );
                _showResult(context, result);
              },
      ),
    ],
  );
}

class _StatusTaskBody extends StatelessWidget {
  const _StatusTaskBody({required this.variants, required this.plan});

  final VariantsSectionCubit variants;
  final SalesUnitsActionPlan plan;

  Set<String> get _keys => plan.targets.map((row) => row.key.value).toSet();

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      AppButton(
        SalesUnitsKeys.bulkActivate,
        onPressed: !plan.canRun
            ? null
            : () => _showResult(context, variants.setActiveRows(_keys, true)),
      ),
      AppButton(
        SalesUnitsKeys.bulkDeactivate,
        variant: AppButtonVariant.danger,
        onPressed: !plan.canRun
            ? null
            : () async {
                final confirmed = await showConfirmDialog(
                  context,
                  titleKey: SalesUnitsKeys.confirmBulkDeactivateTitle,
                  messageKey: SalesUnitsKeys.confirmBulkDeactivateMessage,
                  messageArgs: {'count': plan.targets.length.toString()},
                  severity: ConfirmDialogSeverity.warning,
                  impactKeys: const [
                    SalesUnitsKeys.confirmBulkDeactivateImpact,
                  ],
                );
                if (!confirmed || !context.mounted) return;
                _showResult(context, variants.setActiveRows(_keys, false));
              },
      ),
    ],
  );
}

class _LabelsTaskBody extends StatelessWidget {
  const _LabelsTaskBody({
    required this.scope,
    required this.pricingCubit,
    required this.plan,
  });

  final ProductDetailsScope scope;
  final ProductPricingCubit? pricingCubit;
  final SalesUnitsActionPlan plan;

  @override
  Widget build(BuildContext context) {
    final available = pricingCubit != null &&
        PricingPriceCardsPrintAction.isSupported;
    return Tooltip(
      message: available
          ? ProductPricingKeys.priceCards.tr(context: context)
          : ProductPricingKeys.priceCardsUnsupported.tr(context: context),
      child: pricingCubit == null
          ? AppButton(ProductPricingKeys.priceCards, onPressed: null)
          : BlocProvider.value(
              value: pricingCubit!,
              child: Builder(
                builder: (buttonContext) => AppButton(
                  ProductPricingKeys.priceCards,
                  onPressed: !available || !plan.canRun
                      ? null
                      : () => PricingPriceCardsPrintAction.show(
                          buttonContext,
                          scope: scope,
                          state: pricingCubit!.state,
                        ),
                ),
              ),
            ),
    );
  }
}

void _showResult(BuildContext context, SalesUnitsBulkOperationResult result) {
  final reasons = result.skippedByReason.entries
      .map((entry) => '${entry.key.tr(context: context)}: ${entry.value}')
      .join('، ');
  MessageViewWidgets.showMessage(
    context,
    messageKey: SalesUnitsKeys.bulkOperationSummary,
    messageArgs: {
      'executed': result.executedCount.toString(),
      'skipped': result.skippedCount.toString(),
      'reasons': reasons,
    },
    type: result.skippedCount == 0 ? MessageType.success : MessageType.warning,
  );
}
