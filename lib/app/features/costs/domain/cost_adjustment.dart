import 'package:accounting_software/app/core/foundation/money/money.dart';

/// Immutable audit entry. The client never inserts or updates this record.
class CostAdjustment {
  const CostAdjustment({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.newCostBase,
    required this.inputCost,
    required this.inputCurrencyId,
    this.inputCurrencyCode = '',
    this.targetName,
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
  final String inputCurrencyCode;
  final String? targetName;
  final String reason;
  final DateTime? createdAt;

  CostAdjustment copyWith({String? targetName}) => CostAdjustment(
    id: id, targetType: targetType, targetId: targetId, oldCostBase: oldCostBase,
    newCostBase: newCostBase, inputCost: inputCost, inputCurrencyId: inputCurrencyId,
    inputCurrencyCode: inputCurrencyCode, targetName: targetName ?? this.targetName,
    reason: reason, createdAt: createdAt,
  );

  factory CostAdjustment.fromJson(Map<String, dynamic> json) =>
      CostAdjustment(
        id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
        targetType: (json['target_type'] ?? '').toString(),
        targetId: int.tryParse(json['target_id']?.toString() ?? '') ?? 0,
        oldCostBase: json['old_cost_base'] == null
            ? null
            : Money.fromRaw(json['old_cost_base'], 0).toPlainString(),
        newCostBase: Money.fromRaw(json['new_cost_base'] ?? '0', 0).toPlainString(),
        inputCost: Money.fromRaw(json['input_cost'] ?? '0', int.tryParse(json['input_currency_id']?.toString() ?? '') ?? 0).toPlainString(),
        inputCurrencyId:
            int.tryParse(json['input_currency_id']?.toString() ?? '') ?? 0,
        inputCurrencyCode: (json['currencies'] as Map<String, dynamic>?)?['code']?.toString() ?? '',
        reason: (json['reason'] ?? '').toString(),
        createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()),
      );
}
