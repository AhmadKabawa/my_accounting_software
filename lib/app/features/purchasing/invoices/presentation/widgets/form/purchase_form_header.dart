import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:flutter/material.dart';

import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_row.dart';
import '../../../domain/purchase_invoice_access.dart';
import '../../../domain/purchase_invoice_reference_data.dart';
import '../../../domain/purchase_invoice_reference_repository.dart';
import '../../cubit/purchase_invoice_form_cubit.dart';
import '../../cubit/purchase_invoice_form_state.dart';
import '../../localization/purchase_entry_keys.dart';
import '../../localization/purchasing_invoice_keys.dart';
import 'purchase_remote_picker.dart';
import 'purchase_rate_mode.dart';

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
  late final _rate = TextEditingController(
    text: widget.state.form.exchangeRate,
  );
  late final _rateReason = TextEditingController(
    text: widget.state.form.exchangeRateReason,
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
  void didUpdateWidget(PurchaseFormHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The cubit refreshes the quote and clears its reason; other fields belong to the user.
    final rate = widget.state.form.exchangeRate;
    if (rate != oldWidget.state.form.exchangeRate && rate != _rate.text) {
      _rate.text = rate;
    }
    final reason = widget.state.form.exchangeRateReason;
    if (reason != oldWidget.state.form.exchangeRateReason &&
        reason != _rateReason.text) {
      _rateReason.text = reason;
    }
  }

  @override
  void dispose() {
    for (final controller in [_number, _rate, _rateReason, _discount, _notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final form = widget.state.form;
    final cubit = widget.cubit;
    final enabled = !widget.state.saving && !widget.state.blocked;
    final canManualFx = PurchaseInvoiceAccess.can(
      widget.access,
      PurchaseInvoiceAccess.manualFxPermission,
    );
    final quote = widget.state.fxQuote;
    final enteredRate = Decimal.tryParse(form.exchangeRate.trim());
    final manualOverride = quote != null &&
        enteredRate != null &&
        enteredRate != quote.rate ||
        quote == null && form.exchangeRateReason.trim().isNotEmpty;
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
          FormFieldRow(
            children: [
              PurchaseRemotePicker(
                labelKey: PurchasingInvoiceKeys.currency,
                // Line costs are typed in this currency.
                enabled: enabled,
                selectedId: form.currency?.id,
                selectedName: form.currency?.code,
                load: (search, page, _) =>
                    widget.references.currencies(search: search, page: page),
                idOf: (item) => item.id,
                nameOf: (item) => item.code,
                onSelected: _selectCurrency,
              ),
              AppTextField(
                controller: _rate,
                labelKey: PurchasingInvoiceKeys.exchangeRate,
                enabled:
                    enabled &&
                    canManualFx &&
                    widget.state.manualRate &&
                    !widget.state.fxLoading &&
                    quote != null &&
                    form.currency?.id != widget.state.baseCurrency?.id,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (value) =>
                    cubit.change((f) => f.copyWith(exchangeRate: value)),
              ),
              AppTextField(
                controller: _discount,
                labelKey: PurchaseEntryKeys.invoiceDiscount,
                enabled: enabled,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (value) =>
                    cubit.change((f) => f.copyWith(discount: value)),
              ),
            ],
          ),
          if (canManualFx &&
              quote != null &&
              form.currency?.id != widget.state.baseCurrency?.id)
            PurchaseRateMode(state: widget.state, cubit: cubit),
          if (quote?.isStale == true)
            const AppText(PurchaseEntryKeys.rateIsStale),
          if (manualOverride &&
              !canManualFx &&
              form.exchangeRateReason.trim().isEmpty)
            const AppText(PurchaseEntryKeys.savedRateNeedsReview),
          if (canManualFx &&
              (manualOverride || form.exchangeRateReason.trim().isNotEmpty))
            AppTextField(
              controller: _rateReason,
              labelKey: PurchaseEntryKeys.exchangeRateReason,
              enabled: enabled && quote != null && !widget.state.fxLoading,
              maxLines: 2,
              onChanged: (value) => cubit.change(
                (f) => f.copyWith(exchangeRateReason: value),
              ),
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
