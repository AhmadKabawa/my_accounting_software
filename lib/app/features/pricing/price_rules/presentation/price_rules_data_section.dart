import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_status_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule_query.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_list_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

Widget buildPriceRulesDataSection(CrudDataContext<PriceRule, PriceRuleQuery, PriceRuleListCubit> data) =>
  CrudDataSection<PriceRule, PriceRuleQuery, PriceRuleListCubit>(
    data: data,
    columns: [
      DataTableColumn(labelKey: PricingKeys.priority, sortKey: 'priority', numeric: true,
        priority: DataTableColumnPriority.primary, cellBuilder: (_, row) => AppText.raw(row.priority.toString())),
      DataTableColumn(labelKey: PricingKeys.entityName, sortKey: 'name', priority: DataTableColumnPriority.primary,
        cellBuilder: (_, row) => AppText.raw(row.name)),
      DataTableColumn(labelKey: PricingKeys.calculationMethod, priority: DataTableColumnPriority.secondary,
        cellBuilder: (context, row) => AppText(row.calculationMethod == 'markup' ? PricingKeys.markup : PricingKeys.margin)),
      DataTableColumn(labelKey: PricingKeys.percentage, sortKey: 'percentage', numeric: true,
        priority: DataTableColumnPriority.secondary, cellBuilder: (_, row) => AppText.raw('${row.percentage}%')),
      DataTableColumn(labelKey: PricingKeys.costBasis, priority: DataTableColumnPriority.secondary,
        cellBuilder: (context, row) => AppText(row.costBasis == 'average' ? PricingKeys.average : PricingKeys.lastPurchase)),
      DataTableColumn(labelKey: PricingKeys.scope, priority: DataTableColumnPriority.secondary,
        cellBuilder: (context, row) => AppText.raw(row.scopeType == PricingScopeType.all
          ? PricingKeys.allScope.tr(context: context) : row.scopeLabel)),
      DataTableColumn(labelKey: PricingKeys.priceList, priority: DataTableColumnPriority.secondary,
        cellBuilder: (_, row) => AppText.raw(row.priceListName ?? row.targetCurrencyCode ?? PricingKeys.notAvailable.tr(context: context))),
    ],
    labels: const CrudLabels(
      edit: PricingKeys.edit, delete: PricingKeys.delete, duplicate: PricingKeys.duplicateRule,
      activate: PricingKeys.activate, deactivate: PricingKeys.deactivate,
      deleteConfirmationTitle: PricingKeys.deleteTitle,
      deleteConfirmationMessage: PricingKeys.deleteMessage,
      deactivateConfirmationTitle: PricingKeys.deactivateTitle,
      deactivateConfirmationMessage: PricingKeys.deactivateMessage,
    ),
    statusColumn: CrudStatusColumnConfig<PriceRule>(
      labelKey: PricingKeys.status,
      isActive: (row) => row.isActive,
      badgeBuilder: (_, row) => AppStatusBadge(isActive: row.isActive,
        activeLabel: PricingKeys.active, inactiveLabel: PricingKeys.inactive),
    ),
    cardBuilder: (context, row) => _card(context, row),
    gridBuilder: (context, row) => _card(context, row),
    icon: AppIcons.trendUp,
    emptyTitleKey: PricingKeys.rulesEmpty,
    emptyDescriptionKey: PricingKeys.rulesEmptyDescription,
    noResultsTitleKey: PricingKeys.noResults,
    noResultsDescriptionKey: PricingKeys.noResultsDescription,
  );

Widget _card(BuildContext context, PriceRule row) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    AppText.raw('#${row.priority} · ${row.name}'),
    AppText.raw('${(row.calculationMethod == 'markup' ? PricingKeys.markup : PricingKeys.margin).tr(context: context)} · ${row.percentage}%'),
    AppText.raw(row.scopeType == PricingScopeType.all ? PricingKeys.allScope.tr(context: context) : row.scopeLabel),
    AppText(row.costBasis == 'average' ? PricingKeys.average : PricingKeys.lastPurchase),
    AppText.raw(row.priceListName ?? PricingKeys.notAvailable.tr(context: context)),
    AppStatusBadge(isActive: row.isActive, activeLabel: PricingKeys.active, inactiveLabel: PricingKeys.inactive),
  ],
);
