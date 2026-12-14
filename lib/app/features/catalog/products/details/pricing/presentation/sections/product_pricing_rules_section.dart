import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/navigation/product_price_rule_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/formatters/product_pricing_formatters.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/localization/product_pricing_keys.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/presentation/localization/pricing_keys.dart';


class _DirectProductTargetButton extends StatefulWidget {
  const _DirectProductTargetButton({required this.ruleId, required this.productId, required this.hasDirectTarget, required this.onChanged});
  final int ruleId, productId;
  final bool hasDirectTarget;
  final Future<void> Function() onChanged;
  @override
  State<_DirectProductTargetButton> createState() => _DirectProductTargetButtonState();
}

class _DirectProductTargetButtonState extends State<_DirectProductTargetButton> {
  bool _busy = false;

  Future<void> _run() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final repository = sl<PricingRepository>();
      if (widget.hasDirectTarget) {
        final detail = await repository.getPricingRule(widget.ruleId);
        if (!mounted) return;
        final allowed = detail.fold<bool>((failure) {
          _showFailure(failure.messageKey.tr(context: context));
          return false;
        }, (rule) {
          if (rule.isSystem) {
            _showFailure(ProductPricingKeys.directTargetSystemBlocked.tr(context: context));
            return false;
          }
          if (rule.targets.length <= 1) {
            _showFailure(ProductPricingKeys.directTargetLastBlocked.tr(context: context));
            return false;
          }
          return rule.targets.any((target) => target.targetType == 'product' && target.targetId == widget.productId);
        });
        if (!allowed || !mounted) return;
        final confirmed = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
          content: Text(ProductPricingKeys.directTargetConfirm.tr(context: dialogContext)),
          actions: [
            TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(PricingKeys.cancel.tr(context: dialogContext))),
            TextButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text(PricingKeys.delete.tr(context: dialogContext))),
          ],
        ));
        if (confirmed != true || !mounted) return;
      }
      final result = widget.hasDirectTarget
          ? await repository.removeRuleTarget(widget.ruleId, 'product', widget.productId)
          : await repository.addRuleTarget(widget.ruleId, 'product', widget.productId);
      if (!mounted) return;
      await result.fold<Future<void>>(
        (failure) async => _showFailure(failure.messageKey.tr(context: context)),
        (_) async => widget.onChanged(),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showFailure(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) => AppButton(
    widget.hasDirectTarget ? ProductPricingKeys.directTargetRemove : ProductPricingKeys.directTargetAdd,
    variant: AppButtonVariant.secondary,
    onPressed: _busy ? null : _run,
  );
}

class ProductPricingRulesSection extends StatelessWidget {
  const ProductPricingRulesSection({
    super.key, required this.state, required this.productId, required this.canManage,
  });
  final ProductPricingState state;
  final int productId;
  final bool canManage;

  static const _minimumPriority = -2147483648;

  int get _suggestedPriority {
    if (state.applicableRules.isEmpty) return 0;
    final minimum = state.applicableRules.map((rule) => rule.priority).reduce((a, b) => a < b ? a : b);
    return minimum == _minimumPriority ? _minimumPriority : minimum - 1;
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductPricingCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(ProductPricingKeys.applicableRules, type: AppTextType.titleMedium),
        if (state.ruleAssignmentsUnavailable)
          const AppText(ProductPricingKeys.ruleAssignmentsUnavailable, type: AppTextType.bodySmall),
        if (state.applicableRules.isEmpty && !state.applicableRulesUnavailable)
          const AppText(ProductPricingKeys.emptyRules, type: AppTextType.bodySmall),
        for (final rule in state.applicableRules)
          AppCard(
            padding: AppSpacing.sm,
            child: Wrap(
              spacing: AppSpacing.sm.of(context),
              runSpacing: AppSpacing.xs.of(context),
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AppText.raw(rule.ruleName, type: AppTextType.titleSmall),
                if (rule.isWinning)
                  const AppBadge(label: ProductPricingKeys.ruleWinnerBadge, tone: AppBadgeTone.success),
                AppText.raw(ProductPricingKeys.ruleScope.tr(
                  context: context,
                  namedArgs: {'scope': _scope(context, rule.scopeType)},
                )),
                AppText.raw(ProductPricingKeys.ruleMethod.tr(
                  context: context,
                  namedArgs: {'method': _method(context, rule.method)},
                )),
                AppText.raw(ProductPricingKeys.rulePercentage.tr(
                  context: context,
                  namedArgs: {'percentage': ProductPricingFormatters.formatMargin(context, rule.percentage)},
                )),
                AppText.raw(ProductPricingKeys.rulePriority.tr(
                  context: context,
                  namedArgs: {'priority': '\u2066${rule.priority}\u2069'},
                )),
                if (state.ruleAssignments.any((item) => item.ruleId == rule.ruleId)) ...[
                  ..._assignmentDetails(context, state.ruleAssignments.firstWhere((item) => item.ruleId == rule.ruleId)),
                  if (canManage && !state.ruleAssignments.firstWhere((item) => item.ruleId == rule.ruleId).isSystem)
                    _DirectProductTargetButton(
                      ruleId: rule.ruleId,
                      productId: productId,
                      hasDirectTarget: state.ruleAssignments.firstWhere((item) => item.ruleId == rule.ruleId).hasDirectTarget,
                      onChanged: () => cubit.reloadAndCheckRule(rule.ruleId),
                    ),
                ],
              ],
            ),
          ),
        if (canManage)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              ProductPricingKeys.newProductRule,
              onPressed: state.saving ? null : () async {
                final saved = await sl<ProductPriceRuleEditor>().show(
                  context: context,
                  productId: productId,
                  priceListId: state.selectedPriceList!.id,
                  suggestedPriority: _suggestedPriority,
                );
                if (saved != null && context.mounted) {
                  await cubit.reloadAndCheckRule(saved);
                }
              },
              variant: AppButtonVariant.secondary,
            ),
          ),
      ],
    );
  }

  List<Widget> _assignmentDetails(BuildContext context, ProductRuleAssignment assignment) {
    final matched = assignment.matchedVia.join(', ');
    final applicable = state.priceLists.where((list) => assignment.priceListIds.contains(list.id)).map((list) => list.name).join(', ');
    final winning = state.priceLists.where((list) => assignment.winningPriceListIds.contains(list.id)).map((list) => list.name).join(', ');
    return [
      if (assignment.hasDirectTarget)
        AppText(ProductPricingKeys.directProductTarget, type: AppTextType.bodySmall),
      if (matched.isNotEmpty)
        AppText.raw(ProductPricingKeys.ruleMatchedVia.tr(context: context, namedArgs: {'targets': matched})),
      if (applicable.isNotEmpty)
        AppText.raw(ProductPricingKeys.ruleApplicableLists.tr(context: context, namedArgs: {'lists': applicable})),
      if (winning.isNotEmpty)
        AppText.raw(ProductPricingKeys.ruleWinningLists.tr(context: context, namedArgs: {'lists': winning})),
    ];
  }

  String _scope(BuildContext context, String value) => switch (value) {
    'product' => ProductPricingKeys.scopeProduct.tr(context: context),
    'category' => ProductPricingKeys.scopeCategory.tr(context: context),
    'tag' => ProductPricingKeys.scopeTag.tr(context: context),
    'brand' => ProductPricingKeys.scopeBrand.tr(context: context),
    'product_type' => ProductPricingKeys.scopeProductType.tr(context: context),
    _ => ProductPricingKeys.scopeGlobal.tr(context: context),
  };

  String _method(BuildContext context, String value) => value == 'margin'
      ? ProductPricingKeys.methodMargin.tr(context: context)
      : ProductPricingKeys.methodMarkup.tr(context: context);
}