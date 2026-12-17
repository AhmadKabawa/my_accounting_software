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
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/actions/barcode_print_panel_body.dart';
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

SalesUnitsRowKey _barcodeRowKey(ProductBarcodeVariant variant) =>
    variant.tempId == null
        ? SavedSalesUnitsRowKey(variant.id)
        : DraftSalesUnitsRowKey(variant.tempId!);

void openBarcodeControlPanel({
  required ProductDetailsScope scope,
  required SalesUnitsViewController controller,
  required ProductBarcodesSection section,
  SalesUnitsAction? action,
}) {
  final variants = section.variants;
  final visibleRowKeys =
      scope.salesUnitsTableController?.visibleRowKeysFor(SalesUnitsTab.barcode) ??
      const <String>{};
  scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.bulkEdit;
  var confirmClose = false;
  scope.desktopSidePanel.value = (context) => StatefulBuilder(
    builder: (context, setPanelState) {
      void closePanel() {
        scope.desktopSidePanel.value = null;
        if (ModalRoute.of(context) is PopupRoute) Navigator.of(context).pop();
      }

      return AppDetailsPanel(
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
              initialAction: action,
              items: [
        for (final variant in variants)
          SalesUnitsPanelItem(
            row: SalesUnitsSelectionRow(
              key: _barcodeRowKey(variant),
              colorKey: variant.productColorId == null ? null : 'id:${variant.productColorId}',
              sizeId: variant.sizeId,
            ),
            label: [variant.colorName, variant.sizeName].nonNulls.join(' · '),
            color: variant.colorName,
            size: variant.sizeName,
            isVisible: visibleRowKeys.contains(_barcodeRowKey(variant).value),
            isMissing: !section.hasActivePrimary(variant.id),
          ),
      ],
      tasks: [
        SalesUnitsPanelTask(
          action: SalesUnitsAction.generateBarcode,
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
          labelKey: BarcodePrintKeys.printLabels,
          body: (plan) => BarcodePrintPanelBody(
            section: section,
            variantIds: [
              for (final target in plan.targets)
                if (target.key is SavedSalesUnitsRowKey)
                  (target.key as SavedSalesUnitsRowKey).id,
            ],
          ),
        ),
        SalesUnitsPanelTask(
          action: SalesUnitsAction.factoryBarcode,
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

class _GenerateInternalBody extends StatefulWidget {
  const _GenerateInternalBody({required this.section, required this.variantIds});
  final ProductBarcodesSection section;
  final List<int> variantIds;

  @override
  State<_GenerateInternalBody> createState() => _GenerateInternalBodyState();
}

class _GenerateInternalBodyState extends State<_GenerateInternalBody> {
  int? _requested;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppText.raw('${widget.variantIds.length}'),
      const AppText(SalesUnitsKeys.draftSaveNotice),
      AppButton(
        SalesUnitsKeys.generateInternalBarcode,
        onPressed: widget.variantIds.isEmpty
            ? null
            : () {
                var count = 0;
                for (final id in widget.variantIds) {
                  if (widget.section.useInternalAsPrimary(id)) count++;
                }
                setState(() => _requested = count);
              },
      ),
      if (_requested != null) AppText.raw('$_requested'),
    ],
  );
}

class _FactoryBarcodeBody extends StatefulWidget {
  const _FactoryBarcodeBody({required this.section, required this.targets});
  final ProductBarcodesSection section;
  final List<SalesUnitsSelectionRow> targets;

  @override
  State<_FactoryBarcodeBody> createState() => _FactoryBarcodeBodyState();
}

class _FactoryBarcodeBodyState extends State<_FactoryBarcodeBody> {
  final _barcode = TextEditingController();
  final Set<SalesUnitsRowKey> _handled = {};
  bool _busy = false;
  bool _reviewing = false;
  bool? _lastResult;

  SalesUnitsSelectionRow? get _next =>
      nextSalesUnitsTarget(widget.targets, _handled);

  void _apply() async {
    final target = _next;
    final barcode = BarcodeFormat.normalize(_barcode.text);
    if (target == null || barcode.isEmpty || _busy) return;
    if (target.key is! SavedSalesUnitsRowKey) return;
    setState(() => _busy = true);
    final result = await widget.section.addFactoryBarcodeWithPreflight(
      variantId: (target.key as SavedSalesUnitsRowKey).id,
      barcode: barcode,
      barcodeType: BarcodeFormat.detectType(barcode),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _lastResult = result;
      if (result) {
        _handled.add(target.key);
        _barcode.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final target = _next;
    if (_reviewing) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(ProductBarcodesKeys.addFactoryBarcodeDescription),
          AppText.raw(target?.key.value ?? ''),
          AppText.raw(_barcode.text.trim()),
          Wrap(
            spacing: context.ui.spacing.sm,
            children: [
              AppButton(
                CommonKeys.confirm,
                isLoading: _busy,
                onPressed: _busy || target == null ? null : _apply,
              ),
              AppButton(
                CommonKeys.cancel,
                variant: AppButtonVariant.outlined,
                onPressed: _busy ? null : () => setState(() => _reviewing = false),
              ),
            ],
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText.raw(target == null ? '0' : target.key.value),
        AppTextField(
          controller: _barcode,
          labelKey: SalesUnitsKeys.barcodeColumn,
          onChanged: (_) => setState(() => _lastResult = null),
          onSubmitted: () => setState(() => _reviewing = true),
        ),
        if (_lastResult == false)
          const AppText(SalesUnitsKeys.bulkSkipOperationFailed),
        const AppText(SalesUnitsKeys.draftSaveNotice),
        AppButton(
          ProductBarcodesKeys.addFactoryBarcode,
          onPressed: target == null || _barcode.text.trim().isEmpty
              ? null
              : () => setState(() => _reviewing = true),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _barcode.dispose();
    super.dispose();
  }
}
