import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/pricing_rules_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/pricing_rule_table_helpers.dart';

List<DataTableColumn<PricingRule>> buildPricingRuleTableColumns({
  required int productId,
  required Set<int> applicableRuleIds,
  List<ProductRuleAssignment> assignments = const [],
  List<ProductPricingPriceList> priceLists = const [],
}) {
  final assignmentById = {
    for (final assignment in assignments) assignment.ruleId: assignment,
  };
  return [
    DataTableColumn(
      labelKey: PricingRulesKeys.ruleName,
      priority: DataTableColumnPriority.primary,
      flex: 2,
      cellBuilder: (context, rule) {
        final assignment = assignmentById[rule.id];
        final winningListNames = priceLists
            .where(
              (list) =>
                  assignment?.winningPriceListIds.contains(list.id) ?? false,
            )
            .map((list) => list.name)
            .join(
              Localizations.localeOf(context).languageCode == 'ar'
                  ? '، '
                  : ', ',
            );
        return Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: context.ui.spacing.xs,
          runSpacing: context.ui.spacing.xs,
          children: [
            if (rule.isSystem) const AppIcon(AppIcons.lock),
            AppText.raw(rule.name, maxLines: 2),
            if (pricingRuleAppliesToProduct(rule, productId, applicableRuleIds))
              const AppBadge(
                label: PricingRulesKeys.applies,
                tone: AppBadgeTone.success,
                size: AppBadgeSize.small,
              ),
            if (assignment != null && assignment.matchedVia.isEmpty)
              const AppBadge(
                label: PricingRulesKeys.generalRule,
                tone: AppBadgeTone.info,
                size: AppBadgeSize.small,
              ),
            if (assignment != null &&
                assignment.matchedVia.isNotEmpty &&
                !assignment.hasDirectTarget)
              const AppBadge(
                label: PricingRulesKeys.inherited,
                tone: AppBadgeTone.info,
                size: AppBadgeSize.small,
              ),
            if (assignment != null &&
                !assignment.hasDirectTarget &&
                assignment.matchedVia.isNotEmpty)
              AppBadge(
                label: ProductPricingKeys.ruleMatchedVia,
                labelArgs: {'targets': assignment.matchedVia.join(', ')},
                tone: AppBadgeTone.info,
                size: AppBadgeSize.small,
              ),
            if (winningListNames.isNotEmpty)
              AppBadge(
                label: ProductPricingKeys.ruleWinningLists,
                labelArgs: {'lists': winningListNames},
                tone: AppBadgeTone.warning,
                size: AppBadgeSize.small,
              ),
          ],
        );
      },
    ),
    DataTableColumn(
      labelKey: PricingRulesKeys.lists,
      flex: 2,
      cellBuilder: (context, rule) => Wrap(
        spacing: context.ui.spacing.xs,
        runSpacing: context.ui.spacing.xs,
        children: [
          for (final line in rule.lines)
            AppBadge(
              label: PricingRulesKeys.listChip,
              labelArgs: {
                'name': line.priceListName,
                'percentage': line.percentage.toString(),
              },
              tone:
                  assignmentById[rule.id]?.winningPriceListIds.contains(
                        line.priceListId,
                      ) ==
                      true
                  ? AppBadgeTone.warning
                  : AppBadgeTone.neutral,
              size: AppBadgeSize.small,
            ),
        ],
      ),
    ),
    DataTableColumn(
      labelKey: PricingRulesKeys.percentage,
      cellBuilder: (context, rule) => AppText.raw(
        rule.lines.map((line) => '${line.percentage}%').join('، '),
        maxLines: 2,
      ),
    ),
    DataTableColumn(
      labelKey: PricingRulesKeys.targets,
      cellBuilder: (context, rule) =>
          AppText.raw(pricingRuleTargetSummary(context, rule), maxLines: 2),
    ),
    DataTableColumn(
      labelKey: PricingRulesKeys.priority,
      cellBuilder: (context, rule) => rule.isForced
          ? const AppBadge(
              label: PricingRulesKeys.priorityMandatory,
              tone: AppBadgeTone.warning,
            )
          : AppText.raw(rule.priority.toString()),
    ),
    DataTableColumn(
      labelKey: PricingRulesKeys.status,
      cellBuilder: (context, rule) => AppBadge(
        label: pricingRuleStatusKey(rule.status),
        tone: rule.status == 'active'
            ? AppBadgeTone.success
            : AppBadgeTone.neutral,
      ),
    ),
    DataTableColumn(
      labelKey: PricingRulesKeys.validity,
      cellBuilder: (context, rule) =>
          AppText.raw(pricingRuleValidityText(context, rule)),
    ),
  ];
}

Widget buildPricingRuleCardContent(
  BuildContext context,
  PricingRule rule, {
  required int productId,
  required Set<int> applicableRuleIds,
}) {
  final gap = context.ui.spacing.sm;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: gap,
        runSpacing: gap,
        children: [
          if (rule.isSystem) const AppIcon(AppIcons.lock),
          AppText.raw(rule.name, maxLines: 2),
          if (pricingRuleAppliesToProduct(rule, productId, applicableRuleIds))
            const AppBadge(
              label: PricingRulesKeys.applies,
              tone: AppBadgeTone.success,
            ),
        ],
      ),
      SizedBox(height: gap),
      Wrap(
        spacing: context.ui.spacing.xs,
        runSpacing: context.ui.spacing.xs,
        children: [
          for (final line in rule.lines)
            AppBadge(
              label: PricingRulesKeys.listChip,
              labelArgs: {
                'name': line.priceListName,
                'percentage': line.percentage.toString(),
              },
              size: AppBadgeSize.small,
            ),
          if (rule.isForced)
            const AppBadge(
              label: PricingRulesKeys.priorityMandatory,
              tone: AppBadgeTone.warning,
            )
          else
            AppBadge(
              label: PricingRulesKeys.priorityNumber,
              labelArgs: {'value': rule.priority.toString()},
            ),
          AppBadge(
            label: pricingRuleStatusKey(rule.status),
            tone: rule.status == 'active'
                ? AppBadgeTone.success
                : AppBadgeTone.neutral,
          ),
        ],
      ),
      SizedBox(height: gap),
      AppText.raw(pricingRuleTargetSummary(context, rule), maxLines: 2),
      SizedBox(height: gap),
      AppText.raw(pricingRuleValidityText(context, rule), maxLines: 2),
    ],
  );
}

AppKey pricingRuleStatusKey(String status) => switch (status) {
  'active' => PricingRulesKeys.active,
  'disabled' => PricingRulesKeys.disabled,
  _ => PricingRulesKeys.draft,
};

String pricingRuleValidityText(BuildContext context, PricingRule rule) =>
    rule.validFrom == null && rule.validTo == null
    ? PricingRulesKeys.noDates.tr(context: context)
    : '${rule.validFrom?.toIso8601String().split('T').first ?? PricingRulesKeys.notAvailable.tr(context: context)} – ${rule.validTo?.toIso8601String().split('T').first ?? PricingRulesKeys.notAvailable.tr(context: context)}';
