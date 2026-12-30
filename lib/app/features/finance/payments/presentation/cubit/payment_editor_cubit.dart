import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_vouchers_repository.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_distribution.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_draft.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/localization/payment_voucher_keys.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_lookups.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_reference_data.dart';
import 'package:accounting_software/app/features/finance/payments/domain/advance_application_draft.dart';

part 'payment_editor_draft.dart';
part 'payment_editor_state.dart';

typedef KeyText = PaymentVoucherKeys;

class PaymentEditorCubit extends Cubit<PaymentEditorState> {
  PaymentEditorCubit(
    this.repo,
    this.refs,
    this.branch, {
    this.id,
    this.type = PaymentVoucherType.supplierPayment,
    this.invoice,
    this.supplier,
    this.openingParty,
    this.userId,
    this.returnId,
    this.returnAmount,
  }) : super(const PaymentEditorLoading());
  final PaymentVouchersRepository repo;
  final PaymentLookups refs;
  final int? invoice, supplier, openingParty;
  final String? userId;
  final int? returnId;
  final Money? returnAmount;
  bool get targetedRefund => returnId != null;
  int? _lastCashAccount;
  int? id, party, reason;
  int branch;
  PaymentVoucherType type;
  PaymentVoucher? saved;
  DateTime date = DateTime.now();
  String reference = '', reverseReason = '';
  bool validateLines = false;
  bool manual = false;
  final advanceInputs = <int, String>{};
  bool? refundToCustomer;
  bool get customerRefund => refundToCustomer == true;
  bool busy = false, dirty = false, ready = false, partial = false;
  AppKey? error, notice;
  List<Doc> docs = [];
  List<FinancialAccountOption> accounts = [];
  List<PartyBalance> balances = [];
  Map<int, List<Money>> pickerBalances = const {};
  List<PaymentEntry> lines = [PaymentEntry()];
  final quotes = <(int, String), PaymentExchangeRate>{};
  final originals = <int, Decimal>{};
  bool get refund => type == PaymentVoucherType.refund;

  Map<int, String> get eligibleParties {
    final ids = switch (type) {
      PaymentVoucherType.supplierPayment => refs.supplierParties,
      PaymentVoucherType.customerReceipt => refs.customerParties,
      PaymentVoucherType.ownerWithdrawal ||
      PaymentVoucherType.ownerContribution => const <int>{},
      PaymentVoucherType.refund => switch (refundToCustomer) {
        true => refs.customerParties,
        false => refs.supplierParties,
        null => const <int>{},
      },
    };
    return {
      for (final entry in refs.parties.entries)
        if (ids.contains(entry.key)) entry.key: entry.value,
    };
  }

  Map<int, String> get eligibleReasons {
    final kind = switch (type) {
      PaymentVoucherType.customerReceipt => 'CUSTOMER_RECEIPT',
      PaymentVoucherType.supplierPayment => 'SUPPLIER_PAYMENT',
      PaymentVoucherType.refund => 'REFUND',
      PaymentVoucherType.ownerWithdrawal => 'OWNER_WITHDRAWAL',
      PaymentVoucherType.ownerContribution => 'OWNER_CONTRIBUTION',
    };
    return {
      for (final entry in refs.reasons.entries)
        if (refs.reasonTypes[entry.key] == null ||
            refs.reasonTypes[entry.key] == kind ||
            entry.key == saved?.reasonId)
          entry.key: entry.value,
    };
  }

  FinancialAccountOption? get defaultCashAccount {
    final cash = accounts.where((account) => account.type == 'CASH');
    return cash
            .where((account) => account.id == _lastCashAccount)
            .firstOrNull ??
        cash.where((account) => account.branchId == branch).firstOrNull ??
        cash.firstOrNull;
  }

  bool get editable =>
      type.genericEditable &&
      (saved == null || saved!.status == PaymentVoucherStatus.draft);
  PaymentDistribution get plan =>
      PaymentDistribution(type, refs.base, refs.rounding, quotes, refs.policy);
  void refresh() {
    if (isClosed) return;
    final data = PaymentEditorData._(this);
    if (!ready) {
      emit(busy ? PaymentEditorLoading(data) : PaymentEditorUnavailable(data));
    } else {
      emit(editable ? PaymentEditorEditing(data) : PaymentEditorReadOnly(data));
    }
  }

  void change() {
    dirty = true;
    notice = null;
    error = null;
    refresh();
  }

  Future<void> run(Future<void> Function() task) async {
    if (busy || isClosed) return;
    notice = null;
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
    if (id == null && !type.genericEditable) throw const PermissionFailure();
    await refs.load();
    if (targetedRefund) refundToCustomer = false;
    if (id != null) {
      final v = (await repo.getVoucher(id!)).fold((f) => throw f, (v) => v);
      if (targetedRefund &&
          (v.type != PaymentVoucherType.refund ||
              v.branchId != branch ||
              supplier == null ||
              v.partyId != await refs.supplierParty(supplier!) ||
              v.lines.any(
                (l) => l.lineType != PaymentLineType.supplierRefund,
              ) ||
              v.status != PaymentVoucherStatus.draft && v.allocations.isEmpty ||
              v.allocations.any(
                (a) =>
                    a.documentId != returnId ||
                    a.documentKind !=
                        PaymentAllocationDocumentKind.purchaseReturn,
              ))) {
        throw const PermissionFailure();
      }
      saved = v;
      manual = true;
      party = v.partyId;
      branch = v.branchId;
      type = v.type;
      reason = v.reasonId;
      date = v.paymentDate;
      reference = v.referenceNumber ?? '';
      if (refund) {
        refundToCustomer =
            v.lines.firstOrNull?.lineType == PaymentLineType.customerRefund;
      }
    } else {
      final seed = supplier == null
          ? openingParty
          : await refs.supplierParty(supplier!);
      if (seed != null && !eligibleParties.containsKey(seed)) {
        throw const PermissionFailure();
      }
      party = seed;
      final (lastCash, lastReason) = await refs.lastChoices(
        userId,
        branch,
        type,
      );
      _lastCashAccount = lastCash;
      reason = eligibleReasons.containsKey(lastReason)
          ? lastReason
          : eligibleReasons.keys.firstOrNull;
    }
    if (editable) await _loadPickerBalances();
    await details();
    if (saved == null) {
      lines.single.account = defaultCashAccount;
      if (targetedRefund) {
        lines.single.text = returnAmount!.toPlainString();
        lines.single.sources[returnId!] = returnAmount!.toPlainString();
        manual = true;
      }
    }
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
            ..reference = l.referenceNumber
            ..notes = l.notes
            ..sources.addAll({
              for (final a in saved!.allocations)
                if (a.paymentLineId == l.id && a.documentId != null)
                  a.documentId!: a.sourceAmount.toPlainString(),
            }),
      ];
      if (lines.isEmpty) lines.add(PaymentEntry());
      if (targetedRefund && saved!.allocations.isEmpty && lines.length == 1) {
        lines.single.account ??= defaultCashAccount;
        lines.single.text = returnAmount!.toPlainString();
        lines.single.sources[returnId!] = returnAmount!.toPlainString();
      }
    }
    ready = true;
  });
  Future<void> setRefundDirection(bool? customer) => run(() async {
    if (!refund || targetedRefund || refundToCustomer == customer) return;
    refundToCustomer = customer;
    await _select(null);
  });

  Future<void> select({int? partyId, int? branchId}) =>
      run(() => _select(partyId, branchId: branchId));

  Future<void> _select(int? partyId, {int? branchId}) async {
    if (targetedRefund &&
        (partyId != party || branchId != null && branchId != branch)) {
      throw const PermissionFailure();
    }
    if (partyId != null &&
        partyId != party &&
        !eligibleParties.containsKey(partyId)) {
      throw const PermissionFailure();
    }
    ready = false;
    party = partyId;
    final branchChanged = branchId != null && branchId != branch;
    branch = branchId ?? branch;
    if (branchChanged) {
      final (lastCash, _) = await refs.lastChoices(userId, branch, type);
      _lastCashAccount = lastCash;
      await _loadPickerBalances();
    }
    dirty = true;
    manual = false;
    lines = [PaymentEntry()];
    await details();
    lines.single.account = defaultCashAccount;
    ready = true;
  }

  Future<void> _loadPickerBalances() async {
    try {
      pickerBalances = await refs.balancesForBranch(branch);
    } catch (_) {
      pickerBalances = const {};
    }
  }

  Future<void> details() async {
    docs = [];
    balances = [];
    if (!type.genericEditable) return;
    quotes.clear();
    originals.clear();
    accounts = (await repo.getFinancialAccounts(branch)).fold(
      (f) => throw f,
      (v) =>
          v
              .where(
                (a) =>
                    a.isActive && (a.branchId == null || a.branchId == branch),
              )
              .toList()
            ..sort((a, b) {
              final byName = a.name.toLowerCase().compareTo(
                b.name.toLowerCase(),
              );
              return byName == 0 ? a.id.compareTo(b.id) : byName;
            }),
    );
    if (targetedRefund) {
      accounts = accounts
          .where((a) => a.currencyId == returnAmount?.currencyId)
          .toList();
    }
    if (party == null) return;
    balances = (await repo.getPartyBalances(
      party!,
      branchId: branch,
    )).fold((f) => throw f, (v) => v);
    if (refund) {
      final returns = await refs.returns(
        party!,
        branch,
        customerRefund,
        returnId: returnId,
        amount: returnAmount,
      );
      if (targetedRefund && editable && returns.length != 1) {
        throw const ValidationFailure(messageKey: KeyText.empty);
      }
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

  Future<void> prepareReceipt(int currencyId) => run(() async {
    await refs.load();
    party = await refs.supplierParty(supplier!);
    accounts = (await repo.getFinancialAccounts(branch)).fold(
      (f) => throw f,
      (v) => v
          .where(
            (a) => a.isActive && (a.branchId == null || a.branchId == branch),
          )
          .toList(),
    );
    await rates(extra: currencyId);
    ready = true;
  });
  Future<void> rates({int? extra}) async {
    quotes.clear();
    for (final id in {
      ?extra,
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

  void addLine() {
    if (targetedRefund) return;
    final account = lines.lastOrNull?.account ?? defaultCashAccount;
    final remaining = account == null
        ? null
        : unallocatedInCurrency(account.currencyId);
    lines.add(
      PaymentEntry(
        account: account,
        text: remaining?.isPositive == true ? remaining!.toPlainString() : '',
      ),
    );
    amountChanged();
  }

  void removeLine(PaymentEntry line) {
    if (lines.length <= 1) return;
    lines.remove(line);
    amountChanged();
  }

  void amountChanged() {
    if (targetedRefund) {
      final line = lines.single;
      line.sources
        ..clear()
        ..[returnId!] = returnAmount!.toPlainString();
      change();
      return;
    }
    change();
    if (!manual) auto();
  }

  void auto() {
    manual = false;
    try {
      plan.distribute(lines, docs, auto: true);
      change();
    } catch (_) {
      error = KeyText.fxRequired;
      refresh();
    }
  }

  Future<void> save(bool post) => run(() async {
    if (!editable) return;
    validateLines = true;
    if (party == null || (refund && refundToCustomer == null)) {
      throw const ValidationFailure(messageKey: KeyText.required);
    }
    if (!eligibleParties.containsKey(party) && party != saved?.partyId) {
      throw const PermissionFailure();
    }
    if (lines.isEmpty || lines.any((l) => l.account == null))
      throw const ValidationFailure(messageKey: KeyText.required);
    if (lines.any((l) => !l.amount.isPositive))
      throw const ValidationFailure(messageKey: KeyText.positiveAmount);
    if (!refund &&
        lines.any(
          (l) =>
              l.account!.currencyId != refs.base &&
              !quotes.containsKey((l.account!.currencyId, plan.lineSide)),
        ))
      throw const ValidationFailure(messageKey: KeyText.fxRequired);
    final d = draft();
    if (targetedRefund &&
        (d.lines.length != 1 ||
            d.allocations.length != 1 ||
            d.allocations.single.documentId != returnId ||
            d.allocations.single.documentKind !=
                PaymentAllocationDocumentKind.purchaseReturn ||
            d.allocations.single.settledAmount != returnAmount ||
            d.lines.single.amount != returnAmount)) {
      throw const ValidationFailure(messageKey: KeyText.overAllocated);
    }
    if (targetedRefund && (id == null || saved == null))
      throw const PermissionFailure();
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
    await refs.rememberChoices(
      userId,
      branch,
      type,
      cash: lines
          .where(
            (line) =>
                line.method == PaymentMethod.cash &&
                line.account?.type == 'CASH',
          )
          .firstOrNull
          ?.account
          ?.id,
      reason: reason,
    );
    if (post) {
      final result = await repo.postPayment(id!);
      await reread();
      result.fold((f) => throw f, (_) {});
      notice = KeyText.postedMessage;
    } else {
      notice = KeyText.saved;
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
    notice = KeyText.reversedMessage;
  });
  Future<void> apply(AdvanceApplicationDraft d) => run(() async {
    (await repo.applyAdvance(d)).fold((f) => throw f, (_) {});
    advanceInputs.clear();
    await details();
    notice = KeyText.postedMessage;
  });
}
