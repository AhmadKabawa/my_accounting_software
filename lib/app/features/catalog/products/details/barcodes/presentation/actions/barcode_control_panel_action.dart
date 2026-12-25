import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/barcode_format.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcode_print_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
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

part 'barcode_control_panel_bodies.part.dart';

SalesUnitsRowKey _barcodeRowKey(ProductBarcodeVariant variant) =>
    variant.tempId == null
    ? SavedSalesUnitsRowKey(variant.id)
    : DraftSalesUnitsRowKey(variant.tempId!);

void openBarcodeControlPanel({
  required ProductDetailsScope scope,
  required SalesUnitsViewController controller,
  required ProductBarcodesSection section,
  SalesUnitsAction? action,
  bool canManage = true,
}) {
  final variants = section.variants;
  final visibleRowKeys =
      scope.salesUnitsTableController?.visibleRowKeysFor(
        SalesUnitsTab.barcode,
      ) ??
      const <String>{};
  scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.tasks;
  controller.panelAction = action;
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
            hasUnsavedChanges: section.isDirty,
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
                tab: SalesUnitsTab.barcode,
                initialAction: action,
                items: [
                  for (final variant in variants)
                    SalesUnitsPanelItem(
                      row: SalesUnitsSelectionRow(
                        key: _barcodeRowKey(variant),
                        colorKey: variant.productColorId == null
                            ? null
                            : 'id:${variant.productColorId}',
                        sizeId: variant.sizeId,
                      ),
                      label: [
                        variant.colorName,
                        variant.sizeName,
                      ].nonNulls.join(' · '),
                      color: variant.colorName,
                      size: variant.sizeName,
                      isVisible: visibleRowKeys.contains(
                        _barcodeRowKey(variant).value,
                      ),
                      isMissing: !section.hasActivePrimary(variant.id),
                    ),
                ],
                tasks: [
                  if (canManage)
                    SalesUnitsPanelTask(
                      action: SalesUnitsAction.generateBarcode,
                      pinsExecution: true,
                      labelKey: SalesUnitsKeys.generateInternalBarcode,
                      body: (plan) => _GenerateInternalBody(
                        section: section,
                        variantIds: [
                          for (final target in plan.targets)
                            if (target.key is SavedSalesUnitsRowKey)
                              (target.key as SavedSalesUnitsRowKey).id,
                        ],
                      ),
                    ),
                  SalesUnitsPanelTask(
                    action: SalesUnitsAction.labels,
                    pinsExecution: true,
                    labelKey: BarcodePrintKeys.printLabels,
                    body: (plan) => AppButton(
                      BarcodePrintKeys.printLabels,
                      onPressed: plan.canRun
                          ? () => scope.openPrint(
                              plan.targets
                                  .map((t) => t.key)
                                  .whereType<SavedSalesUnitsRowKey>()
                                  .map((k) => k.id),
                            )
                          : null,
                    ),
                  ),
                  if (canManage)
                    SalesUnitsPanelTask(
                      action: SalesUnitsAction.factoryBarcode,
                      pinsExecution: true,
                      labelKey: SalesUnitsKeys.scanFactoryBarcode,
                      body: (plan) => _FactoryBarcodeBody(
                        section: section,
                        targets: plan.targets,
                      ),
                    ),
                ],
              ),
      );
    },
  );
}
