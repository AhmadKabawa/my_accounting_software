/// Immutable audit entry. The client never inserts or updates this record.
class CostAdjustment {
  const CostAdjustment({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.newCostBase,
    required this.inputCost,
    required this.inputCurrencyId,
    required this.reason,
    required this.createdAt,
    this.oldCostBase,
  });

  final int id;
  final String targetType;
  final int targetId;
  final String? oldCostBase;
  final String newCostBase;
  final String inputCost;
  final int inputCurrencyId;
  final String reason;
  final DateTime? createdAt;

  factory CostAdjustment.fromJson(Map<String, dynamic> json) =>
      CostAdjustment(
        id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
        targetType: (json['target_type'] ?? '').toString(),
        targetId: int.tryParse(json['target_id']?.toString() ?? '') ?? 0,
        oldCostBase: json['old_cost_base'] == null
            ? null
            : json['old_cost_base'].toString(),
        newCostBase: (json['new_cost_base'] ?? '0').toString(),
        inputCost: (json['input_cost'] ?? '0').toString(),
        inputCurrencyId:
            int.tryParse(json['input_currency_id']?.toString() ?? '') ?? 0,
        reason: (json['reason'] ?? '').toString(),
        createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()),
      );
}
