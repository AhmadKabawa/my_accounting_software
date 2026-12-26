import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_range_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../domain/stock_adjustment.dart';
import 'count_keys.dart';
import 'count_list_page.dart';

List<Widget> countFilters(CountSlot s) {
  final q = s.state.query;
  String label(CountKeys key) => key.tr(context: s.context);
  return [
    CoreEntityPickerField<int>.fromSource(
      label: label(CountKeys.warehouse),
      source: EntityPickerSource(
        canRead: s.cubit.scope.canRead,
        options: [
          for (final w in s.cubit.scope.warehouses)
            AppEntityOption(value: w.id, label: w.name, code: w.code),
        ],
      ),
      selected: q.warehouse == null ? [] : [q.warehouse!],
      onChanged: (v) => s.cubit.setQuery(
        q.change(warehouse: v.firstOrNull, clearWarehouse: v.isEmpty),
      ),
    ),
    CoreEntityPickerField<CountReason>(
      label: label(CountKeys.reason),
      selectionMode: AppEntitySelectionMode.multi,
      selected: q.reasons,
      options: [
        for (final r in CountReason.values)
          AppEntityOption(value: r, label: label(CountKeys.reasonKey(r))),
      ],
      onChanged: (v) => s.cubit.setQuery(q.change(reasons: v)),
    ),
    CoreEntityPickerField<String>(
      label: label(CountKeys.status),
      selected: q.status == null ? [] : [q.status!],
      options: [
        for (final st in [
          'DRAFT',
          'POSTED',
          'POSTED_ORIGINAL',
          'REVERSED',
          'CANCELLED',
        ])
          AppEntityOption(value: st, label: label(CountKeys.statusKey(st))),
      ],
      onChanged: (v) => s.cubit.setQuery(
        q.change(status: v.firstOrNull, clearStatus: v.isEmpty),
      ),
    ),
    CoreEntityPickerField<bool>(
      label: label(CountKeys.type),
      selected: q.reversal == null ? [] : [q.reversal!],
      options: [
        AppEntityOption(value: false, label: label(CountKeys.original)),
        AppEntityOption(value: true, label: label(CountKeys.reversal)),
      ],
      onChanged: (v) => s.cubit.setQuery(
        q.change(reversal: v.firstOrNull, clearReversal: v.isEmpty),
      ),
    ),
    AppDateRangeField(
      label: CountKeys.date,
      value: q.from == null
          ? null
          : DateTimeRange(start: q.from!, end: q.through ?? q.from!),
      onChanged: (r) => s.cubit.setQuery(
        q.change(from: r?.start, through: r?.end, clearDate: r == null),
      ),
    ),
  ];
}

List<FilterBarFilter> countChips(CountSlot s) {
  final q = s.state.query;
  String label(CountKeys key) => key.tr(context: s.context);
  return [
    if (q.warehouse != null)
      FilterBarFilter(
        id: 'warehouse',
        label: CountKeys.warehouse,
        value: s.cubit.scope.warehouseName(q.warehouse!),
        onRemove: () => s.cubit.setQuery(q.change(clearWarehouse: true)),
      ),
    if (q.reasons.isNotEmpty)
      FilterBarFilter(
        id: 'reason',
        label: CountKeys.reason,
        value: q.reasons.map((r) => label(CountKeys.reasonKey(r))).join(', '),
        onRemove: () => s.cubit.setQuery(q.change(reasons: [])),
      ),
    if (q.status != null)
      FilterBarFilter(
        id: 'status',
        label: CountKeys.status,
        value: label(CountKeys.statusKey(q.status!)),
        onRemove: () => s.cubit.setQuery(q.change(clearStatus: true)),
      ),
    if (q.reversal != null)
      FilterBarFilter(
        id: 'type',
        label: CountKeys.type,
        value: label(q.reversal! ? CountKeys.reversal : CountKeys.original),
        onRemove: () => s.cubit.setQuery(q.change(clearReversal: true)),
      ),
    if (q.from != null)
      FilterBarFilter(
        id: 'date',
        label: CountKeys.date,
        value:
            '${q.from!.toIso8601String().split("T").first} – ${q.through?.toIso8601String().split("T").first ?? ""}',
        onRemove: () => s.cubit.setQuery(q.change(clearDate: true)),
      ),
  ];
}
