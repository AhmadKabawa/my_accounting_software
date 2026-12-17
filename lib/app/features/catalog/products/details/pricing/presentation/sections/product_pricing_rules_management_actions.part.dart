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
      productId,
    );
    if (!context.mounted) return;
    await result.fold<Future<void>>(
      (failure) async => MessageViewWidgets.showMessage(
        context,
        messageKey: failure.messageKey,
        type: MessageType.error,
      ),
      (_) async {
        _selectedRuleId = null;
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
      productId,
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
      productId,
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
    if (priceLists.isEmpty) return;
    final list = priceLists.where((item) => item.isDefault).firstOrNull ??
        priceLists.first;
    final priority = rules.fold<int>(
          0,
          (current, rule) => rule.priority > current ? rule.priority : current,
        ) +
        1;
    await sl<ProductPriceRuleEditor>().show(
      context: context,
      productId: productId,
      priceListId: list.id,
      suggestedPriority: priority,
    );
    if (context.mounted) await cubit.refresh();
  }


}
