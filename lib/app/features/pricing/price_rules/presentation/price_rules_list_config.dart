import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_flows_config.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule_query.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_list_cubit.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_list_effect.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rules_data_section.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_editor_launcher.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/pricing_filter_pickers.dart';

CrudListConfig<PriceRule, PriceRuleQuery, PriceRuleListCubit, PriceRuleMutatedEffect>
get priceRulesListConfig => CrudListConfig(
  screenId: 'pricing.priceRules',
  titleKey: PricingKeys.titleRules,
  manageAccess: Permissions.pricing.manage,
  searchHintKey: PricingKeys.searchRules,
  addLabelKey: PricingKeys.addRule,
  createCubit: () => sl<PriceRuleListCubit>(),
  rowId: (row) => row.id,
  itemLabel: (row) => row.name,
  sort: CrudSortConfig<PriceRuleQuery, PriceRuleListCubit>(
    options: const [
      FilterBarSortOption(key: 'priority', label: PricingKeys.sortPriority),
      FilterBarSortOption(key: 'name', label: PricingKeys.sortName),
      FilterBarSortOption(key: 'percentage', label: PricingKeys.sortPercentage),
      FilterBarSortOption(key: 'created_at', label: PricingKeys.sortCreated),
    ],
    current: (q) => [FilterBarSort(q.sort, q.ascending)],
    tableKey: (q) => q.sort,
    tableAscending: (q) => q.ascending,
    apply: (cubit, sorts) { if (sorts.isNotEmpty) cubit.setSort(sorts.first.key, sorts.first.ascending); },
    applyTable: (cubit, sort) => cubit.setSort(sort.key, sort.ascending),
  ),
  filterControls: (slot) => [
    PriceRulePriceListFilter(query: slot.state.query, cubit: slot.cubit),
    SearchableDropdown<PriceRuleMethodFilter>(
      options: const [PriceRuleMethodFilter.markup, PriceRuleMethodFilter.margin],
      labelKey: PricingKeys.calculationMethod,
      value: slot.state.query.method == PriceRuleMethodFilter.all ? null : slot.state.query.method,
      allOptionLabel: PricingKeys.allMethods, mode: SearchableDropdownMode.panel,
      optionLabel: (v) => (v == PriceRuleMethodFilter.markup ? PricingKeys.markup : PricingKeys.margin).tr(context: slot.context),
      onChanged: (v) => slot.cubit.setMethod(v ?? PriceRuleMethodFilter.all)),
    SearchableDropdown<PriceRuleCostBasisFilter>(
      options: const [PriceRuleCostBasisFilter.lastPurchase, PriceRuleCostBasisFilter.average],
      labelKey: PricingKeys.costBasis,
      value: slot.state.query.costBasis == PriceRuleCostBasisFilter.all ? null : slot.state.query.costBasis,
      allOptionLabel: PricingKeys.allCostBases, mode: SearchableDropdownMode.panel,
      optionLabel: (v) => (v == PriceRuleCostBasisFilter.average ? PricingKeys.average : PricingKeys.lastPurchase).tr(context: slot.context),
      onChanged: (v) => slot.cubit.setCostBasis(v ?? PriceRuleCostBasisFilter.all)),
    SearchableDropdown<PriceRuleScopeFilter>(
      options: const [PriceRuleScopeFilter.all, PriceRuleScopeFilter.productType, PriceRuleScopeFilter.category, PriceRuleScopeFilter.brand, PriceRuleScopeFilter.product],
      labelKey: PricingKeys.scope,
      value: slot.state.query.scope == PriceRuleScopeFilter.any ? null : slot.state.query.scope,
      allOptionLabel: PricingKeys.all,
      mode: SearchableDropdownMode.panel,
      optionLabel: (v) => _scopeFilterLabel(v).tr(context: slot.context),
      onChanged: (v) => slot.cubit.setScope(v ?? PriceRuleScopeFilter.any)),
    SearchableDropdown<PriceRuleStatusFilter>(
      options: const [PriceRuleStatusFilter.active, PriceRuleStatusFilter.inactive],
      labelKey: PricingKeys.status,
      value: slot.state.query.status == PriceRuleStatusFilter.all ? null : slot.state.query.status,
      allOptionLabel: PricingKeys.allStatuses, mode: SearchableDropdownMode.panel,
      optionLabel: (v) => (v == PriceRuleStatusFilter.active ? PricingKeys.active : PricingKeys.inactive).tr(context: slot.context),
      onChanged: (v) => slot.cubit.setStatus(v ?? PriceRuleStatusFilter.all)),
  ],
  activeFilters: (slot) => [
    if (slot.state.query.search.trim().isNotEmpty) FilterBarFilter(id: FilterBar.searchFilterId, label: PricingKeys.searchRules, value: slot.state.query.search, onRemove: () => slot.cubit.searchChanged('')),
    if (slot.state.query.method != PriceRuleMethodFilter.all) FilterBarFilter(id: 'method', label: PricingKeys.calculationMethod, value: (slot.state.query.method == PriceRuleMethodFilter.markup ? PricingKeys.markup : PricingKeys.margin).tr(context: slot.context), onRemove: () => slot.cubit.setMethod(PriceRuleMethodFilter.all)),
    if (slot.state.query.costBasis != PriceRuleCostBasisFilter.all) FilterBarFilter(id: 'cost', label: PricingKeys.costBasis, value: (slot.state.query.costBasis == PriceRuleCostBasisFilter.average ? PricingKeys.average : PricingKeys.lastPurchase).tr(context: slot.context), onRemove: () => slot.cubit.setCostBasis(PriceRuleCostBasisFilter.all)),
    if (slot.state.query.scope != PriceRuleScopeFilter.any) FilterBarFilter(id: 'scope', label: PricingKeys.scope, value: _scopeFilterLabel(slot.state.query.scope).tr(context: slot.context), onRemove: () => slot.cubit.setScope(PriceRuleScopeFilter.any)),
    if (slot.state.query.priceListId != null) FilterBarFilter(id: 'priceList', label: PricingKeys.priceList, value: slot.state.query.priceListName ?? '', onRemove: () => slot.cubit.setPriceList(null, null)),
    if (slot.state.query.status != PriceRuleStatusFilter.all) FilterBarFilter(id: 'status', label: PricingKeys.status, value: (slot.state.query.status == PriceRuleStatusFilter.active ? PricingKeys.active : PricingKeys.inactive).tr(context: slot.context), onRemove: () => slot.cubit.setStatus(PriceRuleStatusFilter.all)),
  ],
  breadcrumb: (context) => AppBreadcrumb(items: [
    const AppBreadcrumbItem(label: PricingKeys.titleRules),
  ]),
  flows: CrudFlowsConfig<PriceRule, PriceRuleListCubit>(
    showEditor: (context, {item, duplicate = false}) async =>
      await showPriceRuleEditor(context, item: item, duplicate: duplicate) != null,
    onSaved: (cubit, {required isNew}) => cubit.onSaved(isNew: isNew),
    itemLabel: (row) => row.name,
    delete: (cubit, row) => cubit.delete(row),
    activate: (cubit, row) => cubit.setActive(row, true),
    deactivate: (cubit, row) => cubit.setActive(row, false),
    isActive: (row) => row.isActive,
    labels: const CrudLabels(
      edit: PricingKeys.edit, delete: PricingKeys.delete, duplicate: PricingKeys.duplicateRule,
      activate: PricingKeys.activate, deactivate: PricingKeys.deactivate,
      deleteConfirmationTitle: PricingKeys.deleteTitle, deleteConfirmationMessage: PricingKeys.deleteMessage,
      deactivateConfirmationTitle: PricingKeys.deactivateTitle, deactivateConfirmationMessage: PricingKeys.deactivateMessage,
    ),
  ),
  dataSection: buildPriceRulesDataSection,
);

AppKey _scopeLabel(PricingScopeType v) => switch (v) {
  PricingScopeType.all => PricingKeys.allScope,
  PricingScopeType.productType => PricingKeys.productType,
  PricingScopeType.category => PricingKeys.category,
  PricingScopeType.brand => PricingKeys.brand,
  PricingScopeType.product => PricingKeys.product,
  PricingScopeType.multiple => PricingKeys.multipleScope,
};

AppKey _scopeFilterLabel(PriceRuleScopeFilter v) => switch (v) {
  PriceRuleScopeFilter.any => PricingKeys.all,
  PriceRuleScopeFilter.all => PricingKeys.allScope,
  PriceRuleScopeFilter.productType => PricingKeys.productType,
  PriceRuleScopeFilter.category => PricingKeys.category,
  PriceRuleScopeFilter.brand => PricingKeys.brand,
  PriceRuleScopeFilter.product => PricingKeys.product,
};
