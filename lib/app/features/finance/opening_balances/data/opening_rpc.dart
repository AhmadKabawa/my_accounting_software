import '../domain/opening_command.dart';
import '../domain/opening_models.dart';

/// Verified wire contract. Live composition uses the read adapter only.
({String name, Map<String, Object?> arguments}) openingWriteRequest(
  OpeningCommand command,
  DateTime businessTimestamp,
) {
  final date = businessTimestamp.toUtc().toIso8601String();
  return switch (command) {
    OpeningStock(:final target, :final lines) => (
      name: 'post_opening_stock',
      arguments: {
        'p_warehouse': target.id,
        'p_date': date,
        'p_items': [
          for (final line in lines)
            {
              'variant_id': line.variant.id,
              'quantity': line.quantity.toString(),
              'unit_cost': line.cost.amount.toString(),
              'currency_id': line.currency.id,
            },
        ],
      },
    ),
    OpeningCash(:final target, :final amount, :final notes) => (
      name: 'post_opening_cash',
      arguments: {
        'p_financial_account': target.id,
        'p_date': date,
        'p_amount': amount.amount.toString(),
        'p_notes': notes.isEmpty ? null : notes,
      },
    ),
    OpeningParty(:final target, :final kind, :final currency, :final amount) =>
      (
        name: 'post_opening_party_balance',
        arguments: {
          'p_party': target.id,
          'p_date': date,
          'p_kind': kind.code,
          'p_currency': currency.id,
          'p_amount': amount.amount.toString(),
        },
      ),
  };
}

OpeningReadiness decodeOpeningReadiness(Map<String, dynamic> json) {
  int count(String key) {
    final value = json[key];
    if (value is! int || value < 0) {
      throw FormatException('opening_readiness: invalid $key');
    }
    return value;
  }

  final policy = json['require_cost_on_sale'];
  if (policy != 'N' && policy != 'Y') {
    throw const FormatException(
      'opening_readiness: invalid require_cost_on_sale',
    );
  }
  final total = count('variants_total');
  final without = count('variants_without_cost');
  final stockedWithout = count('variants_with_stock_without_cost');
  if (stockedWithout > without || without > total) {
    throw const FormatException(
      'opening_readiness: inconsistent variant counts',
    );
  }
  return OpeningReadiness(
    branch: json['scope_branch_id'] as int?,
    ready: json['is_ready'] as bool?,
    snapshot: json['snapshot'] as String?,
    missing: switch (json['missing']) {
      final List<dynamic> items => items.map((e) => e.toString()).toList(),
      final Map<String, dynamic> map => [
        for (final entry in map.entries) '${entry.key} · ${entry.value}',
      ],
      null => const [],
      final value => [value.toString()],
    },
    requireCostOnSale: policy == 'Y',
    variantsTotal: total,
    variantsWithoutCost: without,
    variantsWithStockWithoutCost: stockedWithout,
    financialAccountsWithoutOpening: count(
      'financial_accounts_without_opening',
    ),
    openingStockMovements: count('opening_stock_movements'),
  );
}
