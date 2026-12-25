import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_constraint.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';

import '../../../domain/purchase_invoice_access.dart';
import '../../../domain/purchase_invoice_reference_data.dart';
import '../../../domain/purchase_invoice_reference_repository.dart';
import '../../cubit/purchase_invoice_form_cubit.dart';
import '../../cubit/purchase_invoice_form_state.dart';
import '../../localization/purchase_entry_keys.dart';
import '../../localization/purchasing_invoice_keys.dart';
import 'purchase_remote_picker.dart';

import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_fx_rate/app_fx_rate_field.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/routing/exchange_rates_routes.dart';
import 'package:go_router/go_router.dart';

part 'purchase_exchange_section.dart';

/// Active receiving warehouses the user may use for one branch.
List<AccessWarehouse> purchaseWarehousesFor(
  AccessSnapshot access,
  int branchId,
) {
  final allowed = PurchaseInvoiceAccess.receivingWarehouseIds(access);
  return [
    for (final warehouse in access.warehouses)
      if (allowed.contains(warehouse.id) &&
          (warehouse.branchId == null || warehouse.branchId == branchId))
        warehouse,
  ];
}

class PurchaseFormHeader extends StatefulWidget {
  const PurchaseFormHeader({
    super.key,
    required this.state,
    required this.cubit,
    required this.references,
    required this.access,
  });

  final PurchaseInvoiceFormReady state;
  final PurchaseInvoiceFormCubit cubit;
  final PurchaseInvoiceReferenceRepository references;
  final AccessSnapshot access;

  @override
  State<PurchaseFormHeader> createState() => _PurchaseFormHeaderState();
}

class _PurchaseFormHeaderState extends State<PurchaseFormHeader> {
  late final _number = TextEditingController(
    text: widget.state.form.invoiceNumber,
  );
  late final _discount = TextEditingController(
    text: widget.state.form.discount,
  );
  late final _notes = TextEditingController(text: widget.state.form.notes);

  Future<void> _selectWarehouse(int? id) async {
    final cubit = widget.cubit;
    cubit.change((form) => form.copyWith(warehouseId: () => id));
    final lines = widget.state.form.lines;
    if (id == null || !lines.any((line) => line.warehouseId != id)) return;
    if (lines.map((line) => line.variantId).toSet().length != lines.length) {
      return;
    }
    final apply = await showConfirmDialog(
      context,
      titleKey: PurchaseEntryKeys.moveLinesTitle,
      messageKey: PurchaseEntryKeys.moveLinesMessage,
    );
    if (apply && !cubit.isClosed) {
      cubit.change((form) => form.moveToWarehouse(id));
    }
  }

  Future<void> _selectCurrency(PurchaseCurrencyOption currency) async {
    if (currency.id == widget.state.form.currency?.id) return;
    if (widget.state.form.lines.isNotEmpty &&
        !await showConfirmDialog(
          context,
          titleKey: PurchaseEntryKeys.changeCurrencyTitle,
          messageKey: PurchaseEntryKeys.changeCurrencyMessage,
          severity: ConfirmDialogSeverity.warning,
        )) {
      return;
    }
    if (!widget.cubit.isClosed) await widget.cubit.selectCurrency(currency);
  }

  @override
  void dispose() {
    for (final controller in [_number, _discount, _notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final form = widget.state.form;
    final cubit = widget.cubit;
    final enabled = !widget.state.saving && !widget.state.blocked;
    final branches = [
      for (final branch in widget.access.branches)
        if (PurchaseInvoiceAccess.canOperate(
          widget.access,
          branch.id,
          PurchaseInvoiceAccess.createPermission,
        ))
          branch,
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.md,
        children: [
          const AppText(
            PurchaseEntryKeys.headerSection,
            type: AppTextType.titleMedium,
          ),
          FormFieldRow(
            children: [
              PurchaseRemotePicker(
                labelKey: PurchasingInvoiceKeys.supplier,
                enabled: enabled,
                selectedId: form.supplierId,
                selectedName: form.supplierName,
                load: (search, page, _) =>
                    widget.references.suppliers(search: search, page: page),
                idOf: (item) => item.id,
                nameOf: (item) => item.name,
                onSelected: cubit.selectSupplier,
              ),
              AppTextField(
                controller: _number,
                labelKey: PurchasingInvoiceKeys.invoiceNumber,
                enabled: enabled,
                onChanged: (value) =>
                    cubit.change((f) => f.copyWith(invoiceNumber: value)),
              ),
            ],
          ),
          FormFieldRow(
            children: [
              AppDatePickerField(
                label: PurchasingInvoiceKeys.invoiceDate,
                value: form.invoiceDate,
                enabled: enabled,
                onChanged: (date) {
                  if (date != null) cubit.selectDate(date);
                },
              ),
              AppDatePickerField(
                label: PurchasingInvoiceKeys.dueDate,
                value: form.dueDate,
                firstDate: form.invoiceDate,
                enabled: enabled,
                clearable: true,
                onChanged: (date) =>
                    cubit.change((f) => f.copyWith(dueDate: () => date)),
              ),
            ],
          ),
          FormFieldRow(
            children: [
              CoreEntityPickerField<int>(
                label: PurchasingInvoiceKeys.branch.tr(context: context),
                enabled:
                    enabled && form.invoiceId == null && form.lines.isEmpty,
                clearable: false,
                selected: [form.branchId],
                options: [
                  for (final branch in branches)
                    AppEntityOption(value: branch.id, label: branch.name),
                ],
                onChanged: (ids) {
                  if (ids.isEmpty) return;
                  cubit.change(
                    (f) => f.copyWith(
                      branchId: ids.first,
                      warehouseId: () => null,
                    ),
                  );
                },
              ),
              CoreEntityPickerField<int>(
                label: PurchaseEntryKeys.receivingWarehouse.tr(
                  context: context,
                ),
                enabled: enabled,
                selected: [?form.warehouseId],
                options: [
                  for (final warehouse in purchaseWarehousesFor(
                    widget.access,
                    form.branchId,
                  ))
                    AppEntityOption(value: warehouse.id, label: warehouse.name),
                ],
                onChanged: (ids) => _selectWarehouse(ids.firstOrNull),
              ),
            ],
          ),
          _PurchaseExchangeSection(
            state: widget.state,
            cubit: cubit,
            access: widget.access,
            references: widget.references,
            onCurrency: _selectCurrency,
            discount: _discount,
          ),
          AppTextField(
            controller: _notes,
            labelKey: PurchaseEntryKeys.notes,
            enabled: enabled,
            maxLines: 2,
            onChanged: (value) => cubit.change((f) => f.copyWith(notes: value)),
          ),
        ],
      ),
    );
  }
}
