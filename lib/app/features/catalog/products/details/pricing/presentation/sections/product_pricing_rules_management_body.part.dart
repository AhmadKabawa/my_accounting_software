part of 'product_pricing_rules_management_section.dart';

class _PricingRulesManagementBodyState
    extends State<_PricingRulesManagementBody> {
  int? _selectedRuleId;
  PricingRule? _confirming;

  void _showConfirmation(PricingRule? rule) =>
      setState(() => _confirming = rule);
  void _selectRule(int? id) => setState(() => _selectedRuleId = id);

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<PricingRulesCubit, PricingRulesState>(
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
      final selected = linkable
          .where((rule) => rule.id == _selectedRuleId)
          .firstOrNull;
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
                    type: SalesUnitsTextStyles.sectionTitle,
                  ),
                  if (!widget.canManage)
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: const AppBadge(label: PricingRulesKeys.readOnly),
                    ),
                  SizedBox(height: context.ui.spacing.sm),
                ],
              ),
              if (widget.canManage) ...[
                SizedBox(height: gap),
                sl<ProductDetailsEntityPickerFactory>().buildSingleSelection(
                  context: context,
                  options: [
                    for (final rule in linkable)
                      ProductDetailsEntityPickerOption(
                        id: rule.id,
                        label: rule.name,
                        subtitle: rule.code,
                      ),
                  ],
                  selectedId: _selectedRuleId,
                  label: PricingRulesKeys.searchRules.tr(context: context),
                  onChanged: (value) => setState(() => _selectedRuleId = value),
                ),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: context.ui.spacing.sm,
                  children: [
                    AppButton(
                      PricingRulesKeys.newRule,
                      size: AppButtonSize.small,
                      variant: AppButtonVariant.outlined,
                      onPressed: () => this._openRule(
                        context,
                        cubit,
                        PriceRuleRouteArgs.createForProduct(
                          productId: widget.productId,
                        ),
                      ),
                    ),
                    AppButton(
                      PricingRulesKeys.apply,
                      size: AppButtonSize.small,
                      onPressed: state.saving || selected == null
                          ? null
                          : () => this._confirmLink(cubit, selected),
                    ),
                  ],
                ),
                if (_confirming case final rule?)
                  _RuleLinkPanel(
                    rule: rule,
                    onCancel: () => setState(() => _confirming = null),
                    onConfirm: (panelContext) =>
                        this._linkRule(panelContext, cubit, rule.id),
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
                  assignments: widget.assignments,
                  priceLists: widget.priceLists,
                ),
                cardBuilder: (context, rule) {
                  final assignment = assignmentById[rule.id];
                  final winningLists = widget.priceLists
                      .where(
                        (list) =>
                            assignment?.winningPriceListIds.contains(list.id) ??
                            false,
                      )
                      .map((list) => list.name)
                      .join(
                        Localizations.localeOf(context).languageCode == 'ar'
                            ? '، '
                            : ', ',
                      );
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
                              assignment.matchedVia.isNotEmpty)
                            AppBadge(
                              label: ProductPricingKeys.ruleMatchedVia,
                              labelArgs: {
                                'targets': assignment.matchedVia.join(
                                  Localizations.localeOf(
                                            context,
                                          ).languageCode ==
                                          'ar'
                                      ? '، '
                                      : ', ',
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
                rowActionsBuilder: (context, rule) => AppRowActions(
                  primary: [
                    AppRowAction(
                      icon: AppIcons.visibility,
                      labelKey: PricingRulesKeys.openRule,
                      onPressed: () => this._openRule(
                        context,
                        cubit,
                        PriceRuleRouteArgs.open(ruleId: rule.id),
                      ),
                    ),
                    if (widget.canManage &&
                        !rule.isSystem &&
                        assignmentById[rule.id]?.hasDirectTarget == true)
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
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
