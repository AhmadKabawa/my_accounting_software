import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_data_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_labels.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule_query.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_list_cubit.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_editor_launcher.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';

Widget buildPriceRulesDataSection(
  CrudDataContext<PriceRule, PriceRuleQuery, PriceRuleListCubit> data,
) => CrudDataSection<PriceRule, PriceRuleQuery, PriceRuleListCubit>(
  data: data,
  columns: [
    DataTableColumn(
      labelKey: PricingKeys.priority,
      sortKey: 'priority',
      numeric: true,
      priority: DataTableColumnPriority.primary,
      cellBuilder: (_, row) => AppText.raw(row.priority.toString()),
    ),
    DataTableColumn(
      labelKey: PricingKeys.entityName,
      sortKey: 'name',
      priority: DataTableColumnPriority.primary,
      cellBuilder: (context, row) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText.raw(row.name),
          AppText.raw(row.code),
          Wrap(
            spacing: 6,
            children: [
              if (row.isSystem)
                const AppBadge(
                  label: PricingKeys.ruleSystem,
                  icon: AppIcons.lock,
                ),
              if (row.isForced) const AppBadge(label: PricingKeys.ruleForced),
            ],
          ),
        ],
      ),
    ),
    DataTableColumn(
      labelKey: PricingKeys.scope,
      priority: DataTableColumnPriority.secondary,
      cellBuilder: (context, row) => AppText.raw(_scopeSummary(context, row)),
    ),
    DataTableColumn(
      labelKey: PricingKeys.priceList,
      priority: DataTableColumnPriority.secondary,
      cellBuilder: (context, row) => row.priceListIds.isEmpty
          ? const AppText(PricingKeys.notAvailable)
          : Wrap(
              spacing: 6,
              runSpacing: 6,
              children: row.priceListIds
                  .map(
                    (id) => Chip(
                      label: AppText.raw(
                        context.read<PriceRuleListCubit>().priceListLabel(id),
                      ),
                    ),
                  )
                  .toList(),
            ),
    ),
  ],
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
  statusColumn: CrudStatusColumnConfig<PriceRule>(
    labelKey: PricingKeys.status,
    isActive: (row) => row.isSystem ? true : row.isActive,
    badgeBuilder: (_, row) => AppBadge(label: _statusKey(row.status)),
    canToggleStatus: (row) => !row.isSystem,
  ),
  cardBuilder: (context, row) => _card(context, row),
  gridBuilder: (context, row) => _card(context, row),
  onRowTap: (row) {
    final context = data.context;
    if (context == null) return;
    final canManage = context.read<AccessCubit>().can(
      Permissions.pricing.manage,
    );
    showPriceRuleEditor(context, item: row, readOnly: !canManage);
  },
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
    AppText.raw(row.code),
    Wrap(
      spacing: 6,
      children: [
        if (row.isSystem)
          const AppBadge(label: PricingKeys.ruleSystem, icon: AppIcons.lock),
        if (row.isForced) const AppBadge(label: PricingKeys.ruleForced),
      ],
    ),
    AppText.raw(
      '${row.targetsCount} ${PricingKeys.targets.tr(context: context)} · ${row.linesCount} ${PricingKeys.priceLines.tr(context: context)}',
    ),
    AppText.raw(_scopeSummary(context, row)),
    if (row.priceListIds.isEmpty)
      const AppText(PricingKeys.notAvailable)
    else
      Wrap(
        spacing: 6,
        children: row.priceListIds
            .map(
              (id) => Chip(
                label: AppText.raw(
                  context.read<PriceRuleListCubit>().priceListLabel(id),
                ),
              ),
            )
            .toList(),
      ),
    AppBadge(label: _statusKey(row.status)),
  ],
);

AppKey _statusKey(String status) => switch (status) {
  'draft' => PricingKeys.ruleDraft,
  'active' => PricingKeys.active,
  _ => PricingKeys.inactive,
};

String _scopeSummary(BuildContext context, PriceRule row) {
  if (row.targetsCount == 0) return PricingKeys.allScope.tr(context: context);
  return row.scopeLabels
      .map((label) {
        final match = RegExp(r'^([a-z_]+) \((\d+)\)$').firstMatch(label);
        if (match == null) return label;
        final key = switch (match.group(1)) {
          'product' => PricingKeys.product,
          'category' => PricingKeys.category,
          'brand' => PricingKeys.brand,
          'product_type' => PricingKeys.productType,
          'tag' => PricingKeys.tag,
          _ => null,
        };
        return key == null
            ? label
            : '${match.group(2)!} ${key.tr(context: context)}';
      })
      .join(' · ');
}
