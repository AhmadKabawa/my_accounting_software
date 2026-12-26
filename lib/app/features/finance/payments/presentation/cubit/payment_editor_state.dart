part of 'payment_editor_cubit.dart';

sealed class PaymentEditorState extends Equatable {
  const PaymentEditorState(this.data);
  final PaymentEditorData? data;

  @override
  List<Object?> get props => [data];
}

final class PaymentEditorLoading extends PaymentEditorState {
  const PaymentEditorLoading([super.data]);
}

final class PaymentEditorUnavailable extends PaymentEditorState {
  const PaymentEditorUnavailable(super.data);
}

final class PaymentEditorEditing extends PaymentEditorState {
  const PaymentEditorEditing(super.data);
}

final class PaymentEditorReadOnly extends PaymentEditorState {
  const PaymentEditorReadOnly(super.data);
}

/// Immutable snapshot of the form and its dependencies at an emission.
final class PaymentEditorData extends Equatable {
  PaymentEditorData._(PaymentEditorCubit c)
    : id = c.id,
      branch = c.branch,
      party = c.party,
      reason = c.reason,
      type = c.type,
      status = c.saved?.status,
      date = c.date,
      reference = c.reference,
      reverseReason = c.reverseReason,
      refundToCustomer = c.refundToCustomer,
      busy = c.busy,
      dirty = c.dirty,
      partial = c.partial,
      validateLines = c.validateLines,
      manual = c.manual,
      error = c.error,
      notice = c.notice,
      advanceInputs = Map.unmodifiable(c.advanceInputs),
      accounts = List.unmodifiable(c.accounts),
      balances = List.unmodifiable(c.balances),
      documents = List.unmodifiable(c.docs),
      quotes = Map.unmodifiable(c.quotes),
      lines = List.unmodifiable(c.lines.map(PaymentEditorLineData._));

  final int? id, party, reason;
  final int branch;
  final PaymentVoucherType type;
  final PaymentVoucherStatus? status;
  final DateTime date;
  final String reference, reverseReason;
  final bool? refundToCustomer;
  final bool busy, dirty, partial, validateLines, manual;
  final AppKey? error, notice;
  final Map<int, String> advanceInputs;
  final List<FinancialAccountOption> accounts;
  final List<PartyBalance> balances;
  final List<Doc> documents;
  final Map<(int, String), PaymentExchangeRate> quotes;
  final List<PaymentEditorLineData> lines;

  @override
  List<Object?> get props => [
    id,
    branch,
    party,
    reason,
    type,
    status,
    date,
    reference,
    reverseReason,
    refundToCustomer,
    busy,
    dirty,
    partial,
    validateLines,
    manual,
    error,
    notice,
    advanceInputs,
    accounts,
    balances,
    documents,
    quotes,
    lines,
  ];
}

final class PaymentEditorLineData extends Equatable {
  PaymentEditorLineData._(PaymentEntry line)
    : account = line.account,
      text = line.text,
      method = line.method,
      reference = line.reference,
      notes = line.notes,
      sources = Map.unmodifiable(line.sources);

  final FinancialAccountOption? account;
  final String text;
  final PaymentMethod method;
  final String? reference, notes;
  final Map<int, String> sources;

  @override
  List<Object?> get props => [account, text, method, reference, notes, sources];
}
