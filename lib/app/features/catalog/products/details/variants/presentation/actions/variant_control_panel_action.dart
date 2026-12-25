import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubit/variants_section_state.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_actions.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_panel_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_selection_scope.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_side_panel_host.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_view_controller.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_labels_task.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/cubit/variants_section_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/variant_choice_field.dart';

part 'variant_control_panel_status_body.part.dart';
part 'variant_control_panel_add.part.dart';
part 'variant_control_panel_choice.part.dart';

void openVariantsControlPanel({
  required ProductDetailsScope scope,
  required SalesUnitsViewController controller,
  required VariantsSectionCubit cubit,
  SalesUnitsAction? action,
  SalesUnitsPanelMode mode = SalesUnitsPanelMode.tasks,
}) {
  final state = cubit.state;
  final visibleRowKeys =
      scope.salesUnitsTableController?.visibleRowKeysFor(
        SalesUnitsTab.variants,
      ) ??
      const <String>{};
  scope.desktopSidePanelMode.value = mode == SalesUnitsPanelMode.add
      ? SalesUnitsSidePanelMode.add
      : SalesUnitsSidePanelMode.tasks;
  controller.panelAction = action;
  if (mode == SalesUnitsPanelMode.add) {
    scope.desktopSidePanel.value = (_) => _AddVariantBody(
      cubit: cubit,
      onClose: () => scope.desktopSidePanel.value = null,
    );
    return;
  }
  var confirmClose = false;
  scope.desktopSidePanel.value = (context) => StatefulBuilder(
    builder: (context, setPanelState) {
      void closePanel() {
        scope.desktopSidePanel.value = null;
      }

      return AppDetailsPanel(
        width: double.infinity,
        outline: true,
        flexibleBody: true,
        titleKey: confirmClose
            ? SalesUnitsPanelKeys.unsavedPanelCloseTitle
            : SalesUnitsKeys.panelTitle,
        closeLabelKey: SalesUnitsKeys.panelClose,
        onClose: () {
          switch (salesUnitsPanelCloseIntent(
            hasUnsavedChanges: cubit.isDirty,
            confirmationVisible: confirmClose,
          )) {
            case SalesUnitsPanelCloseIntent.confirm:
              setPanelState(() => confirmClose = true);
              break;
            case SalesUnitsPanelCloseIntent.cancelConfirmation:
              setPanelState(() => confirmClose = false);
              break;
            case SalesUnitsPanelCloseIntent.close:
              closePanel();
              break;
          }
        },
        child: confirmClose
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppText(SalesUnitsPanelKeys.unsavedPanelCloseMessage),
                  const AppText(SalesUnitsKeys.draftSaveNotice),
                  AppButton(
                    SalesUnitsKeys.keepEditing,
                    onPressed: () => setPanelState(() => confirmClose = false),
                  ),
                  AppButton(
                    SalesUnitsPanelKeys.closePanelKeepDraft,
                    onPressed: closePanel,
                  ),
                ],
              )
            : SalesUnitsControlPanel(
                controller: controller,
                tab: SalesUnitsTab.variants,
                initialAction: action,
                items: [
                  for (final row in state.rows)
                    SalesUnitsPanelItem(
                      row: SalesUnitsSelectionRow(
                        key: SalesUnitsRowKey.tryParse(row.key)!,
                        colorKey: row.productColorId == null
                            ? row.productColorTempId
                            : 'id:${row.productColorId}',
                        sizeId: row.sizeId,
                        unitId: row.unitId,
                      ),
                      label: [
                        state.colors
                            .where(
                              (item) =>
                                  item.key ==
                                  (row.productColorId == null
                                      ? row.productColorTempId
                                      : 'id:${row.productColorId}'),
                            )
                            .firstOrNull
                            ?.name,
                        state.sizes
                            .where((item) => item.id == row.sizeId)
                            .firstOrNull
                            ?.name,
                      ].nonNulls.join(' · '),
                      color: state.colors
                          .where(
                            (item) =>
                                item.key ==
                                (row.productColorId == null
                                    ? row.productColorTempId
                                    : 'id:${row.productColorId}'),
                          )
                          .firstOrNull
                          ?.name,
                      size: state.sizes
                          .where((item) => item.id == row.sizeId)
                          .firstOrNull
                          ?.name,
                      isVisible: visibleRowKeys.contains(row.key),
                      isMissing:
                          row.productColorId == null &&
                              row.productColorTempId == null ||
                          row.sizeId == null,
                    ),
                ],
                tasks: [
                  SalesUnitsPanelTask(
                    action: SalesUnitsAction.color,
                    pinsExecution: true,
                    labelKey: SalesUnitsKeys.bulkSetColor,
                    body: (plan) => _VariantChoiceBody<String>(
                      options: [
                        for (final color in state.colors)
                          AppChipOption(value: color.key, label: color.name),
                      ],
                      onApply: plan.canRun
                          ? (value) => cubit.setColorRows({
                              for (final row in plan.targets) row.key.value,
                            }, value)
                          : null,
                    ),
                  ),
                  SalesUnitsPanelTask(
                    action: SalesUnitsAction.size,
                    pinsExecution: true,
                    labelKey: SalesUnitsKeys.bulkSetSize,
                    body: (plan) => _VariantChoiceBody<int>(
                      options: [
                        for (final size in state.sizes)
                          AppChipOption(value: size.id, label: size.name),
                      ],
                      onApply: plan.canRun
                          ? (value) => cubit.setSizeRows({
                              for (final row in plan.targets) row.key.value,
                            }, value)
                          : null,
                    ),
                  ),
                  SalesUnitsPanelTask(
                    action: SalesUnitsAction.unit,
                    pinsExecution: true,
                    labelKey: SalesUnitsKeys.bulkSetUnit,
                    body: (plan) => _VariantChoiceBody<int>(
                      options: [
                        for (final unit in state.units)
                          AppChipOption(value: unit.id, label: unit.name),
                      ],
                      onApply: plan.canRun
                          ? (value) => cubit.setUnitRows({
                              for (final row in plan.targets) row.key.value,
                            }, value)
                          : null,
                    ),
                  ),
                  SalesUnitsPanelTask(
                    action: SalesUnitsAction.status,
                    pinsExecution: true,
                    labelKey: SalesUnitsKeys.filterStatus,
                    body: (plan) => _VariantStatusBody(
                      count: plan.targets.length,
                      onActivate: plan.canRun
                          ? () => cubit.setActiveRows({
                              for (final row in plan.targets) row.key.value,
                            }, true)
                          : null,
                      onDeactivate: plan.canRun
                          ? () => cubit.setActiveRows({
                              for (final row in plan.targets) row.key.value,
                            }, false)
                          : null,
                    ),
                  ),
                  buildVariantLabelsTask(scope),
                ],
              ),
      );
    },
  );
}
