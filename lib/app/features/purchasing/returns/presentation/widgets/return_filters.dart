import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_range_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/routing/purchase_invoices_routes.dart';
import 'package:flutter/material.dart';

import '../../domain/purchase_return.dart';
import '../localization/return_keys.dart';
import '../return_list_config.dart';
import 'return_values.dart';

List<Widget> returnFilters(ReturnSlot s) {
  final q = s.state.query;
  String label(ReturnKeys key) => key.tr(context: s.context);
  Widget picker<T>(
    ReturnKeys key,
    T? selected,
    List<AppEntityOption<T>> options,
    ValueChanged<T?> update,
  ) => CoreEntityPickerField<T>.fromSource(
    label: label(key),
    selected: [if (selected != null) selected],
    source: EntityPickerSource(
      options: options,
      unknownItemLabel: label(CommonKeys.noValue),
    ),
    onChanged: (v) => update(v.firstOrNull),
  );
  return [
    picker(ReturnKeys.status, q.status, [
      for (final status in ReturnStatus.values)
        AppEntityOption(
          value: status,
          label: label(returnStatusKey(status.code)),
        ),
    ], (v) => s.cubit.setQuery(q.change(status: (v,)))),
    PurchaseInvoicesRoutes.supplierFilter(
      supplierId: q.supplier,
      supplierName: q.supplier == null ? null : label(CommonKeys.noValue),
      onChanged: (id) => s.cubit.setQuery(q.change(supplier: (id,))),
    ),
    picker(ReturnKeys.branch, q.branch, [
      for (final branch in s.cubit.scope.branches)
        AppEntityOption(value: branch.id, label: branch.name),
    ], (v) => s.cubit.setQuery(q.change(branch: (v,)))),
    picker(
      ReturnKeys.settlement,
      q.settlement,
      [
        for (final method in ReturnSettlement.values)
          AppEntityOption(value: method, label: label(settlementLabel(method))),
      ],
      (v) => s.cubit.setQuery(q.change(settlement: (v,))),
    ),
    AppDateRangeField(
      label: ReturnKeys.date,
      value: q.start == null
          ? null
          : DateTimeRange(start: q.start!, end: q.end ?? q.start!),
      onChanged: (v) => s.cubit.setQuery(q.change(dates: (v?.start, v?.end))),
    ),
  ];
}

List<FilterBarFilter> returnChips(ReturnSlot s) {
  final q = s.state.query;
  String label(ReturnKeys key) => key.tr(context: s.context);
  return [
    if (q.status case final status?)
      FilterBarFilter(
        id: 'status',
        label: ReturnKeys.status,
        value: label(returnStatusKey(status.code)),
        onRemove: () => s.cubit.setQuery(q.change(status: (null,))),
      ),
    if (q.supplier case final supplier?)
      FilterBarFilter(
        id: 'supplier',
        label: ReturnKeys.supplier,
        value:
            s.state.result?.items
                .where((r) => r.supplierId == supplier)
                .firstOrNull
                ?.supplier ??
            label(CommonKeys.noValue),
        onRemove: () => s.cubit.setQuery(q.change(supplier: (null,))),
      ),
    if (q.branch case final branch?)
      FilterBarFilter(
        id: 'branch',
        label: ReturnKeys.branch,
        value:
            s.cubit.scope.branches
                .where((b) => b.id == branch)
                .firstOrNull
                ?.name ??
            label(CommonKeys.noValue),
        onRemove: () => s.cubit.setQuery(q.change(branch: (null,))),
      ),
    if (q.settlement case final method?)
      FilterBarFilter(
        id: 'settlement',
        label: ReturnKeys.settlement,
        value: label(settlementLabel(method)),
        onRemove: () => s.cubit.setQuery(q.change(settlement: (null,))),
      ),
    if (q.start case final start?)
      FilterBarFilter(
        id: 'date',
        label: ReturnKeys.date,
        value:
            '${start.toIso8601String().split('T').first} – ${(q.end ?? start).toIso8601String().split('T').first}',
        onRemove: () => s.cubit.setQuery(q.change(dates: (null, null))),
      ),
  ];
}
