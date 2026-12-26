import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';

class AdvanceApplicationLineDraft {
  const AdvanceApplicationLineDraft({
    required this.documentId,
    required this.documentKind,
    required this.amount,
  });
  final int documentId;
  final PaymentAllocationDocumentKind documentKind;
  final Money amount;
}

class AdvanceApplicationDraft {
  const AdvanceApplicationDraft({
    required this.partyId,
    required this.currencyId,
    required this.allocations,
    this.date,
  });
  final int partyId;
  final int currencyId;
  final DateTime? date;
  final List<AdvanceApplicationLineDraft> allocations;
  void validate() {
    if (partyId <= 0 || currencyId <= 0)
      throw ArgumentError('party and currency are required');
    if (allocations.isEmpty)
      throw ArgumentError('at least one open document is required');
    final kind = allocations.first.documentKind;
    if (kind != PaymentAllocationDocumentKind.purchaseInvoice &&
        kind != PaymentAllocationDocumentKind.sale)
      throw ArgumentError(
        'advance can only be applied to a sale or purchase invoice',
      );
    final seen = <int>{};
    for (final a in allocations) {
      if (a.documentId <= 0 ||
          a.documentKind != kind ||
          a.amount.currencyId != currencyId ||
          !a.amount.isPositive)
        throw ArgumentError(
          'advance application lines must share one document type and currency',
        );
      if (!seen.add(a.documentId))
        throw ArgumentError('duplicate document in advance application');
    }
  }
}
