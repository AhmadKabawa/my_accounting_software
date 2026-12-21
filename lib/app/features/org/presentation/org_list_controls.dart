import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/types/sort_criteria.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/status_filter_dropdown.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/presentation/dialogs/org_editor_helpers.dart';
import 'package:accounting_software/app/features/org/presentation/org_keys.dart';
import 'package:accounting_software/app/features/org/presentation/org_list_cubits.dart';

CrudSortConfig<OrgQuery, C> orgSort<T, C extends OrgPagedCubit<T>>() =>
    CrudSortConfig<OrgQuery, C>(
      options: [
        FilterBarSortOption(key: OrgSortField.name.name, label: OrgKeys.name),
        FilterBarSortOption(key: OrgSortField.code.name, label: OrgKeys.code),
      ],
      current: (query) => [
        for (final sort in query.sort.criteria)
          FilterBarSort(sort.field.name, sort.ascending),
      ],
      tableKey: (query) => query.sort.criteria.first.field.name,
      tableAscending: (query) => query.sort.criteria.first.ascending,
      apply: (cubit, sorts) => cubit.setQuery(
        cubit.state.query.copyWith(
          page: 1,
          sort: SortCriteria.of([
            for (final sort in sorts)
              SortCriterion(
                OrgSortField.values.byName(sort.key),
                sort.ascending
                    ? SortDirection.ascending
                    : SortDirection.descending,
              ),
          ]),
        ),
      ),
      applyTable: (cubit, sort) => cubit.setQuery(
        cubit.state.query.copyWith(
          page: 1,
          sort: SortCriteria.single(
            OrgSortField.values.byName(sort.key),
            direction: sort.ascending
                ? SortDirection.ascending
                : SortDirection.descending,
          ),
        ),
      ),
    );

List<Widget> orgFilters<T, C extends OrgPagedCubit<T>>(
  CrudSlotContext<T, OrgQuery, C> slot, {
  bool type = false,
}) {
  final query = slot.state.query;
  return [
    StatusFilterDropdown(
      value: switch (query.active) {
        true => StatusFilterValue.active,
        false => StatusFilterValue.inactive,
        null => StatusFilterValue.all,
      },
      labelKey: OrgKeys.status,
      allStatusesKey: OrgKeys.all,
      activeKey: OrgKeys.active,
      inactiveKey: OrgKeys.inactive,
      onChanged: (value) => slot.cubit.setQuery(
        query.copyWith(
          page: 1,
          active: value == StatusFilterValue.active,
          clearActive: value == StatusFilterValue.all,
        ),
      ),
    ),
    if (type)
      SearchableDropdown<WarehouseType>(
        mode: SearchableDropdownMode.panel,
        options: WarehouseType.values
            .where((value) => value != WarehouseType.central)
            .toList(),
        labelKey: OrgKeys.type,
        value: query.warehouseType,
        optionLabel: (value) =>
            warehouseTypeLabel(value).tr(context: slot.context),
        onChanged: (value) => slot.cubit.setQuery(
          query.copyWith(
            page: 1,
            warehouseType: value,
            clearWarehouseType: value == null,
          ),
        ),
      ),
  ];
}

List<FilterBarFilter> orgActiveFilters<T, C extends OrgPagedCubit<T>>(
  CrudSlotContext<T, OrgQuery, C> slot,
) {
  final query = slot.state.query;
  return [
    if (query.active case final active?)
      FilterBarFilter(
        id: 'active',
        label: OrgKeys.status,
        value: (active ? OrgKeys.active : OrgKeys.inactive).tr(
          context: slot.context,
        ),
        onRemove: () =>
            slot.cubit.setQuery(query.copyWith(page: 1, clearActive: true)),
      ),
    if (query.warehouseType case final type?)
      FilterBarFilter(
        id: 'warehouseType',
        label: OrgKeys.type,
        value: warehouseTypeLabel(type).tr(context: slot.context),
        onRemove: () => slot.cubit.setQuery(
          query.copyWith(page: 1, clearWarehouseType: true),
        ),
      ),
  ];
}

Widget orgText(String? value) => value == null || value.isEmpty
    ? const AppText(CommonKeys.noValue)
    : AppText.raw(value);

Widget orgStatus(bool active) => AppBadge(
  label: active ? OrgKeys.active : OrgKeys.inactive,
  tone: active ? AppBadgeTone.success : AppBadgeTone.neutral,
);
