import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/contracts/pricing/pricing_rule_target_actions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/navigation/product_price_rule_editor.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_row_actions/app_row_actions.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_data_view/app_data_view.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rule.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/pricing_rules_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/pricing_rules_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/pricing_rule_table_presentation.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_panel_keys.dart';

class ProductPricingRulesManagementSection extends StatelessWidget {
  const ProductPricingRulesManagementSection({
    super.key,
    required this.productId,
    required this.priceLists,
    required this.applicableRuleIds,
    required this.assignments,
    required this.canManage,
  });

  final int productId;
  final List<ProductPricingPriceList> priceLists;
  final Set<int> applicableRuleIds;
  final List<ProductRuleAssignment> assignments;
  final bool canManage;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<PricingRulesCubit>()..load(productId: productId),
    child: _PricingRulesManagementBody(
      productId: productId,
      priceLists: priceLists,
      applicableRuleIds: applicableRuleIds,
      assignments: assignments,
      canManage: canManage,
    ),
  );
}

class _PricingRulesManagementBody extends StatefulWidget {
  const _PricingRulesManagementBody({
    required this.productId,
    required this.priceLists,
    required this.applicableRuleIds,
    required this.assignments,
    required this.canManage,
  });

  final int productId;
  final List<ProductPricingPriceList> priceLists;
  final Set<int> applicableRuleIds;
  final List<ProductRuleAssignment> assignments;
  final bool canManage;

  @override
  State<_PricingRulesManagementBody> createState() =>
      _PricingRulesManagementBodyState();
}

class _PricingRulesManagementBodyState
    extends State<_PricingRulesManagementBody> {
  int? _selectedRuleId;

  Future<void> _linkRule(
    BuildContext context,
    PricingRulesCubit cubit,
    int ruleId,
  ) async {
    final result = await sl<PricingRuleTargetActions>().addRuleTarget(
      ruleId,
      'product',
      widget.productId,
    );
    if (!context.mounted) return;
    await result.fold<Future<void>>(
      (failure) async => MessageViewWidgets.showMessage(
        context,
        messageKey: failure.messageKey,
        type: MessageType.error,
      ),
      (_) async {
        setState(() => _selectedRuleId = null);
        await cubit.refresh();
        if (context.mounted) {
          MessageViewWidgets.showMessage(
            context,
            messageKey: PricingRulesKeys.apply,
            type: MessageType.success,
          );
        }
      },
    );
  }

  Future<void> _removeDirectTarget(
    BuildContext context,
    PricingRulesCubit cubit,
    PricingRule rule,
  ) async {
    final actions = sl<PricingRuleTargetActions>();
    final canRemove = await actions.canRemoveProductTarget(
      rule.id,
      widget.productId,
    );
    if (!context.mounted) return;
    final allowed = canRemove.fold((failure) {
      MessageViewWidgets.showMessage(
        context,
        messageKey: failure.messageKey,
        type: MessageType.error,
      );
      return false;
    }, (value) => value);
    if (!allowed) {
      MessageViewWidgets.showMessage(
        context,
        messageKey: SalesUnitsPanelKeys.lastActiveRuleTarget,
        type: MessageType.warning,
      );
      return;
    }
    final result = await actions.removeRuleTarget(
      rule.id,
      'product',
      widget.productId,
    );
    if (!context.mounted) return;
    await result.fold<Future<void>>(
      (failure) async => MessageViewWidgets.showMessage(
        context,
        messageKey: failure.messageKey,
        type: MessageType.error,
      ),
      (_) async => cubit.refresh(),
    );
  }

  Future<void> _addNewRule(
    BuildContext context,
    PricingRulesCubit cubit,
    List<PricingRule> rules,
  ) async {
    if (widget.priceLists.isEmpty) return;
    final list = widget.priceLists.where((item) => item.isDefault).firstOrNull ??
        widget.priceLists.first;
    final priority = rules.fold<int>(
          0,
          (current, rule) => rule.priority > current ? rule.priority : current,
        ) +
        1;
    await sl<ProductPriceRuleEditor>().show(
      context: context,
      productId: widget.productId,
      priceListId: list.id,
      suggestedPriority: priority,
    );
    if (context.mounted) await cubit.refresh();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PricingRulesCubit, PricingRulesState>(
        builder: (context, state) {
          final cubit = context.read<PricingRulesCubit>();
          final rules = state.rules;
          final assignmentById = {
            for (final assignment in widget.assignments)
              assignment.ruleId: assignment,
          };
          final rows = state.applicableOnly
              ? rules
                  .where((rule) => assignmentById.containsKey(rule.id))
                  .toList()
              : rules;
          // Global rules are context-only and deliberately excluded here.
          final linkable = rules
              .where(
                (rule) =>
                    !rule.isSystem &&
                    rule.status == 'active' &&
                    rule.targets.isNotEmpty &&
                    !rule.targets.any(
                      (target) =>
                          target.targetType == 'product' &&
                          target.targetId == widget.productId,
                    ),
              )
              .toList();
          if (_selectedRuleId != null &&
              !linkable.any((rule) => rule.id == _selectedRuleId)) {
            _selectedRuleId = null;
          }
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
                      if (!widget.canManage)
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: const AppBadge(label: PricingRulesKeys.readOnly),
                        ),
                      SizedBox(height: context.ui.spacing.sm),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: widget.canManage
                            ? AppButton(
                                PricingRulesKeys.add,
                                onPressed: state.saving ||
                                        widget.priceLists.isEmpty
                                    ? null
                                    : () => _addNewRule(context, cubit, rules),
                              )
                            : Tooltip(
                                message: PricingRulesKeys.readOnly.tr(
                                  context: context,
                                ),
                                child: const AppButton(
                                  PricingRulesKeys.add,
                                  onPressed: null,
                                ),
                              ),
                      ),
                    ],
                  ),
                  if (widget.canManage) ...[
                    SizedBox(height: gap),
                    AppChipSelect<int>(
                      searchable: true,
                      multiple: false,
                      options: [
                        for (final rule in linkable)
                          AppChipOption(value: rule.id, label: rule.name),
                      ],
                      selected: _selectedRuleId == null
                          ? const {}
                          : {_selectedRuleId!},
                      onChanged: (values) => setState(
                        () => _selectedRuleId = values.firstOrNull,
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: AppButton(
                        PricingRulesKeys.apply,
                        onPressed: state.saving || _selectedRuleId == null
                            ? null
                            : () => _linkRule(
                                  context,
                                  cubit,
                                  _selectedRuleId!,
                                ),
                      ),
                    ),
                  ],
                  SizedBox(height: gap),
                  AppChipSelect<String>(
                    multiple: false,
                    options: [
                      AppChipOption(
                        value: 'applicable',
                        label: PricingRulesKeys.applicableOnly.tr(
                          context: context,
                        ),
                      ),
                      AppChipOption(
                        value: 'all',
                        label: PricingRulesKeys.allRules.tr(
                          context: context,
                        ),
                      ),
                    ],
                    selected: {state.applicableOnly ? 'applicable' : 'all'},
                    onChanged: (values) => cubit.setApplicableOnly(
                      values.contains('applicable'),
                    ),
                  ),
                  SizedBox(height: gap),
                  if (state.failure != null)
                    AppButton(
                      PricingRulesKeys.loadFailed,
                      variant: AppButtonVariant.outlined,
                      onPressed: cubit.refresh,
                    ),
                  AppDataView<PricingRule>(
                    columns: buildPricingRuleTableColumns(
                      productId: widget.productId,
                      applicableRuleIds: widget.applicableRuleIds,
                    ),
                    cardBuilder: (context, rule) {
                      final assignment = assignmentById[rule.id];
                      final winningLists = widget.priceLists
                          .where(
                            (list) =>
                                assignment?.winningPriceListIds.contains(
                                  list.id,
                                ) ??
                                false,
                          )
                          .map((list) => list.name)
                          .join('، ');
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          buildPricingRuleCardContent(
                            context,
                            rule,
                            productId: widget.productId,
                            applicableRuleIds: widget.applicableRuleIds,
                          ),
                          if (assignment != null) ...[
                            AppText.raw(
                              assignment.matchedVia.isEmpty
                                  ? PricingRulesKeys.general.tr(
                                      context: context,
                                    )
                                  : ProductPricingKeys.ruleMatchedVia.tr(
                                      context: context,
                                      namedArgs: {
                                        'targets':
                                            assignment.matchedVia.join('، '),
                                      },
                                    ),
                            ),
                            AppText.raw(
                              ProductPricingKeys.ruleWinningLists.tr(
                                context: context,
                                namedArgs: {
                                  'lists': winningLists.isEmpty
                                      ? ProductPricingKeys.notAvailable.tr(
                                          context: context,
                                        )
                                      : winningLists,
                                },
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                    rows: rows,
                    rowId: (rule) => rule.id,
                    loading: state.loading,
                    emptyState: const AppEmptyState(
                      icon: AppIcons.products,
                      titleKey: PricingRulesKeys.empty,
                      descriptionKey: PricingRulesKeys.emptyDescription,
                    ),
                    rowActionsBuilder: widget.canManage
                        ? (context, rule) {
                            final assignment = assignmentById[rule.id];
                            if (rule.isSystem ||
                                assignment?.hasDirectTarget != true) {
                              return const SizedBox.shrink();
                            }
                            return AppRowActions(
                              primary: [
                                AppRowAction(
                                  icon: AppIcons.link,
                                  labelKey: PricingRulesKeys.removeTarget,
                                  onPressed: state.saving
                                      ? null
                                      : () => _removeDirectTarget(
                                            context,
                                            cubit,
                                            rule,
                                          ),
                                ),
                              ],
                            );
                          }
                        : null,
                  ),
                ],
              ),
            ),
          );
        },
      );
}
