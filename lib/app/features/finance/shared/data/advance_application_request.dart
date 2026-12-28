import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';

abstract final class AdvanceApplicationRequest {
  static const endpoint = AppEndpoint('/rest/v1/rpc/apply_advance');

  static Map<String, Object?> payload({
    required int partyId,
    required int currencyId,
    required DateTime? date,
    required Iterable<({int id, bool sale, Money amount})> allocations,
  }) => {
    'p_party_id': partyId,
    'p_currency_id': currencyId,
    'p_date': date == null ? null : DateOnly.toApiString(date),
    'p_allocations': [
      for (final allocation in allocations)
        {
          (allocation.sale ? 'sale_id' : 'purchase_invoice_id'): allocation.id,
          'amount': allocation.amount.toPlainString(),
        },
    ],
  };
}
