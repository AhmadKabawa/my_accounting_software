import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_range_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../domain/stock_transfer.dart';
import '../domain/transfer_query.dart';
import 'transfer_keys.dart';
import 'transfer_list_page.dart';

List<Widget> transferFilters(TransferSlot s) {
  final q = s.state.query;
  String label(TransferKeys key) => key.tr(context: s.context);
  Widget warehouses(TransferKeys key, int? selected, ValueChanged<List<int>> onChanged) =>
      CoreEntityPickerField<int>(
        label: label(key),
        selected: selected == null ? [] : [selected],
        options: [
          for (final w in s.cubit.scope.warehouses)
            AppEntityOption(value: w.id, label: w.name, code: w.code),
        ],
        onChanged: onChanged,
      );
  return [
    warehouses(TransferKeys.from, q.from, (v) => s.cubit.setQuery(q.change(from: v.firstOrNull, clearFrom: v.isEmpty))),
    warehouses(TransferKeys.to, q.to, (v) => s.cubit.setQuery(q.change(to: v.firstOrNull, clearTo: v.isEmpty))),
    CoreEntityPickerField<TransferStatus>(
      label: label(TransferKeys.status),
      selected: q.status == null ? [] : [q.status!],
      options: [
        for (final st in TransferStatus.values)
          AppEntityOption(value: st, label: label(TransferKeys.forStatus(st))),
      ],
      onChanged: (v) => s.cubit.setQuery(q.change(status: v.firstOrNull, clearStatus: v.isEmpty)),
    ),
    CoreEntityPickerField<TransferDirection>(
      label: label(TransferKeys.direction),
      selected: q.direction == null ? [] : [q.direction!],
      options: [
        AppEntityOption(value: TransferDirection.outgoing, label: label(TransferKeys.outgoing)),
        AppEntityOption(value: TransferDirection.incoming, label: label(TransferKeys.incoming)),
      ],
      onChanged: (v) => s.cubit.setQuery(q.change(direction: v.firstOrNull, clearDirection: v.isEmpty)),
    ),
    AppDateRangeField(
      label: TransferKeys.date,
      value: q.start == null ? null : DateTimeRange(start: q.start!, end: q.end ?? q.start!),
      onChanged: (r) => s.cubit.setQuery(q.change(start: r?.start, end: r?.end, clearDate: r == null)),
    ),
  ];
}

List<FilterBarFilter> transferChips(TransferSlot s) {
  final q = s.state.query;
  String label(TransferKeys key) => key.tr(context: s.context);
  return [
    if (q.from != null)
      FilterBarFilter(id: 'from', label: TransferKeys.from, value: s.cubit.scope.warehouseName(q.from!) ?? label(TransferKeys.unavailable), onRemove: () => s.cubit.setQuery(q.change(clearFrom: true))),
    if (q.to != null)
      FilterBarFilter(id: 'to', label: TransferKeys.to, value: s.cubit.scope.warehouseName(q.to!) ?? label(TransferKeys.unavailable), onRemove: () => s.cubit.setQuery(q.change(clearTo: true))),
    if (q.status != null)
      FilterBarFilter(id: 'status', label: TransferKeys.status, value: label(TransferKeys.forStatus(q.status!)), onRemove: () => s.cubit.setQuery(q.change(clearStatus: true))),
    if (q.direction != null)
      FilterBarFilter(id: 'direction', label: TransferKeys.direction, value: label(q.direction == TransferDirection.outgoing ? TransferKeys.outgoing : TransferKeys.incoming), onRemove: () => s.cubit.setQuery(q.change(clearDirection: true))),
    if (q.start != null)
      FilterBarFilter(id: 'date', label: TransferKeys.date, value: '${q.start!.toIso8601String().split("T").first} – ${q.end?.toIso8601String().split("T").first ?? ""}', onRemove: () => s.cubit.setQuery(q.change(clearDate: true))),
  ];
}
