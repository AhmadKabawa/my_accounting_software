/// Server-calculated impact, expressed in the base currency.
class CostChangePreview {
  const CostChangePreview({
    required this.variantId,
    required this.quantityOnHand,
    required this.oldAverageCost,
    required this.newAverageCost,
    required this.valuationDelta,
  });

  final int variantId;
  final String quantityOnHand;
  final String oldAverageCost;
  final String newAverageCost;
  final String valuationDelta;

  factory CostChangePreview.fromJson(
    Map<String, dynamic> json, {
    bool preserveMissing = false,
  }) => CostChangePreview(
    variantId: int.tryParse(json['variant_id']?.toString() ?? '') ?? 0,
    quantityOnHand: (json['quantity_on_hand'] ?? '0').toString(),
    oldAverageCost: (json['old_average_cost'] ?? (preserveMissing ? '—' : '0'))
        .toString(),
    newAverageCost: (json['new_average_cost'] ?? '0').toString(),
    valuationDelta: (json['valuation_delta'] ?? (preserveMissing ? '—' : '0'))
        .toString(),
  );
}
