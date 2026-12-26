import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_range_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../domain/adjustment_access.dart';
import '../domain/balance_adjustment.dart';
import 'adjustment_keys.dart';
import 'adjustment_options_cubit.dart';
import 'adjustments_list_config.dart';

List<Widget> adjustmentFilters(
  AdjustmentSlot slot,
  AdjustmentOptionsReady options,
) {
  final q = slot.state.query;
  return [
    CoreEntityPickerField<int>.fromSource(
      label: AdjustmentKeys.party.tr(context: slot.context),
      selected: q.partyId == null ? const [] : [q.partyId!],
      source: EntityPickerSource<int>(
        canRead: slot.cubit.access.can(AdjustmentAccess.readParties),
        options: [
          for (final p in options.parties)
            AppEntityOption(value: p.id, label: p.label),
        ],
      ),
      onChanged: (values) => slot.cubit.setQuery(
        q.copyWith(
          page: 1,
          partyId: values.firstOrNull,
          clearParty: values.isEmpty,
        ),
      ),
    ),
    CoreEntityPickerField<int>(
      label: AdjustmentKeys.currency.tr(context: slot.context),
      selected: q.currencyId == null ? const [] : [q.currencyId!],
      options: [
        for (final c in options.currencies)
          AppEntityOption(value: c.id, label: c.code),
      ],
      onChanged: (values) => slot.cubit.setQuery(
        q.copyWith(
          page: 1,
          currencyId: values.firstOrNull,
          clearCurrency: values.isEmpty,
        ),
      ),
    ),
    CoreEntityPickerField<AdjustmentSide>(
      label: AdjustmentKeys.side.tr(context: slot.context),
      selected: q.side == null ? const [] : [q.side!],
      options: [
        for (final side in AdjustmentSide.values)
          AppEntityOption(
            value: side,
            label: AdjustmentKeys.sideKey(side).tr(context: slot.context),
          ),
      ],
      onChanged: (values) => slot.cubit.setQuery(
        q.copyWith(
          page: 1,
          side: values.firstOrNull,
          clearSide: values.isEmpty,
        ),
      ),
    ),
    AppDateRangeField(
      label: AdjustmentKeys.date,
      value: q.from == null
          ? null
          : DateTimeRange(start: q.from!, end: q.through ?? q.from!),
      onChanged: (range) => slot.cubit.setQuery(
        q.copyWith(
          page: 1,
          from: range?.start,
          through: range?.end,
          clearDate: range == null,
        ),
      ),
    ),
  ];
}

List<FilterBarFilter> adjustmentChips(
  AdjustmentSlot slot,
  AdjustmentOptionsReady options,
) {
  final q = slot.state.query;
  return [
    if (q.from != null)
      FilterBarFilter(
        id: 'date',
        label: AdjustmentKeys.date,
        value:
            '${DateOnly.format(slot.context, q.from!)} – ${DateOnly.format(slot.context, q.through ?? q.from!)}',
        onRemove: () =>
            slot.cubit.setQuery(q.copyWith(page: 1, clearDate: true)),
      ),
    if (q.partyId != null)
      FilterBarFilter(
        id: 'party',
        label: AdjustmentKeys.party,
        value:
            options.parties
                .where((p) => p.id == q.partyId)
                .firstOrNull
                ?.label ??
            AdjustmentKeys.unavailable.tr(context: slot.context),
        onRemove: () =>
            slot.cubit.setQuery(q.copyWith(page: 1, clearParty: true)),
      ),
    if (q.currencyId != null)
      FilterBarFilter(
        id: 'currency',
        label: AdjustmentKeys.currency,
        value:
            options.currencies
                .where((p) => p.id == q.currencyId)
                .firstOrNull
                ?.code ??
            AdjustmentKeys.unavailable.tr(context: slot.context),
        onRemove: () =>
            slot.cubit.setQuery(q.copyWith(page: 1, clearCurrency: true)),
      ),
    if (q.side != null)
      FilterBarFilter(
        id: 'side',
        label: AdjustmentKeys.side,
        value: AdjustmentKeys.sideKey(q.side!).tr(context: slot.context),
        onRemove: () =>
            slot.cubit.setQuery(q.copyWith(page: 1, clearSide: true)),
      ),
    if (q.status != null)
      FilterBarFilter(
        id: 'status',
        label: AdjustmentKeys.status,
        value: AdjustmentKeys.statusKey(q.status).tr(context: slot.context),
        onRemove: () =>
            slot.cubit.setQuery(q.copyWith(page: 1, clearStatus: true)),
      ),
  ];
}
