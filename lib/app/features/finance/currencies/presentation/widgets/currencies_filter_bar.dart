import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/status_filter_dropdown.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_list_query.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/country_picker_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/localization/currencies_keys.dart';

class CurrenciesFilterBar {
  const CurrenciesFilterBar._();

  static const sortOptions = [
    FilterBarSortOption(key: 'code', label: CurrenciesKeys.sortCode),
    FilterBarSortOption(key: 'name', label: CurrenciesKeys.sortName),
    FilterBarSortOption(key: 'createdAt', label: CurrenciesKeys.sortCreated),
  ];

  static List<Widget> controls(
    BuildContext context,
    CurrencyListQuery query, {
    required ValueChanged<CurrencyStatusFilter> onStatusChanged,
    required ValueChanged<int?> onCountryChanged,
  }) => [
    StatusFilterDropdown(
      value: switch (query.status) {
        CurrencyStatusFilter.active => StatusFilterValue.active,
        CurrencyStatusFilter.inactive => StatusFilterValue.inactive,
        CurrencyStatusFilter.all => StatusFilterValue.all,
      },
      labelKey: CurrenciesKeys.status,
      allStatusesKey: CurrenciesKeys.allStatuses,
      activeKey: CurrenciesKeys.active,
      inactiveKey: CurrenciesKeys.inactive,
      onChanged: (value) => onStatusChanged(
        switch (value) {
          StatusFilterValue.active => CurrencyStatusFilter.active,
          StatusFilterValue.inactive => CurrencyStatusFilter.inactive,
          StatusFilterValue.all => CurrencyStatusFilter.all,
        },
      ),
    ),
    BlocBuilder<CountryPickerCubit, CountryPickerState>(
      builder: (context, state) => CoreEntityPickerField<int>(
        label: CurrenciesKeys.filterCountry.tr(context: context),
        options: [
          for (final country in state.options)
            AppEntityOption(
              value: country.id,
              label: country.name,
              code: country.code,
            ),
        ],
        selected: query.countryId == null ? const [] : [query.countryId!],
        onChanged: (ids) => onCountryChanged(
          ids.isEmpty ? null : ids.first,
        ),
        onQueryChanged: (value, _, __, ___) =>
            context.read<CountryPickerCubit>().search(value),
        isLoading: state.loading,
        loadError: state.error == null
            ? null
            : CurrenciesKeys.countryLoadError.tr(context: context),
        onRetry: () => context.read<CountryPickerCubit>().search(''),
      ),
    ),
  ];

  static List<FilterBarFilter> activeFilters(
    BuildContext context,
    CurrencyListQuery query, {
    required ValueChanged<String> onSearchChanged,
    required ValueChanged<CurrencyStatusFilter> onStatusChanged,
    required ValueChanged<int?> onCountryChanged,
    required String? countryName,
  }) => [
    if (query.search.isNotEmpty)
      FilterBarFilter(
        id: FilterBar.searchFilterId,
        label: CurrenciesKeys.search,
        value: query.search,
        onRemove: () => onSearchChanged(''),
      ),
    if (query.status != CurrencyStatusFilter.all)
      FilterBarFilter(
        id: 'status',
        label: CurrenciesKeys.status,
        value: (query.status == CurrencyStatusFilter.active
                ? CurrenciesKeys.active
                : CurrenciesKeys.inactive)
            .tr(context: context),
        onRemove: () => onStatusChanged(CurrencyStatusFilter.all),
      ),
    if (query.countryId != null)
      FilterBarFilter(
        id: 'country',
        label: CurrenciesKeys.filterCountry,
        value: countryName ?? query.countryId.toString(),
        onRemove: () => onCountryChanged(null),
      ),
  ];
}
