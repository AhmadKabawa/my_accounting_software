part of 'product_pricing_rules_management_section.dart';

extension _ProductPricingRulesManagementActions on _PricingRulesManagementBodyState {
  Future<void> _linkRule(
    BuildContext context,
    PricingRulesCubit cubit,
    int ruleId,
  ) async {
    final result = await sl<PricingRuleTargetActions>().addRuleTarget(
      ruleId,
      'product',
      this.this.widget.productId,
    );
    if (!context.mounted) return;
    await result.fold<Future<void>>(
      (failure) async => MessageViewWidgets.showMessage(
        context,
        messageKey: failure.messageKey,
        type: MessageType.error,
      ),
      (_) async {
        this.setState(() => this._selectedRuleId = null);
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
      this.widget.productId,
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
      this.widget.productId,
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
    if (this.this.widget.priceLists.isEmpty) return;
    final list = this.widget.priceLists.where((item) => item.isDefault).firstOrNull ??
        this.widget.priceLists.first;
    final priority = rules.fold<int>(
          0,
          (current, rule) => rule.priority > current ? rule.priority : current,
        ) +
        1;
    await sl<ProductPriceRuleEditor>().show(
      context: context,
      productId: this.widget.productId,
      priceListId: list.id,
      suggestedPriority: priority,
    );
    if (context.mounted) await cubit.refresh();
  }


}
