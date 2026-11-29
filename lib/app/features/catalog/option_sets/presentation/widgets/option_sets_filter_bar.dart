import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/status_filter_dropdown.dart';
import 'package:accounting_software/app/features/catalog/option_sets/domain/entity/option_set_list_query.dart';
import 'package:accounting_software/app/features/catalog/option_sets/presentation/localization/option_sets_keys.dart';

class OptionSetsFilterBar {
  static AppKey statusLabel(OptionSetStatusFilter value) => switch (value) {
    OptionSetStatusFilter.all => OptionSetsKeys.all,
    OptionSetStatusFilter.active => OptionSetsKeys.active,
    OptionSetStatusFilter.inactive => OptionSetsKeys.inactive,
  };
  static const sortOptions = [
    FilterBarSortOption(key: 'name', label: OptionSetsKeys.sortByName),
    FilterBarSortOption(
      key: 'optionCount',
      label: OptionSetsKeys.sortByOptionCount,
    ),
  ];
  static List<FilterBarFilter> activeFilters(
    BuildContext context,
    OptionSetListQuery query, {
    required ValueChanged<String> onSearchChanged,
    required ValueChanged<OptionSetStatusFilter> onStatusChanged,
  }) => [
    if (query.search.isNotEmpty)
      FilterBarFilter(
        id: FilterBar.searchFilterId,
        label: OptionSetsKeys.search,
        value: query.search,
        onRemove: () => onSearchChanged(''),
      ),
    if (query.status != OptionSetStatusFilter.all)
      FilterBarFilter(
        id: 'status',
        label: OptionSetsKeys.status,
        value: statusLabel(query.status).tr(context: context),
        onRemove: () => onStatusChanged(OptionSetStatusFilter.all),
      ),
  ];
  static List<Widget> controls(
    BuildContext context,
    OptionSetListQuery query, {
    required ValueChanged<OptionSetStatusFilter> onStatusChanged,
  }) => [
    StatusFilterDropdown(
      value: switch (query.status) {
        OptionSetStatusFilter.all => StatusFilterValue.all,
        OptionSetStatusFilter.active => StatusFilterValue.active,
        OptionSetStatusFilter.inactive => StatusFilterValue.inactive,
      },
      labelKey: OptionSetsKeys.status,
      allStatusesKey: OptionSetsKeys.all,
      activeKey: OptionSetsKeys.active,
      inactiveKey: OptionSetsKeys.inactive,
      onChanged: (value) => onStatusChanged(switch (value) {
        StatusFilterValue.all => OptionSetStatusFilter.all,
        StatusFilterValue.active => OptionSetStatusFilter.active,
        StatusFilterValue.inactive => OptionSetStatusFilter.inactive,
      }),
    ),
  ];
}
