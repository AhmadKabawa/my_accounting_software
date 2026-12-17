part of 'product_pricing_rules_management_section.dart';

class _PricingRulesManagementBodyState
    extends State<_PricingRulesManagementBody> {
  int? _selectedRuleId;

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
          final rows = rules
              .where((rule) => assignmentById.containsKey(rule.id))
              .toList();
          // Only rules assigned to this product are shown, including inherited and general rules.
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
              padding: EdgeInsets.all(context.ui.spacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppText(
                        PricingRulesKeys.title,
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
                                    : () => this._addNewRule(context, cubit, rules),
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
                    CatalogEntityPickerCubitField<int>(
                      options: [
                        for (final rule in linkable)
                          AppEntityOption<int>(
                            value: rule.id,
                            label: rule.name,
                            subtitle: rule.code,
                          ),
                      ],
                      selected: _selectedRuleId == null
                          ? const []
                          : [_selectedRuleId!],
                      label: PricingRulesKeys.searchRules.tr(context: context),
                      clearable: false,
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
                            : () => this._linkRule(
                                  context,
                                  cubit,
                                  _selectedRuleId!,
                                ),
                      ),
                    ),
                  ],
                  SizedBox(height: gap),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const AppBadge(
                        label: PricingRulesKeys.applicableOnly,
                        tone: AppBadgeTone.info,
                      ),
                      AppButton(
                        PricingRulesKeys.openRulesScreen,
                        variant: AppButtonVariant.outlined,
                        onPressed: () =>
                            context.push(PricingRoutes.priceRules.path),
                      ),
                    ],
                  ),
                  SizedBox(height: gap),
                  if (state.failure != null)
                    AppButton(
                      PricingRulesKeys.loadFailed,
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
                          .join(Localizations.localeOf(context).languageCode == 'ar' ? '، ' : ', ');
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          buildPricingRuleCardContent(
                            context,
                            rule,
                            productId: widget.productId,
                            applicableRuleIds: widget.applicableRuleIds,
                          ),
                          Wrap(
                            spacing: context.ui.spacing.xs,
                            runSpacing: context.ui.spacing.xs,
                            children: [
                              if (rule.isSystem)
                                const AppBadge(
                                  label: PricingRulesKeys.system,
                                  tone: AppBadgeTone.warning,
                                  size: AppBadgeSize.small,
                                ),
                              if (assignment != null &&
                                  assignment.matchedVia.isEmpty)
                                const AppBadge(
                                  label: PricingRulesKeys.general,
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
                              if (assignment?.hasDirectTarget == true)
                                const AppBadge(
                                  label: PricingRulesKeys.applies,
                                  tone: AppBadgeTone.success,
                                  size: AppBadgeSize.small,
                                ),
                              if (assignment != null &&
                                  assignment.matchedVia.isNotEmpty)
                                AppBadge(
                                  label: ProductPricingKeys.ruleMatchedVia,
                                  labelArgs: {
                                    'targets': assignment.matchedVia.join(
                                      Localizations.localeOf(context).languageCode == 'ar' ? '، ' : ', ',
                                    ),
                                  },
                                  tone: assignment.hasDirectTarget
                                      ? AppBadgeTone.success
                                      : AppBadgeTone.info,
                                  size: AppBadgeSize.small,
                                ),
                              if (assignment != null && winningLists.isNotEmpty)
                                AppBadge(
                                  label: ProductPricingKeys.ruleWinningLists,
                                  labelArgs: {'lists': winningLists},
                                  tone: AppBadgeTone.warning,
                                  size: AppBadgeSize.small,
                                ),
                            ],
                          ),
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
                                  icon: AppIcons.undo,
                                  labelKey: PricingRulesKeys.removeTarget,
                                  onPressed: state.saving
                                      ? null
                                      : () => this._removeDirectTarget(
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