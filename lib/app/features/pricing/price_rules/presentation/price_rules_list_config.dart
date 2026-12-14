import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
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
  capabilities: const CrudCapabilities(duplicate: false),
  searchHintKey: PricingKeys.searchRules,
  addLabelKey: PricingKeys.addRule,
  createCubit: () => sl<PriceRuleListCubit>(),
  rowId: (row) => row.id,
  itemLabel: (row) => row.name,
  sort: CrudSortConfig<PriceRuleQuery, PriceRuleListCubit>(
    options: const [],
    current: (_) => const [],
    tableKey: (_) => 'updated_at',
    tableAscending: (_) => false,
    apply: (_, __) {},
    applyTable: (_, __) {},
  ),
  filterControls: (slot) => [
    PriceRulePriceListFilter(query: slot.state.query, cubit: slot.cubit),
    SearchableDropdown<PriceRuleStatusFilter>(
      options: const [PriceRuleStatusFilter.draft, PriceRuleStatusFilter.active, PriceRuleStatusFilter.disabled],
      labelKey: PricingKeys.status,
      value: slot.state.query.status == PriceRuleStatusFilter.all ? null : slot.state.query.status,
      allOptionLabel: PricingKeys.allStatuses,
      mode: SearchableDropdownMode.panel,
      optionLabel: (value) => switch (value) { PriceRuleStatusFilter.draft => PricingKeys.ruleDraft.tr(context: slot.context), PriceRuleStatusFilter.active => PricingKeys.active.tr(context: slot.context), PriceRuleStatusFilter.disabled => PricingKeys.inactive.tr(context: slot.context), PriceRuleStatusFilter.all => PricingKeys.all.tr(context: slot.context) },
      onChanged: (v) => slot.cubit.setStatus(v ?? PriceRuleStatusFilter.all),
    ),
  ],
  activeFilters: (slot) => [
    if (slot.state.query.search.trim().isNotEmpty)
      FilterBarFilter(id: FilterBar.searchFilterId, label: PricingKeys.searchRules,
        value: slot.state.query.search, onRemove: () => slot.cubit.searchChanged('')),
    if (slot.state.query.priceListId != null)
      FilterBarFilter(id: 'priceList', label: PricingKeys.priceList,
        value: slot.state.query.priceListName ?? '',
        onRemove: () => slot.cubit.setPriceList(null, null)),
    if (slot.state.query.status != PriceRuleStatusFilter.all)
      FilterBarFilter(id: 'status', label: PricingKeys.status,
        value: switch (slot.state.query.status) { PriceRuleStatusFilter.draft => PricingKeys.ruleDraft.tr(context: slot.context), PriceRuleStatusFilter.active => PricingKeys.active.tr(context: slot.context), PriceRuleStatusFilter.disabled => PricingKeys.inactive.tr(context: slot.context), PriceRuleStatusFilter.all => PricingKeys.all.tr(context: slot.context) },
        onRemove: () => slot.cubit.setStatus(PriceRuleStatusFilter.all)),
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
    canDelete: (row) => !row.isSystem,
    deleteDisabledReasonKey: PricingKeys.ruleDeleteBlocked,
    labels: const CrudLabels(
      edit: PricingKeys.edit, delete: PricingKeys.delete, duplicate: PricingKeys.duplicateRule,
      activate: PricingKeys.activate, deactivate: PricingKeys.deactivate,
      deleteConfirmationTitle: PricingKeys.deleteTitle, deleteConfirmationMessage: PricingKeys.deleteMessage,
      deactivateConfirmationTitle: PricingKeys.deactivateTitle, deactivateConfirmationMessage: PricingKeys.deactivateMessage,
    ),
  ),
  headerExtras: (slot) => [
    const Align(alignment: AlignmentDirectional.centerStart, child: AppBadge(label: PricingKeys.ruleExperimental)),
    if (slot.state.result?.items.isNotEmpty == true && slot.state.result!.items.every((row) => row.isSystem))
      const AppText(PricingKeys.ruleGeneralEmpty),
  ],
  dataSection: buildPriceRulesDataSection,
);

