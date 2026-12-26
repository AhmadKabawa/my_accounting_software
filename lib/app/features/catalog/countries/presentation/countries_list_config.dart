import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_bulk_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country_list_query.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/cubit/countries_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/cubit/countries_list_effect.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/countries_data_section.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/dialogs/country_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/localization/countries_keys.dart';
import 'package:accounting_software/app/features/catalog/presentation/routing/catalog_routes.dart';

CrudListConfig<
  Country,
  CountryListQuery,
  CountriesListCubit,
  CountriesMutatedEffect
>
get countriesListConfig => CrudListConfig(
  screenId: 'catalog.countries',
  titleKey: CountriesKeys.title,
  manageAccess: Permissions.masterData.manage,
  searchHintKey: CountriesKeys.searchHint,
  addLabelKey: CountriesKeys.add,
  createCubit: () => sl<CountriesListCubit>(),
  rowId: (country) => country.id,
  itemLabel: (country) => country.name,
  sort: CrudSortConfig<CountryListQuery, CountriesListCubit>(
    options: const [
      FilterBarSortOption(key: 'name', label: CountriesKeys.countryName),
      FilterBarSortOption(key: 'code', label: CountriesKeys.code),
    ],
    maxSorts: 1,
    current: (q) => [FilterBarSort(q.sort.name, q.ascending)],
    tableKey: (q) => q.sort.name,
    tableAscending: (q) => q.ascending,
    apply: (cubit, sorts) => cubit.setSort(
      sorts.firstOrNull?.key,
      sorts.firstOrNull?.ascending ?? true,
    ),
    applyTable: (cubit, sort) => cubit.setSort(sort.key, sort.ascending),
  ),
  statsBuilder: (slot) {
    final query = slot.state.query;
    return ListQueryStats<CountryStatusFilter>(
      requestKey: (
        slot.cubit,
        query.copyWith(status: CountryStatusFilter.all, page: 1, pageSize: 1),
      ),
      refreshing: slot.state.isRefreshing,
      selected: query.status,
      items: const [
        StatItem(
          labelKey: CountriesKeys.active,
          value: null,
          icon: AppIcons.check,
          tone: AppBadgeTone.success,
          filter: CountryStatusFilter.active,
        ),
        StatItem(
          labelKey: CountriesKeys.inactive,
          value: null,
          icon: AppIcons.close,
          tone: AppBadgeTone.neutral,
          filter: CountryStatusFilter.inactive,
        ),
      ],
      loadCounts: () => slot.cubit.countByStatus(query),
      onSelected: (status) => slot.cubit.setStatus(
        status == query.status ? CountryStatusFilter.all : status,
      ),
    );
  },
  filterControls: (slot) => [
    SearchableDropdown<CountryStatusFilter>(
      options: const [CountryStatusFilter.active, CountryStatusFilter.inactive],
      labelKey: CountriesKeys.status,
      optionLabel: (value) => value == CountryStatusFilter.active
          ? CountriesKeys.active.tr(context: slot.context)
          : CountriesKeys.inactive.tr(context: slot.context),
      value: slot.state.query.status == CountryStatusFilter.all
          ? null
          : slot.state.query.status,
      clearable: false,
      mode: SearchableDropdownMode.panel,
      allOptionLabel: CountriesKeys.allStatuses,
      onChanged: (value) =>
          slot.cubit.setStatus(value ?? CountryStatusFilter.all),
    ),
  ],
  activeFilters: (slot) => [
    if (slot.state.query.search.trim().isNotEmpty)
      FilterBarFilter(
        id: FilterBar.searchFilterId,
        label: CountriesKeys.searchHint,
        value: slot.state.query.search,
        onRemove: () => slot.cubit.searchChanged(''),
      ),
    if (slot.state.query.status != CountryStatusFilter.all)
      FilterBarFilter(
        id: 'status',
        label: CountriesKeys.status,
        value:
            (slot.state.query.status == CountryStatusFilter.active
                    ? CountriesKeys.active
                    : CountriesKeys.inactive)
                .tr(context: slot.context),
        onRemove: () => slot.cubit.setStatus(CountryStatusFilter.all),
      ),
  ],
  breadcrumb: (context) => AppBreadcrumb(
    items: [
      AppBreadcrumbItem(
        label: NavKeys.catalog,
        onTap: () => context.go(CatalogRoutes.hub.path),
      ),
      const AppBreadcrumbItem(label: CountriesKeys.breadcrumbTitle),
    ],
  ),
  capabilities: const CrudCapabilities(duplicate: false, bulkSelection: true),
  flows: CrudFlowsConfig<Country, CountriesListCubit>(
    showEditor: (context, {item, duplicate = false}) async =>
        (await showCountryEditor(context, country: item)) != null,
    onSaved: (cubit, {required isNew}) => cubit.onSaved(isNew: isNew),
    itemLabel: (country) => country.name,
    delete: (cubit, country) => cubit.delete(country),
    activate: (cubit, country) => cubit.activate(country.id),
    deactivate: (cubit, country) => cubit.deactivate(country.id),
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
    isActive: (country) => country.isActive,
  ),
  bulk: CrudBulkConfig<Country, CountriesListCubit>(
    activateLabelKey: CountriesKeys.bulkActivate,
    deactivateLabelKey: CountriesKeys.bulkDeactivate,
    deactivateTitleKey: CountriesKeys.bulkDeactivateTitle,
    deactivateMessageKey: CountriesKeys.bulkDeactivateMessage,
    activate: (cubit, items) => cubit.bulkActivate(items),
    deactivate: (cubit, items) => cubit.bulkDeactivate(items),
  ),
  dataSection: buildCountriesDataSection,
);
