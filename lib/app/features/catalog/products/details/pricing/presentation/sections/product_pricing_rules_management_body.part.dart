part of 'product_pricing_rules_management_section.dart';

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
                            : () => this._linkRule(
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