part of 'payment_editor_cubit.dart';

extension PaymentDraftBuilder on PaymentEditorCubit {
  Money? allocationEquivalent(PaymentEntry line, Doc doc) {
    try {
      final source = line.account!.currencyId;
      return Money.fromRaw(line.sources[doc.id] ?? '0', source)
          .convert(
            rate: plan.rate(source, doc.currencyId),
            toCurrencyId: doc.currencyId,
          )
          .rounded(refs.rounding[doc.currencyId]!);
    } catch (_) {
      return null;
    }
  }

  Money? unallocatedInCurrency(int currencyId) {
    try {
      final total = docs
          .where((document) => document.currencyId == currencyId)
          .fold(
            Money.zero(currencyId),
            (sum, document) => sum + document.remaining,
          );
      final applied = summary.applied[currencyId] ?? Money.zero(currencyId);
      return total - applied;
    } catch (_) {
      return null;
    }
  }

  PaymentSummaryAmounts get summary =>
      plan.summarize(lines, docs, balances, customerRefund: customerRefund);

  List<Doc> get advanceDocuments {
    final currencies =
        saved?.allocations
            .where((a) => a.kind == PaymentAllocationKind.advance)
            .map((a) => a.sourceCurrencyId)
            .toSet() ??
        const <int>{};
    return docs.where((doc) => currencies.contains(doc.currencyId)).toList();
  }

  AdvanceApplicationDraft? prepareAdvance(Doc doc) {
    final amount = Money(
      Decimal.tryParse(advanceInputs[doc.id] ?? '') ?? Decimal.zero,
      doc.currencyId,
    );
    if (!advanceDocuments.contains(doc) ||
        !amount.isPositive ||
        amount > doc.remaining ||
        party == null) {
      error = KeyText.overAllocated;
      refresh();
      return null;
    }
    return AdvanceApplicationDraft(
      partyId: party!,
      currencyId: doc.currencyId,
      allocations: [
        AdvanceApplicationLineDraft(
          documentId: doc.id,
          documentKind: doc.documentKind,
          amount: amount,
        ),
      ],
    );
  }

  InvalidAllocation? get invalidAllocation {
    try {
      plan.distribute(lines, docs);
    } on InvalidAllocation catch (e) {
      return e;
    } on ArgumentError {
      // A stale document has no visible row. The summary reports it.
    } on TypeError {
      // An unavailable FX quote is shown alongside the account.
    }
    return null;
  }

  PaymentVoucherDraft draft() {
    final allocations = plan.distribute(lines, docs);
    PaymentVoucherLineDraft build(int i) {
      final l = lines[i], a = l.account!;
      final incoming =
          type == PaymentVoucherType.customerReceipt ||
          refund && !customerRefund;
      final rates = {
        for (final x in allocations)
          if (x.paymentLineIndex == i && x.documentId != null)
            originals[x.documentId],
      };
      if (refund && rates.length != 1) throw ArgumentError();
      return PaymentVoucherLineDraft(
        financialAccountId: a.id,
        currencyId: a.currencyId,
        amount: l.amount,
        direction: incoming
            ? PaymentLineDirection.incoming
            : PaymentLineDirection.outgoing,
        lineType: !refund
            ? PaymentLineType.payment
            : customerRefund
            ? PaymentLineType.customerRefund
            : PaymentLineType.supplierRefund,
        method: l.method,
        referenceNumber: l.reference,
        notes: l.notes,
        exchangeRate: refund ? rates.single : null,
      );
    }

    return PaymentVoucherDraft(
      type: type,
      context: saved?.context ?? PaymentVoucherContext.regularPayment,
      branchId: branch,
      paymentDate: date,
      partyId: party,
      reasonId: reason,
      referenceNumber: reference,
      notes: saved?.notes,
      lines: [for (var i = 0; i < lines.length; i++) build(i)],
      allocations: allocations,
    )..validate();
  }
}
