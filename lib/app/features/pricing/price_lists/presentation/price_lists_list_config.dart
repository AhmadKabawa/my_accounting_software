import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list_query.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_list_cubit.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_list_effect.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_lists_data_section.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_editor_launcher.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/pricing_filter_pickers.dart';

CrudListConfig<PriceList, PriceListQuery, PriceListListCubit, PriceListMutatedEffect>
get priceListsListConfig => CrudListConfig(
  screenId: 'pricing.priceLists',
  titleKey: PricingKeys.titleLists,
  manageAccess: Permissions.pricing.manage,
  searchHintKey: PricingKeys.searchLists,
  addLabelKey: PricingKeys.addList,
  createCubit: () => sl<PriceListListCubit>(),
  rowId: (row) => row.id,
  itemLabel: (row) => row.name,
  sort: CrudSortConfig<PriceListQuery, PriceListListCubit>(
    options: const [
      FilterBarSortOption(key: 'name', label: PricingKeys.sortName),
      FilterBarSortOption(key: 'code', label: PricingKeys.sortCode),
      FilterBarSortOption(key: 'price_type', label: PricingKeys.sortType),
      FilterBarSortOption(key: 'updated_at', label: PricingKeys.sortUpdated),
    ],
    current: (q) => [FilterBarSort(q.sort, q.ascending)],
    tableKey: (q) => q.sort,
    tableAscending: (q) => q.ascending,
    apply: (cubit, sorts) { if (sorts.isNotEmpty) cubit.setSort(sorts.first.key, sorts.first.ascending); },
    applyTable: (cubit, sort) => cubit.setSort(sort.key, sort.ascending),
  ),
  filterControls: (slot) => [
    AppSwitch(value: slot.state.query.showMerged, labelKey: PricingKeys.showMerged, onChanged: slot.cubit.setShowMerged),
    PriceListCurrencyFilter(query: slot.state.query, cubit: slot.cubit),
    SearchableDropdown<PriceListTypeFilter>(
      options: const [PriceListTypeFilter.retail, PriceListTypeFilter.wholesale, PriceListTypeFilter.special],
      labelKey: PricingKeys.type, value: slot.state.query.type == PriceListTypeFilter.all ? null : slot.state.query.type,
      allOptionLabel: PricingKeys.allTypes, mode: SearchableDropdownMode.panel,
      optionLabel: (v) => _typeLabel(v).tr(context: slot.context), onChanged: (v) => slot.cubit.setType(v ?? PriceListTypeFilter.all)),
    SearchableDropdown<PriceListStatusFilter>(
      options: const [PriceListStatusFilter.active, PriceListStatusFilter.inactive],
      labelKey: PricingKeys.status, value: slot.state.query.status == PriceListStatusFilter.all ? null : slot.state.query.status,
      allOptionLabel: PricingKeys.allStatuses, mode: SearchableDropdownMode.panel,
      optionLabel: (v) => v == PriceListStatusFilter.active ? PricingKeys.active.tr(context: slot.context) : PricingKeys.inactive.tr(context: slot.context),
      onChanged: (v) => slot.cubit.setStatus(v ?? PriceListStatusFilter.all)),
  ],
  activeFilters: (slot) => [
    if (slot.state.query.search.trim().isNotEmpty) FilterBarFilter(id: FilterBar.searchFilterId, label: PricingKeys.searchLists, value: slot.state.query.search, onRemove: () => slot.cubit.searchChanged('')),
    if (slot.state.query.type != PriceListTypeFilter.all) FilterBarFilter(id: 'type', label: PricingKeys.type, value: _typeLabel(slot.state.query.type).tr(context: slot.context), onRemove: () => slot.cubit.setType(PriceListTypeFilter.all)),
    if (slot.state.query.currencyId != null) FilterBarFilter(id: 'currency', label: PricingKeys.displayCurrency, value: slot.state.query.currencyCode ?? '', onRemove: () => slot.cubit.setCurrency(null, null)),
    if (slot.state.query.showMerged) FilterBarFilter(id: 'merged', label: PricingKeys.showMerged, value: PricingKeys.merged.tr(context: slot.context), onRemove: () => slot.cubit.setShowMerged(false)),
    if (slot.state.query.status != PriceListStatusFilter.all) FilterBarFilter(id: 'status', label: PricingKeys.status, value: (slot.state.query.status == PriceListStatusFilter.active ? PricingKeys.active : PricingKeys.inactive).tr(context: slot.context), onRemove: () => slot.cubit.setStatus(PriceListStatusFilter.all)),
  ],
  breadcrumb: (context) => AppBreadcrumb(items: [
    const AppBreadcrumbItem(label: PricingKeys.titleLists),
  ]),
  flows: CrudFlowsConfig<PriceList, PriceListListCubit>(
    showEditor: (context, {item, duplicate = false}) async {
      if (item?.mergedIntoId != null && !duplicate) return false;
      return await showPriceListEditor(context, item: item, duplicate: duplicate) != null;
    },
    onSaved: (cubit, {required isNew}) => cubit.onSaved(isNew: isNew),
    itemLabel: (row) => row.name,
    activate: (cubit, row) => cubit.setActive(row, true),
    deactivate: (cubit, row) => cubit.setActive(row, false),
    isActive: (row) => row.isActive,
    canEdit: (row) => row.mergedIntoId == null,
    labels: const CrudLabels(
      edit: PricingKeys.edit, duplicate: PricingKeys.duplicateList, activate: PricingKeys.activate, deactivate: PricingKeys.deactivate,
      deactivateConfirmationTitle: PricingKeys.deactivateTitle,
      deactivateConfirmationMessage: PricingKeys.deactivateMessage,
    ),
  ),
  dataSection: buildPriceListsDataSection,
);

AppKey _typeLabel(PriceListTypeFilter value) => switch (value) {
  PriceListTypeFilter.all => PricingKeys.allTypes,
  PriceListTypeFilter.retail => PricingKeys.retail,
  PriceListTypeFilter.wholesale => PricingKeys.wholesale,
  PriceListTypeFilter.special => PricingKeys.special,
};
