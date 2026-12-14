import 'package:flutter/material.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/pricing_rule_v2_editor_dialog.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';

/// Compatibility wrapper retained for callers compiled against the old
/// constructor. New application entry points use PricingRuleV2EditorDialog.
@Deprecated('Use PricingRuleV2EditorDialog and the aggregate PricingRule model.')
class PriceRuleEditorDialog extends StatelessWidget {
  const PriceRuleEditorDialog({
    super.key,
    this.item,
    this.seed,
    required this.duplicate,
    required this.lookups,
    required this.repository,
    this.productId,
    this.priceListId,
    this.suggestedPriority,
  });

  final PriceRule? item;
  final PriceRule? seed;
  final bool duplicate;
  final Map<String, List<PricingLookupOption>> lookups;
  final PricingRepository repository;
  final int? productId;
  final int? priceListId;
  final int? suggestedPriority;

  @override
  Widget build(BuildContext context) => PricingRuleV2EditorDialog(
    repository: repository,
    priceLists: const [],
    lookups: lookups,
  );
}
