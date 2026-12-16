import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/pricing_rules_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/dialogs/pricing_rule_editor_dialog.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/pricing_rules_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/pricing_rule_table_presentation.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/pricing_rule_table_helpers.dart';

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
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppText(
                    PricingRulesKeys.title,
                    type: AppTextType.titleMedium,
                  ),
                  if (!canManage)
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: const AppBadge(label: PricingRulesKeys.readOnly),
                    ),
                  SizedBox(height: context.ui.spacing.sm),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: canManage
                        ? AppButton(
                            PricingRulesKeys.add,
                            onPressed: state.saving
                                ? null
                                : () => _showPricingRulePicker(
                                      context,
                                      rules: rules,
                                      priceLists: priceLists,
                                      productId: productId,
                                    ),
                          )
                        : Tooltip(
                            message: PricingRulesKeys.readOnly.tr(context: context),
                            child: const AppButton(
                              PricingRulesKeys.add,
                              onPressed: null,
                            ),
                          ),
                  ),
                ],
              ),
              SizedBox(height: gap),
              AppChipSelect<String>(
                multiple: false,
                options: [
                  AppChipOption(
                    value: 'applicable',
                    label: PricingRulesKeys.applicableOnly.tr(context: context),
                  ),
                  AppChipOption(
                    value: 'all',
                    label: PricingRulesKeys.allRules.tr(context: context),
                  ),
                ],
                selected: {state.applicableOnly ? 'applicable' : 'all'},
                onChanged: (values) =>
                    cubit.setApplicableOnly(values.contains('applicable')),
              ),
              SizedBox(height: gap),
              if (state.failure != null)
                AppButton(PricingRulesKeys.loadFailed, variant: AppButtonVariant.outlined, onPressed: cubit.refresh),
              AppDataView<PricingRule>(
                columns: buildPricingRuleTableColumns(
                  productId: productId,
                  applicableRuleIds: applicableRuleIds,
                ),
                cardBuilder: (context, rule) => buildPricingRuleCardContent(
                  context,
                  rule,
                  productId: productId,
                  applicableRuleIds: applicableRuleIds,
                ),
                rows: rows,
                rowId: (rule) => rule.id,
                loading: state.loading,
                emptyState: const AppEmptyState(
                  icon: AppIcons.products,
                  titleKey: PricingRulesKeys.empty,
                  descriptionKey: PricingRulesKeys.emptyDescription,
                ),
                rowActionsBuilder: canManage
                    ? (context, rule) => rule.isSystem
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
                    : null,
              ),
            ],
          ),
        ),
      );
    },
  );
}


enum _PricingRulePickerAction { apply, completeMissing, newRule }

class _PricingRulePickerResult {
  const _PricingRulePickerResult(this.action, {this.rule});
  final _PricingRulePickerAction action;
  final PricingRule? rule;
}

Future<void> _showPricingRulePicker(
  BuildContext context, {
  required List<PricingRule> rules,
  required List<ProductPricingPriceList> priceLists,
  required int productId,
}) async {
  final search = TextEditingController();
  var selectedId = rules.isEmpty ? null : rules.first.id;
  final result = await showDialog<_PricingRulePickerResult>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) {
        final query = search.text.trim().toLowerCase();
        final visible = rules.where((rule) =>
          query.isEmpty ||
          rule.name.toLowerCase().contains(query) ||
          rule.code.toLowerCase().contains(query),
        ).toList(growable: false);
        final selected = rules.where((rule) => rule.id == selectedId).firstOrNull;
        return AlertDialog(
          title: Text(PricingRulesKeys.add.tr(context: dialogContext)),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: search,
                  decoration: InputDecoration(
                    labelText: PricingRulesKeys.searchRules.tr(context: dialogContext),
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (_) => setDialogState(() {}),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 280,
                  child: visible.isEmpty
                      ? Center(child: Text(PricingRulesKeys.empty.tr(context: dialogContext)))
                      : ListView(
                          children: [
                            for (final rule in visible)
                              RadioListTile<int>(
                                value: rule.id,
                                groupValue: selectedId,
                                title: Text(rule.name),
                                subtitle: Text(rule.code),
                                onChanged: (value) => setDialogState(() => selectedId = value),
                              ),
                          ],
                        ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(
                const _PricingRulePickerResult(_PricingRulePickerAction.newRule),
              ),
              child: Text(PricingRulesKeys.add.tr(context: dialogContext)),
            ),
            TextButton(
              onPressed: selected == null
                  ? null
                  : () => Navigator.of(dialogContext).pop(
                      _PricingRulePickerResult(
                        _PricingRulePickerAction.completeMissing,
                        rule: selected,
                      ),
                    ),
              child: Text(PricingRulesKeys.completeMissing.tr(context: dialogContext)),
            ),
            TextButton(
              onPressed: selected == null
                  ? null
                  : () => Navigator.of(dialogContext).pop(
                      _PricingRulePickerResult(
                        _PricingRulePickerAction.apply,
                        rule: selected,
                      ),
                    ),
              child: Text(PricingRulesKeys.apply.tr(context: dialogContext)),
            ),
          ],
        );
      },
    ),
  );
  search.dispose();
  if (result == null || !context.mounted) return;
  if (result.action == _PricingRulePickerAction.newRule) {
    await showPricingRuleEditor(
      context,
      priceLists: priceLists,
      productId: productId,
    );
    return;
  }
  final selectedRule = result.rule;
  if (selectedRule == null) return;
  // Applying an existing rule creates a product-scoped copy. This preserves
  // shared/system rules and lets the editor complete missing list/target data.
  await showPricingRuleEditor(
    context,
    priceLists: priceLists,
    productId: productId,
    rule: selectedRule,
    duplicate: true,
    applyToProduct: true,
    completeMissing: result.action == _PricingRulePickerAction.completeMissing,
  );
}
