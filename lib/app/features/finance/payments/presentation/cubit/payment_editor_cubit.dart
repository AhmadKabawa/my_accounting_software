import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_vouchers_repository.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_distribution.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_draft.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/localization/payment_voucher_keys.dart';
import 'package:accounting_software/app/features/finance/payments/data/payment_lookups.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_reference_data.dart';
import 'package:accounting_software/app/features/finance/payments/domain/advance_application_draft.dart';

typedef KeyText = PaymentVoucherKeys;

class PaymentEditorCubit extends Cubit<int> {
  PaymentEditorCubit(
    this.repo,
    this.refs,
    this.branch, {
    this.id,
    this.type = PaymentVoucherType.supplierPayment,
    this.invoice,
    this.supplier,
  }) : super(0);
  final PaymentVouchersRepository repo;
  final PaymentLookups refs;
  final int? invoice, supplier;
  int? id, party, reason;
  int branch;
  PaymentVoucherType type;
  PaymentVoucher? saved;
  DateTime date = DateTime.now();
  String reference = '', reverseReason = '';
  bool customerRefund = false,
      busy = false,
      dirty = false,
      ready = false,
      partial = false;
  AppKey? error;
  List<Doc> docs = [];
  List<FinancialAccountOption> accounts = [];
  List<PartyBalance> balances = [];
  List<PaymentEntry> lines = [PaymentEntry()];
  final quotes = <(int, String), PaymentExchangeRate>{};
  final originals = <int, Decimal>{};
  bool get refund => type == PaymentVoucherType.refund;
  bool get editable =>
      saved == null || saved!.status == PaymentVoucherStatus.draft;
  PaymentDistribution get plan =>
      PaymentDistribution(type, refs.base, refs.rounding, quotes);
  void refresh() {
    if (!isClosed) emit(state + 1);
  }

  void change() {
    dirty = true;
    error = null;
    refresh();
  }

  Future<void> run(Future<void> Function() task) async {
    if (busy || isClosed) return;
    busy = true;
    error = null;
    refresh();
    try {
      await task();
    } on Failure catch (f) {
      error = f.messageKey;
    } on ArgumentError {
      error = KeyText.overAllocated;
    } catch (_) {
      error = ErrorKeys.server;
    } finally {
      busy = false;
      refresh();
    }
  }

  Future<void> load() => run(() async {
    await refs.load();
    if (supplier != null) party = await refs.supplierParty(supplier!);
    if (id != null) {
      final v = (await repo.getVoucher(id!)).fold((f) => throw f, (v) => v);
      saved = v;
      party = v.partyId;
      branch = v.branchId;
      type = v.type;
      reason = v.reasonId;
      date = v.paymentDate;
      reference = v.referenceNumber ?? '';
      customerRefund =
          v.lines.firstOrNull?.lineType == PaymentLineType.customerRefund;
    }
    await details();
    if (saved != null && editable) {
      lines = [
        for (final l in saved!.lines)
          PaymentEntry(
              account: accounts
                  .where((a) => a.id == l.financialAccountId)
                  .firstOrNull,
              text: l.amount.toPlainString(),
              method: l.method,
            )
            ..sources.addAll({
              for (final a in saved!.allocations)
                if (a.paymentLineId == l.id && a.documentId != null)
                  a.documentId!: a.sourceAmount.toPlainString(),
            }),
      ];
      if (lines.isEmpty) lines.add(PaymentEntry());
    }
    ready = true;
  });
  Future<void> select({int? partyId, int? branchId}) => run(() async {
    ready = false;
    party = partyId;
    branch = branchId ?? branch;
    dirty = true;
    lines = [PaymentEntry()];
    await details();
    ready = true;
  });
  Future<void> details() async {
    docs = [];
    balances = [];
    quotes.clear();
    originals.clear();
    if (party == null) return;
    accounts = (await repo.getFinancialAccounts(branch)).fold(
      (f) => throw f,
      (v) => v
          .where(
            (a) => a.isActive && (a.branchId == null || a.branchId == branch),
          )
          .toList(),
    );
    balances = (await repo.getPartyBalances(
      party!,
    )).fold((f) => throw f, (v) => v);
    if (refund) {
      final returns = await refs.returns(party!, branch, customerRefund);
      docs = returns.map((e) => e.$1).toList();
      for (final e in returns) {
        originals[e.$1.id] = e.$2;
      }
    } else {
      final kind = type == PaymentVoucherType.supplierPayment
          ? PaymentAllocationDocumentKind.purchaseInvoice
          : PaymentAllocationDocumentKind.sale;
      docs = (await repo.getOpenDocuments(partyId: party!, branchId: branch))
          .fold(
            (f) => throw f,
            (v) => v
                .where(
                  (d) =>
                      d.documentKind == kind &&
                      (invoice == null || invoice == d.id),
                )
                .toList(),
          );
    }
    if (editable && !refund) await rates();
  }

  Future<void> rates() async {
    quotes.clear();
    for (final id in {
      ...accounts.map((a) => a.currencyId),
      ...docs.map((d) => d.currencyId),
    }) {
      if (id == refs.base) continue;
      for (final side in ['BUY', 'BOOK', 'SELL']) {
        final r = await repo.getLatestApprovedRate(
          fromCurrencyId: id,
          toCurrencyId: refs.base,
          branchId: branch,
          onDate: date,
          side: side,
        );
        r.fold((_) {}, (v) => quotes[(id, side)] = v);
      }
    }
  }

  void auto() {
    try {
      plan.distribute(lines, docs, auto: true);
      change();
    } catch (_) {
      error = KeyText.fxRequired;
      refresh();
    }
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

  Future<void> save(bool post) => run(() async {
    if (!editable) return;
    if (lines.isEmpty ||
        lines.any((l) => l.account == null || !l.amount.isPositive))
      throw const ValidationFailure(messageKey: KeyText.positiveAmount);
    if (!refund &&
        lines.any(
          (l) =>
              l.account!.currencyId != refs.base &&
              !quotes.containsKey((l.account!.currencyId, 'SELL')),
        ))
      throw const ValidationFailure(messageKey: KeyText.fxRequired);
    final d = draft();
    final result = id == null
        ? await repo.createDraft(d)
        : await repo.updateDraft(id!, d);
    if (result.isLeft() && id != null) {
      partial = true;
      (await repo.getVoucher(id!)).fold((_) {}, (v) => saved = v);
    }
    saved = result.fold((f) => throw f, (v) => v);
    id = saved!.id;
    dirty = false;
    partial = false;
    if (post) {
      final result = await repo.postPayment(id!);
      await reread();
      result.fold((f) => throw f, (_) {});
    }
  });
  Future<void> reread() async {
    ready = false;
    saved = (await repo.getVoucher(id!)).fold((f) => throw f, (v) => v);
    ready = true;
  }

  Future<void> reverse() => run(() async {
    if (reverseReason.trim().isEmpty ||
        saved?.status != PaymentVoucherStatus.posted)
      return;
    (await repo.reversePayment(
      id!,
      reverseReason,
    )).fold((f) => throw f, (_) {});
    await reread();
  });
  Future<void> apply(AdvanceApplicationDraft d) => run(() async {
    (await repo.applyAdvance(d)).fold((f) => throw f, (_) {});
    await details();
  });
}
