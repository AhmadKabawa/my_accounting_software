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
    this.inputCurrencyDecimalPlaces = 2,
    this.inputCurrencyRoundingIncrement = '0',
    this.inputCurrencyRoundingMethod = 'HALF_UP',
    this.baseCurrencyDecimalPlaces = 2,
    this.baseCurrencyRoundingIncrement = '0',
    this.baseCurrencyRoundingMethod = 'HALF_UP',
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
  final int inputCurrencyDecimalPlaces;
  final String inputCurrencyRoundingIncrement;
  final String inputCurrencyRoundingMethod;
  final int baseCurrencyDecimalPlaces;
  final String baseCurrencyRoundingIncrement;
  final String baseCurrencyRoundingMethod;
  final String reason;
  final DateTime? createdAt;

  CostAdjustment copyWith({
    String? targetName,
    int? baseCurrencyDecimalPlaces,
    String? baseCurrencyRoundingIncrement,
    String? baseCurrencyRoundingMethod,
  }) => CostAdjustment(
    id: id, targetType: targetType, targetId: targetId, oldCostBase: oldCostBase,
    newCostBase: newCostBase, inputCost: inputCost, inputCurrencyId: inputCurrencyId,
    inputCurrencyCode: inputCurrencyCode, targetName: targetName ?? this.targetName,
    inputCurrencyDecimalPlaces: inputCurrencyDecimalPlaces, inputCurrencyRoundingIncrement: inputCurrencyRoundingIncrement,
    inputCurrencyRoundingMethod: inputCurrencyRoundingMethod,
    baseCurrencyDecimalPlaces: baseCurrencyDecimalPlaces ?? this.baseCurrencyDecimalPlaces,
    baseCurrencyRoundingIncrement: baseCurrencyRoundingIncrement ?? this.baseCurrencyRoundingIncrement,
    baseCurrencyRoundingMethod: baseCurrencyRoundingMethod ?? this.baseCurrencyRoundingMethod,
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
        inputCurrencyDecimalPlaces: int.tryParse(((json['currencies'] as Map<String, dynamic>?)?['decimal_places'] ?? 2).toString()) ?? 2,
        inputCurrencyRoundingIncrement: ((json['currencies'] as Map<String, dynamic>?)?['rounding_increment'] ?? '0').toString(),
        inputCurrencyRoundingMethod: ((json['currencies'] as Map<String, dynamic>?)?['rounding_method'] ?? 'HALF_UP').toString(),
        reason: (json['reason'] ?? '').toString(),
        createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()),
      );
}
