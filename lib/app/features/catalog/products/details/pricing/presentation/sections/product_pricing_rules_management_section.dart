import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_table/data_table.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/pricing_rules_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/pricing_rule_editor_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/pricing_rules_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/pricing_rule_table_helpers.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';

class ProductPricingRulesManagementSection extends StatelessWidget {
  const ProductPricingRulesManagementSection({
    super.key,
    required this.productId,
    required this.priceLists,
    required this.applicableRuleIds,
    required this.canManage,
  });

  final int productId;
  final List<ProductPricingPriceList> priceLists;
  final Set<int> applicableRuleIds;
  final bool canManage;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<PricingRulesCubit>()..load(productId: productId),
    child: _PricingRulesManagementBody(
      productId: productId,
      priceLists: priceLists,
      canManage: canManage,
      applicableRuleIds: applicableRuleIds,
    ),
  );
}

class _PricingRulesManagementBody extends StatelessWidget {
  const _PricingRulesManagementBody({
    required this.productId,
    required this.priceLists,
    required this.applicableRuleIds,
    required this.canManage,
  });

  final int productId;
  final List<ProductPricingPriceList> priceLists;
  final Set<int> applicableRuleIds;
  final bool canManage;

  @override
  Widget build(BuildContext context) => BlocBuilder<PricingRulesCubit, PricingRulesState>(
    builder: (context, state) {
      final cubit = context.read<PricingRulesCubit>();
      final rules = state.rules;
      final rows = state.applicableOnly
          ? rules.where((rule) => pricingRuleAppliesToProduct(rule, productId, applicableRuleIds)).toList()
          : rules;
      final gap = context.ui.spacing.md;
      return AppCard(
        child: Padding(
          padding: context.ui.padding.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: AppText(PricingRulesKeys.title, type: AppTextType.titleMedium)),
                  if (!canManage) const AppBadge(label: PricingRulesKeys.readOnly),
                  if (canManage)
                    AppButton(
                      PricingRulesKeys.add,
                      onPressed: state.saving ? null : () => showPricingRuleEditor(
                        context,
                        priceLists: priceLists,
                        productId: productId,
                      ),
                    )
                  else
                    Tooltip(
                      message: PricingRulesKeys.readOnly.tr(context: context),
                      child: const AppButton(PricingRulesKeys.add, onPressed: null),
                    ),
                ],
              ),
              SizedBox(height: gap),
              Wrap(
                spacing: context.ui.spacing.sm,
                children: [
                  AppButton(
                    PricingRulesKeys.allRules,
                    variant: state.applicableOnly ? AppButtonVariant.outlined : AppButtonVariant.secondary,
                    onPressed: () => cubit.setApplicableOnly(false),
                  ),
                  AppButton(
                    PricingRulesKeys.applicableOnly,
                    variant: state.applicableOnly ? AppButtonVariant.secondary : AppButtonVariant.outlined,
                    onPressed: () => cubit.setApplicableOnly(true),
                  ),
                ],
              ),
              SizedBox(height: gap),
              if (state.failure != null)
                AppButton(PricingRulesKeys.loadFailed, variant: AppButtonVariant.outlined, onPressed: cubit.refresh),
              AppDataView<PricingRule>(
                columns: [
                  DataTableColumn(
                    labelKey: PricingRulesKeys.ruleName,
                    priority: DataTableColumnPriority.primary,
                    flex: 2,
                    cellBuilder: (context, rule) => Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: context.ui.spacing.xs,
                      runSpacing: context.ui.spacing.xs,
                      children: [
                        if (rule.isSystem) const AppIcon(AppIcons.lock),
                        AppText.raw(rule.name, maxLines: 2),
                        if (pricingRuleAppliesToProduct(rule, productId, applicableRuleIds))
                          AppBadge(label: PricingRulesKeys.applies, tone: AppBadgeTone.success, size: AppBadgeSize.small),
                      ],
                    ),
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
                            size: AppBadgeSize.small,
                          ),
                      ],
                    ),
                  ),
                  DataTableColumn(
                    labelKey: PricingRulesKeys.targets,
                    cellBuilder: (context, rule) => AppText.raw(
                      pricingRuleTargetSummary(context, rule),
                      maxLines: 2,
                    ),
                  ),
                  DataTableColumn(
                    labelKey: PricingRulesKeys.priority,
                    cellBuilder: (context, rule) => rule.isForced
                        ? const AppBadge(label: PricingRulesKeys.priorityMandatory, tone: AppBadgeTone.warning)
                        : AppText.raw(rule.priority.toString()),
                  ),
                  DataTableColumn(
                    labelKey: PricingRulesKeys.status,
                    cellBuilder: (context, rule) => AppBadge(
                      label: switch (rule.status) {
                        'active' => PricingRulesKeys.active,
                        'disabled' => PricingRulesKeys.disabled,
                        _ => PricingRulesKeys.draft,
                      },
                      tone: rule.status == 'active' ? AppBadgeTone.success : AppBadgeTone.neutral,
                    ),
                  ),
                  DataTableColumn(
                    labelKey: PricingRulesKeys.validity,
                    cellBuilder: (context, rule) => AppText.raw(
                      rule.validFrom == null && rule.validTo == null
                          ? PricingRulesKeys.noDates.tr(context: context)
                          : '${rule.validFrom?.toIso8601String().split('T').first ?? PricingRulesKeys.notAvailable.tr(context: context)} – ${rule.validTo?.toIso8601String().split('T').first ?? PricingRulesKeys.notAvailable.tr(context: context)}',
                    ),
                  ),
                ],
                rows: rows,
                rowId: (rule) => rule.id,
                loading: state.loading,
                emptyState: const AppEmptyState(
                  icon: AppIcons.products,
                  titleKey: PricingRulesKeys.empty,
                  descriptionKey: PricingRulesKeys.emptyDescription,
                ),
                rowActionsBuilder: (context, rule) => rule.isSystem
                    ? const SizedBox.shrink()
                    : AppRowActions(
                        primary: [
                          AppRowAction(
                            icon: AppIcons.edit,
                            labelKey: PricingRulesKeys.edit,
                            onPressed: canManage && !state.saving
                                ? () => showPricingRuleEditor(
                                      context,
                                      priceLists: priceLists,
                                      productId: productId,
                                      rule: rule,
                                    )
                                : null,
                          ),
                        ],
                        overflow: [
                          AppRowAction(
                            icon: AppIcons.copy,
                            labelKey: PricingRulesKeys.duplicate,
                            onPressed: canManage && !state.saving
                                ? () => showPricingRuleEditor(
                                      context,
                                      priceLists: priceLists,
                                      productId: productId,
                                      rule: rule,
                                      duplicate: true,
                                    )
                                : null,
                          ),
                          AppRowAction(
                            icon: rule.status == 'active' ? AppIcons.block : AppIcons.restore,
                            labelKey: rule.status == 'active' ? PricingRulesKeys.disabled : PricingRulesKeys.active,
                            onPressed: canManage && !state.saving
                                ? () => cubit.setStatus(
                                      rule,
                                      rule.status == 'active' ? 'disabled' : 'active',
                                    )
                                : null,
                          ),
                          AppRowAction(
                            icon: AppIcons.delete,
                            labelKey: PricingRulesKeys.delete,
                            onPressed: canManage && !state.saving
                                ? () async {
                                    final confirmed = await showConfirmDialog(
                                      context,
                                      titleKey: PricingRulesKeys.deleteTitle,
                                      messageKey: PricingRulesKeys.deleteConfirm,
                                      confirmLabelKey: PricingRulesKeys.delete,
                                    );
                                    if (confirmed && context.mounted) await cubit.delete(rule);
                                  }
                                : null,
                          ),
                        ],
                      )
              ),
            ],
          ),
        ),
      );
    },
  );
}

