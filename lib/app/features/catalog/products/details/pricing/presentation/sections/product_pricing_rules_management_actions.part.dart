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



}
