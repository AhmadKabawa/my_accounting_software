import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_status_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country_list_query.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/cubit/countries_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/localization/countries_keys.dart';

Widget buildCountriesDataSection(
  CrudDataContext<Country, CountryListQuery, CountriesListCubit> data,
) => CrudDataSection<Country, CountryListQuery, CountriesListCubit>(
  data: data,
  columns: [
    DataTableColumn(
      labelKey: CountriesKeys.name,
      priority: DataTableColumnPriority.primary,
      flex: 3,
      cellBuilder: (_, country) => AppText.raw(country.name),
    ),
    DataTableColumn(
      labelKey: CountriesKeys.code,
      priority: DataTableColumnPriority.secondary,
      cellBuilder: (_, country) => Directionality(
        textDirection: TextDirection.ltr,
        child: AppText.raw(country.code),
      ),
    ),
  ],
  labels: const CrudLabels(
    edit: CountriesKeys.edit,
    delete: CountriesKeys.delete,
    activate: CountriesKeys.activate,
    deactivate: CountriesKeys.deactivate,
    deleteConfirmationTitle: CountriesKeys.deleteTitle,
    deleteConfirmationMessage: CountriesKeys.deleteMessage,
    deactivateConfirmationTitle: CountriesKeys.deactivateTitle,
    deactivateConfirmationMessage: CountriesKeys.deactivateMessage,
  ),
  statusColumn: CrudStatusColumnConfig<Country>(
    labelKey: CountriesKeys.status,
    isActive: (country) => country.isActive,
    badgeBuilder: (_, country) => AppStatusBadge(
      isActive: country.isActive,
      activeLabel: CountriesKeys.active,
      inactiveLabel: CountriesKeys.inactive,
    ),
  ),
  cardBuilder: (_, country) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText.raw(country.name),
        Directionality(
          textDirection: TextDirection.ltr,
          child: AppText.raw(country.code),
        ),
        AppStatusBadge(
          isActive: country.isActive,
          activeLabel: CountriesKeys.active,
          inactiveLabel: CountriesKeys.inactive,
        ),
      ],
    ),
  ),
  gridBuilder: (_, country) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText.raw(country.name),
        AppText.raw(country.code),
      ],
    ),
  ),
  icon: AppIcons.countries,
  emptyTitleKey: CountriesKeys.empty,
  emptyDescriptionKey: CountriesKeys.emptyDescription,
  noResultsTitleKey: CountriesKeys.noResults,
  noResultsDescriptionKey: CountriesKeys.noResultsDescription,
);
