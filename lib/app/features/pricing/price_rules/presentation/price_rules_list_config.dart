import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/list_query_stats.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stats_bar/stat_item.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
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

CrudListConfig<
  PriceRule,
  PriceRuleQuery,
  PriceRuleListCubit,
  PriceRuleMutatedEffect
>
get priceRulesListConfig => CrudListConfig(
  screenId: 'pricing.priceRules',
  titleKey: PricingKeys.titleRules,
  manageAccess: Permissions.pricing.manage,
  capabilities: const CrudCapabilities(duplicate: false, bulkSelection: false),
  searchHintKey: PricingKeys.searchRules,
  addLabelKey: PricingKeys.addRule,
  createCubit: () => sl<PriceRuleListCubit>(),
  rowId: (row) => row.id,
  itemLabel: (row) => row.name,
  sort: CrudSortConfig<PriceRuleQuery, PriceRuleListCubit>(
    options: const [
      FilterBarSortOption(key: 'priority', label: PricingKeys.priority),
      FilterBarSortOption(key: 'name', label: PricingKeys.entityName),
    ],
    maxSorts: 1,
    current: (q) => [
      if (q.sort != null) FilterBarSort(q.sort!.name, q.ascending),
    ],
    tableKey: (q) => q.sort?.name,
    tableAscending: (q) => q.ascending,
    apply: (cubit, sorts) => cubit.setSort(
      sorts.firstOrNull?.key,
      sorts.firstOrNull?.ascending ?? true,
    ),
    applyTable: (cubit, sort) => cubit.setSort(sort.key, sort.ascending),
  ),
  statsBuilder: (slot) {
    final q = slot.state.query;
    return ListQueryStats<PriceRuleStatusFilter>(
      requestKey: (
        slot.cubit,
        q.copyWith(status: PriceRuleStatusFilter.all, page: 1, pageSize: 1),
      ),
      selected: q.status,
      refreshing: slot.state.isRefreshing,
      items: const [
        StatItem(
          labelKey: PricingKeys.ruleDraft,
          value: null,
          icon: AppIcons.edit,
          tone: AppBadgeTone.warning,
          filter: PriceRuleStatusFilter.draft,
        ),
        StatItem(
          labelKey: PricingKeys.active,
          value: null,
          icon: AppIcons.check,
          tone: AppBadgeTone.success,
          filter: PriceRuleStatusFilter.active,
        ),
        StatItem(
          labelKey: PricingKeys.inactive,
          value: null,
          icon: AppIcons.close,
          tone: AppBadgeTone.neutral,
          filter: PriceRuleStatusFilter.disabled,
        ),
      ],
      loadCounts: () => slot.cubit.countByStatus(q),
      onSelected: (status) => slot.cubit.setStatus(
        q.status == status ? PriceRuleStatusFilter.all : status,
      ),
    );
  },
  filterControls: (slot) => [
    PriceRulePriceListFilter(query: slot.state.query, cubit: slot.cubit),
    CoreEntityPickerField<PriceRuleStatusFilter>(
      label: PricingKeys.status.tr(context: slot.context),
      hint: PricingKeys.all.tr(context: slot.context),
      options: [
        AppEntityOption(
          value: PriceRuleStatusFilter.draft,
          label: PricingKeys.ruleDraft.tr(context: slot.context),
        ),
        AppEntityOption(
          value: PriceRuleStatusFilter.active,
          label: PricingKeys.active.tr(context: slot.context),
        ),
        AppEntityOption(
          value: PriceRuleStatusFilter.disabled,
          label: PricingKeys.inactive.tr(context: slot.context),
        ),
      ],
      selected: slot.state.query.status == PriceRuleStatusFilter.all
          ? const []
          : [slot.state.query.status],
      onChanged: (values) =>
          slot.cubit.setStatus(values.firstOrNull ?? PriceRuleStatusFilter.all),
    ),
  ],
  activeFilters: (slot) => [
    if (slot.state.query.search.trim().isNotEmpty)
      FilterBarFilter(
        id: FilterBar.searchFilterId,
        label: PricingKeys.searchRules,
        value: slot.state.query.search,
        onRemove: () => slot.cubit.searchChanged(''),
      ),
    if (slot.state.query.priceListId != null)
      FilterBarFilter(
        id: 'priceList',
        label: PricingKeys.priceList,
        value: slot.state.query.priceListName ?? '',
        onRemove: () => slot.cubit.setPriceList(null, null),
      ),
    if (slot.state.query.status != PriceRuleStatusFilter.all)
      FilterBarFilter(
        id: 'status',
        label: PricingKeys.status,
        value: switch (slot.state.query.status) {
          PriceRuleStatusFilter.draft => PricingKeys.ruleDraft.tr(
            context: slot.context,
          ),
          PriceRuleStatusFilter.active => PricingKeys.active.tr(
            context: slot.context,
          ),
          PriceRuleStatusFilter.disabled => PricingKeys.inactive.tr(
            context: slot.context,
          ),
          PriceRuleStatusFilter.all => PricingKeys.all.tr(
            context: slot.context,
          ),
        },
        onRemove: () => slot.cubit.setStatus(PriceRuleStatusFilter.all),
      ),
  ],
  // A single crumb would only repeat the page title.
  breadcrumb: (context) => const AppBreadcrumb(items: []),
  flows: CrudFlowsConfig<PriceRule, PriceRuleListCubit>(
    showEditor: (context, {item, duplicate = false}) async =>
        await showPriceRuleEditor(context, item: item, duplicate: duplicate) !=
        null,
    onSaved: (cubit, {required isNew}) => cubit.onSaved(isNew: isNew),
    itemLabel: (row) => row.name,
    delete: (cubit, row) => cubit.delete(row),
    activate: (cubit, row) => cubit.setActive(row, true),
    deactivate: (cubit, row) => cubit.setActive(row, false),
    isActive: (row) => row.isActive,
    canDelete: (row) => !row.isSystem,
    deleteDisabledReasonKey: PricingKeys.ruleDeleteBlocked,
    labels: const CrudLabels(
      edit: PricingKeys.edit,
      delete: PricingKeys.delete,
      duplicate: PricingKeys.duplicateRule,
      activate: PricingKeys.activate,
      deactivate: PricingKeys.deactivate,
      deleteConfirmationTitle: PricingKeys.deleteTitle,
      deleteConfirmationMessage: PricingKeys.deleteMessage,
      deactivateConfirmationTitle: PricingKeys.deactivateTitle,
      deactivateConfirmationMessage: PricingKeys.deactivateMessage,
    ),
  ),
  headerExtras: (slot) => [
    const Align(
      alignment: AlignmentDirectional.centerStart,
      child: AppBadge(label: PricingKeys.ruleExperimental),
    ),
    if (slot.state.result?.totalCount == 1 &&
        slot.state.result!.items.length == 1 &&
        slot.state.result!.items.single.isSystem)
      const AppText(PricingKeys.ruleGeneralEmpty),
    if (slot.cubit.priceListNamesFailure != null)
      AppText(slot.cubit.priceListNamesFailure!.messageKey),
  ],
  dataSection: buildPriceRulesDataSection,
);
