import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'cost_adjustment_scope.dart';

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
    this.productId,
    this.variantIds = const {},
    this.variantCount,
    this.scope,
  });

  final int id;
  final int? productId;
  final Set<int> variantIds;
  final int? variantCount;
  final CostAdjustmentScope? scope;
  final String targetType;
  final int targetId;
  final String? oldCostBase;
  final String? newCostBase;
  final String? inputCost;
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
    productId: productId,
    variantIds: variantIds,
    variantCount: variantCount,
    scope: scope,
    id: id,
    targetType: targetType,
    targetId: targetId,
    oldCostBase: oldCostBase,
    newCostBase: newCostBase,
    inputCost: inputCost,
    inputCurrencyId: inputCurrencyId,
    inputCurrencyCode: inputCurrencyCode,
    targetName: targetName ?? this.targetName,
    inputCurrencyDecimalPlaces: inputCurrencyDecimalPlaces,
    inputCurrencyRoundingIncrement: inputCurrencyRoundingIncrement,
    inputCurrencyRoundingMethod: inputCurrencyRoundingMethod,
    baseCurrencyDecimalPlaces:
        baseCurrencyDecimalPlaces ?? this.baseCurrencyDecimalPlaces,
    baseCurrencyRoundingIncrement:
        baseCurrencyRoundingIncrement ?? this.baseCurrencyRoundingIncrement,
    baseCurrencyRoundingMethod:
        baseCurrencyRoundingMethod ?? this.baseCurrencyRoundingMethod,
    reason: reason,
    createdAt: createdAt,
  );

  factory CostAdjustment.fromBatch(Map<String, dynamic> json) {
    final changes = (json['changes'] as List).cast<Map<String, dynamic>>();
    String? uniform(String key) {
      final values = changes.map((row) => row[key]?.toString()).toSet();
      return values.length == 1 ? values.single : null;
    }

    final product = json['product_id'] as int;
    final scopeData = json['scope_json'] as Map<Object?, Object?>?;
    return CostAdjustment(
      id: json['batch_cursor'] as int,
      targetType: 'PRODUCT',
      targetId: product,
      productId: product,
      targetName: scopeData?['product_name'] as String? ?? '#$product',
      scope: scopeData == null
          ? null
          : CostAdjustmentScope.fromJson(scopeData, sku: uniform('sku')),
      variantIds: {
        for (final row in changes)
          if (row['variant_id'] case final int id) id,
      },
      variantCount: json['variant_count'] as int,
      oldCostBase: uniform('old_cost'),
      newCostBase: uniform('new_cost'),
      inputCost: uniform('currency_id') == null ? null : uniform('input_cost'),
      inputCurrencyId: int.tryParse(uniform('currency_id') ?? '') ?? 0,
      reason: json['reason'] as String? ?? '',
      createdAt: DateTime.tryParse(json['occurred_at'] as String),
    );
  }

  factory CostAdjustment.fromJson(Map<String, dynamic> json) => CostAdjustment(
    id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
    targetType: (json['target_type'] ?? '').toString(),
    targetId: int.tryParse(json['target_id']?.toString() ?? '') ?? 0,
    oldCostBase: json['old_cost_base'] == null
        ? null
        : Money.fromRaw(json['old_cost_base'], 0).toPlainString(),
    newCostBase: Money.fromRaw(json['new_cost_base'] ?? '0', 0).toPlainString(),
    inputCost: Money.fromRaw(
      json['input_cost'] ?? '0',
      int.tryParse(json['input_currency_id']?.toString() ?? '') ?? 0,
    ).toPlainString(),
    inputCurrencyId:
        int.tryParse(json['input_currency_id']?.toString() ?? '') ?? 0,
    inputCurrencyCode:
        (json['currencies'] as Map<String, dynamic>?)?['code']?.toString() ??
        '',
    inputCurrencyDecimalPlaces:
        int.tryParse(
          ((json['currencies'] as Map<String, dynamic>?)?['decimal_places'] ??
                  2)
              .toString(),
        ) ??
        2,
    inputCurrencyRoundingIncrement:
        ((json['currencies'] as Map<String, dynamic>?)?['rounding_increment'] ??
                '0')
            .toString(),
    inputCurrencyRoundingMethod:
        ((json['currencies'] as Map<String, dynamic>?)?['rounding_method'] ??
                'HALF_UP')
            .toString(),
    reason: (json['reason'] ?? '').toString(),
    createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()),
  );
}
