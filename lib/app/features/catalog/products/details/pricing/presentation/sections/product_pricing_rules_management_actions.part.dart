part of 'product_pricing_rules_management_section.dart';

extension _ProductPricingRulesManagementActions
    on _PricingRulesManagementBodyState {
  Future<void> _refreshRules(PricingRulesCubit cubit) async {
    await Future.wait([
      cubit.refresh(),
      if (widget.onRefresh case final refresh?) refresh(),
    ]);
  }

  Future<void> _openRule(
    BuildContext context,
    PricingRulesCubit cubit,
    PriceRuleRouteArgs args,
  ) async {
    await context.push<Object?>(PricingRoutes.priceRules.path, extra: args);
    if (context.mounted) await _refreshRules(cubit);
  }

  void _confirmLink(PricingRulesCubit cubit, PricingRule rule) {
    final scope = widget.scope;
    if (scope == null) {
      _showConfirmation(rule);
      return;
    }
    scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.bulkEdit;
    scope.desktopSidePanel.value = (_) => _RuleLinkPanel(
      rule: rule,
      onCancel: () => scope.desktopSidePanel.value = null,
      onConfirm: (context) => _linkRule(context, cubit, rule.id),
    );
  }

  Future<bool> _linkRule(
    BuildContext context,
    PricingRulesCubit cubit,
    int ruleId,
  ) async {
    final result = await sl<PricingRuleTargetActions>().addRuleTarget(
      ruleId,
      'product',
      widget.productId,
    );
    if (!mounted) return false;
    return result.fold<Future<bool>>(
      (failure) async {
        if (context.mounted) {
          MessageViewWidgets.showMessage(
            context,
            messageKey: failure.messageKey,
            type: MessageType.error,
          );
        }
        return false;
      },
      (_) async {
        _selectRule(null);
        await _refreshRules(cubit);
        if (context.mounted) {
          MessageViewWidgets.showMessage(
            context,
            messageKey: PricingRulesKeys.apply,
            type: MessageType.success,
          );
        }
        return true;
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
      (_) => _refreshRules(cubit),
    );
  }
}
