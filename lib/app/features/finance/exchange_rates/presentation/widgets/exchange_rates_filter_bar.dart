import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/validation/app_validator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate_list_query.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/currency_picker_field.dart';

class ExchangeRatesFilterBar {
  const ExchangeRatesFilterBar._();

  static const sortOptions = [
    FilterBarSortOption(key: 'rateDate', label: ExchangeRatesKeys.date),
    FilterBarSortOption(key: 'rate', label: ExchangeRatesKeys.rate),
  ];

  static List<Widget> controls(
    BuildContext context,
    ExchangeRateListQuery query, {
    required ValueChanged<int?> onFromChanged,
    required ValueChanged<int?> onToChanged,
    required ValueChanged<ExchangeRateSourceFilter> onSourceChanged,
    required ValueChanged<ExchangeRateApprovalFilter> onApprovalChanged,
    required ValueChanged<DateTime?> onDateFromChanged,
    required ValueChanged<DateTime?> onDateToChanged,
  }) {
    final dateError = AppValidator.validateDateRange(
      start: query.dateFrom,
      end: query.dateTo,
    );
    return [
      CurrencyPickerField(
        labelKey: ExchangeRatesKeys.from,
        value: query.fromCurrencyId,
        onChanged: onFromChanged,
      ),
      CurrencyPickerField(
        labelKey: ExchangeRatesKeys.to,
        value: query.toCurrencyId,
        onChanged: onToChanged,
      ),
      CoreEntityPickerField<ExchangeRateSourceFilter>(
        label: ExchangeRatesKeys.source.tr(context: context),
        hint: ExchangeRatesKeys.allSources.tr(context: context),
        options: [
          for (final value in ExchangeRateSourceFilter.values)
            if (value != ExchangeRateSourceFilter.all)
              AppEntityOption(
                value: value,
                label: _sourceLabel(value).tr(context: context),
              ),
        ],
        selected: query.source == ExchangeRateSourceFilter.all
            ? const []
            : [query.source],
        onChanged: (values) => onSourceChanged(
          values.isEmpty ? ExchangeRateSourceFilter.all : values.first,
        ),
      ),
      CoreEntityPickerField<ExchangeRateApprovalFilter>(
        label: ExchangeRatesKeys.approved.tr(context: context),
        hint: ExchangeRatesKeys.allApproval.tr(context: context),
        options: [
          for (final value in ExchangeRateApprovalFilter.values)
            if (value != ExchangeRateApprovalFilter.all)
              AppEntityOption(
                value: value,
                label: _approvalLabel(value).tr(context: context),
              ),
        ],
        selected: query.approval == ExchangeRateApprovalFilter.all
            ? const []
            : [query.approval],
        onChanged: (values) => onApprovalChanged(
          values.isEmpty ? ExchangeRateApprovalFilter.all : values.first,
        ),
      ),
      AppDatePickerField(
        label: ExchangeRatesKeys.dateFrom,
        value: query.dateFrom,
        onChanged: onDateFromChanged,
        clearable: true,
      ),
      AppDatePickerField(
        label: ExchangeRatesKeys.dateTo,
        value: query.dateTo,
        onChanged: onDateToChanged,
        clearable: true,
        errorText: dateError,
      ),
    ];
  }

  static List<FilterBarFilter> activeFilters(
    BuildContext context,
    ExchangeRateListQuery query, {
    required ValueChanged<String> onSearchChanged,
    required ValueChanged<int?> onFromChanged,
    required ValueChanged<int?> onToChanged,
    required ValueChanged<ExchangeRateSourceFilter> onSourceChanged,
    required ValueChanged<ExchangeRateApprovalFilter> onApprovalChanged,
    required ValueChanged<DateTime?> onDateFromChanged,
    required ValueChanged<DateTime?> onDateToChanged,
    required String Function(int id) currencyLabel,
  }) => [
    if (query.search.isNotEmpty)
      FilterBarFilter(
        id: FilterBar.searchFilterId,
        label: ExchangeRatesKeys.search,
        value: query.search,
        onRemove: () => onSearchChanged(''),
      ),
    if (query.fromCurrencyId != null)
      FilterBarFilter(
        id: 'from',
        label: ExchangeRatesKeys.from,
        value: currencyLabel(query.fromCurrencyId!),
        onRemove: () => onFromChanged(null),
      ),
    if (query.toCurrencyId != null)
      FilterBarFilter(
        id: 'to',
        label: ExchangeRatesKeys.to,
        value: currencyLabel(query.toCurrencyId!),
        onRemove: () => onToChanged(null),
      ),
    if (query.source != ExchangeRateSourceFilter.all)
      FilterBarFilter(
        id: 'source',
        label: ExchangeRatesKeys.source,
        value: _sourceLabel(query.source).tr(context: context),
        onRemove: () => onSourceChanged(ExchangeRateSourceFilter.all),
      ),
    if (query.approval != ExchangeRateApprovalFilter.all)
      FilterBarFilter(
        id: 'approval',
        label: ExchangeRatesKeys.approved,
        value: _approvalLabel(query.approval).tr(context: context),
        onRemove: () => onApprovalChanged(ExchangeRateApprovalFilter.all),
      ),
    if (query.dateFrom != null)
      FilterBarFilter(
        id: 'dateFrom',
        label: ExchangeRatesKeys.dateFrom,
        value: _dateLabel(query.dateFrom!),
        onRemove: () => onDateFromChanged(null),
      ),
    if (query.dateTo != null)
      FilterBarFilter(
        id: 'dateTo',
        label: ExchangeRatesKeys.dateTo,
        value: _dateLabel(query.dateTo!),
        onRemove: () => onDateToChanged(null),
      ),
  ];

  static AppKey _sourceLabel(ExchangeRateSourceFilter value) => switch (value) {
    ExchangeRateSourceFilter.manual => ExchangeRatesKeys.manual,
    ExchangeRateSourceFilter.system => ExchangeRatesKeys.system,
    ExchangeRateSourceFilter.bank => ExchangeRatesKeys.bank,
    ExchangeRateSourceFilter.market => ExchangeRatesKeys.market,
    ExchangeRateSourceFilter.all => ExchangeRatesKeys.allSources,
  };

  static AppKey _approvalLabel(ExchangeRateApprovalFilter value) =>
      switch (value) {
        ExchangeRateApprovalFilter.approved => ExchangeRatesKeys.approved,
        ExchangeRateApprovalFilter.pending => ExchangeRatesKeys.pending,
        ExchangeRateApprovalFilter.all => ExchangeRatesKeys.allApproval,
      };

  static String _dateLabel(DateTime date) =>
      date.toIso8601String().substring(0, 10);
}
