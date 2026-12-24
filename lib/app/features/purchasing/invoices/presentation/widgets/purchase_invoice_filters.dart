import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_list_query.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoices_list_cubit.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/purchase_invoice_values.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/widgets/purchase_supplier_filter_field.dart';

typedef PurchaseInvoiceFilterSlot = CrudSlotContext<
    PurchaseInvoice,
    PurchaseInvoiceListQuery,
    PurchaseInvoicesListCubit>;

List<Widget> purchaseInvoiceFilters(PurchaseInvoiceFilterSlot slot) {
  final context = slot.context;
  final query = slot.state.query;
  final cubit = slot.cubit;
  final branches =
      context.watch<AccessCubit>().state.snapshot?.viewableBranches ??
          const <AccessBranch>[];
  return [
    PurchaseSupplierFilterField(
      supplierId: query.supplierId,
      supplierName: query.supplierName,
      onChanged: (supplier) => cubit.setSupplier(
        supplier?.id,
        name: supplier?.name,
      ),
    ),
    SearchableDropdown<PurchaseInvoiceStatus>(
      labelKey: PurchasingInvoiceKeys.documentState,
      options: PurchaseInvoiceStatus.values,
      optionLabel: (status) => documentLabel(status).tr(context: context),
      value: query.documentStatus,
      onChanged: cubit.setDocumentStatus,
      mode: SearchableDropdownMode.panel,
      searchable: false,
    ),
    SearchableDropdown<PurchaseInvoicePaymentStatus>(
      labelKey: PurchasingInvoiceKeys.paymentState,
      options: PurchaseInvoicePaymentStatus.values,
      optionLabel: (status) => paymentLabel(status).tr(context: context),
      value: query.paymentStatus,
      onChanged: cubit.setPaymentStatus,
      mode: SearchableDropdownMode.panel,
      searchable: false,
    ),
    SearchableDropdown<AccessBranch>(
      labelKey: PurchasingInvoiceKeys.branch,
      options: branches,
      optionLabel: (branch) => branch.name,
      value: branches.where((branch) => branch.id == query.branchId)
          .firstOrNull,
      onChanged: (branch) => cubit.setBranch(branch?.id),
      mode: SearchableDropdownMode.panel,
    ),
    AppDatePickerField(
      label: PurchasingInvoiceKeys.dateFrom,
      value: query.dateFrom,
      lastDate: query.dateTo,
      clearable: true,
      onChanged: (date) => cubit.setDates(from: date, to: query.dateTo),
    ),
    AppDatePickerField(
      label: PurchasingInvoiceKeys.dateTo,
      value: query.dateTo,
      firstDate: query.dateFrom,
      clearable: true,
      onChanged: (date) => cubit.setDates(from: query.dateFrom, to: date),
    ),
  ];
}

List<FilterBarFilter> purchaseInvoiceActiveFilters(PurchaseInvoiceFilterSlot slot) {
  final context = slot.context;
  final query = slot.state.query;
  final cubit = slot.cubit;
  return [
    if (query.supplierId case final supplierId?)
      FilterBarFilter(
        id: 'supplier',
        label: PurchasingInvoiceKeys.supplier,
        value: query.supplierName ?? supplierId.toString(),
        onRemove: () => cubit.setSupplier(null),
      ),
    if (query.documentStatus case final status?)
      FilterBarFilter(
        id: 'doc_status',
        label: PurchasingInvoiceKeys.documentState,
        value: documentLabel(status).tr(context: context),
        onRemove: () => cubit.setDocumentStatus(null),
      ),
    if (query.paymentStatus case final status?)
      FilterBarFilter(
        id: 'payment_status',
        label: PurchasingInvoiceKeys.paymentState,
        value: paymentLabel(status).tr(context: context),
        onRemove: () => cubit.setPaymentStatus(null),
      ),
    if (query.branchId case final id?)
      FilterBarFilter(
        id: 'branch',
        label: PurchasingInvoiceKeys.branch,
        value: context.watch<AccessCubit>().state.snapshot?.viewableBranches
                .where((branch) => branch.id == id).firstOrNull?.name ??
            id.toString(),
        onRemove: () => cubit.setBranch(null),
      ),
    if (query.dateFrom case final date?)
      FilterBarFilter(
        id: 'date_from',
        label: PurchasingInvoiceKeys.dateFrom,
        value: DateOnly.format(context, date),
        onRemove: () => cubit.setDates(to: query.dateTo),
      ),
    if (query.dateTo case final date?)
      FilterBarFilter(
        id: 'date_to',
        label: PurchasingInvoiceKeys.dateTo,
        value: DateOnly.format(context, date),
        onRemove: () => cubit.setDates(from: query.dateFrom),
      ),
  ];
}
