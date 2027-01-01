import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/purchase_return_repository.dart';
import '../domain/purchase_return.dart';
import '../domain/return_access.dart';
import '../domain/return_draft.dart';
import 'localization/return_keys.dart';

sealed class ReturnEditorState extends Equatable {
  const ReturnEditorState();
}

final class ReturnEditorLoading extends ReturnEditorState {
  const ReturnEditorLoading();
  @override
  List<Object?> get props => [];
}

final class ReturnEditorUnavailable extends ReturnEditorState {
  const ReturnEditorUnavailable(this.reason);
  final AppKey reason;
  @override
  List<Object?> get props => [reason];
}

final class ReturnEditorReady extends ReturnEditorState {
  const ReturnEditorReady(this.revision);
  final int revision;
  @override
  List<Object?> get props => [revision];
}

enum ReturnAction { refreshQuote, save, refund, checkRefund, post, retryPost }

typedef LaunchReturnRefund =
    Future<void> Function(
      int returnId,
      Money amount,
      int branch,
      int supplier,
      int? draftId,
    );

class ReturnEditorCubit extends Cubit<ReturnEditorState> {
  ReturnEditorCubit(
    this.repository,
    this.access, {
    this.id,
    this.invoiceId,
    this.warehouse,
    this.variant,
  }) : super(const ReturnEditorLoading());

  final PurchaseReturnRepository repository;
  final ReturnAccess Function() access;
  final int? id, invoiceId, warehouse, variant;
  late ReturnDraft draft = ReturnDraft(
    date: DateTime.now().toUtc(),
    requestId: ReturnDraft.newRequestId(),
    warehouse: warehouse,
  );
  ReturnDraft? _savedDraft;
  PurchaseReturn? record;
  ReturnInvoice? invoice;
  List<ReturnLine> lines = const [];
  ReturnRefund? refund;
  Map<int, Decimal>? balances;
  AppKey? error;
  bool busy = false;
  bool _saveUnavailable = false;
  bool _refundUnknown = false;
  bool _conflict = false;
  int? _savedId;
  int _revision = 0;

  bool get dirty =>
      _savedDraft != draft ||
      (record == null && invoice?.option.id != invoiceId);
  bool get canEdit => record?.status == ReturnStatus.draft || record == null;
  bool get locked =>
      refund != null || record?.refundId != null || _refundUnknown || _conflict;
  bool get canWrite =>
      access().canWrite &&
      (record == null ||
          access()
              .warehouses(record!.branch)
              .any((w) => w.id == record!.warehouse));
  ReturnQuote? _quote;
  bool? _available;
  bool _uncertainSave = false;
  ReturnPreview? get preview {
    final quote = _quote;
    if (dirty || quote == null || !canWrite || !canEdit) return null;
    final pieces = lines.fold(Decimal.zero, (sum, line) => sum + line.quantity);
    return ReturnPreview(pieces, quote.net, quote.tax, quote.total);
  }

  Future<void> _refreshQuote() async {
    _available = null;
    _quote = null;
    final saved = record!;
    final quote = await repository.quote(saved, access());
    if (isClosed || !canWrite || record != saved || dirty) return;
    _quote = quote;
    _available = await repository.availableForPost(saved, access());
  }

  ReturnAction get action {
    if (_refundUnknown) return ReturnAction.checkRefund;
    if (record != null && !dirty && (_quote == null || _available != true))
      return ReturnAction.refreshQuote;
    if (refund?.posted == true || record?.refundId != null)
      return ReturnAction.retryPost;
    if (record == null || dirty || _savedId != null) return ReturnAction.save;
    return draft.settlement == ReturnSettlement.cashRefund
        ? ReturnAction.refund
        : ReturnAction.post;
  }

  AppKey? get disabledReason {
    if (!canWrite || !canEdit) return ReturnKeys.branchDenied;
    if (_conflict) return ReturnKeys.changedElsewhere;
    if (action == ReturnAction.checkRefund) {
      return access().canRefund(record!.branch)
          ? null
          : ReturnKeys.refundPermission;
    }
    if (_saveUnavailable &&
        (action == ReturnAction.save ||
            action == ReturnAction.refund ||
            action == ReturnAction.retryPost && record?.refundId == null))
      return ReturnKeys.missingRpc;
    final original = invoice;
    if (original == null) return ReturnKeys.pickInvoice;
    if (draft.settlement == ReturnSettlement.cashRefund &&
        !access().canRefund(original.option.branch)) {
      return ReturnKeys.refundPermission;
    }
    if (!access()
        .warehouses(original.option.branch)
        .any((w) => w.id == draft.warehouse))
      return ReturnKeys.branchDenied;
    if (action == ReturnAction.save && !draft.validFor(original))
      return ReturnKeys.invalidDraft;
    if (action == ReturnAction.refund && preview?.total.isPositive != true)
      return ReturnKeys.invalidDraft;
    return null;
  }

  void _ready() {
    if (!isClosed) emit(ReturnEditorReady(++_revision));
  }

  Future<bool> _resumeInvoice() async {
    final repo = repository;
    final original = invoice!;
    if (repo is! ReturnRecovery) return false;
    final scope = access().snapshot;
    final pending = await (repo as ReturnRecovery).pendingReturn(original, access());
    if (isClosed || scope != access().snapshot || !canWrite) throw const PermissionFailure();
    if (pending == null) return false;
    draft = pending.$1;
    _uncertainSave = true;
    if (pending.$2 != null) {
      // Reconcile and acknowledge through the same receipt before editing.
      final saved = await repository.detail(pending.$2!, access());
      final items = await repository.lines(saved, access());
      if (isClosed || scope != access().snapshot || saved.invoiceId != original.option.id) {
        throw const PermissionFailure();
      }
      await (repo as ReturnRecovery).acknowledgeReturn(original, draft.requestId);
      if (isClosed || scope != access().snapshot) throw const PermissionFailure();
      record = saved;
      lines = items;
      final server = _fromRecord(saved, items);
      _conflict = server != draft;
      draft = server;
      _savedDraft = server;
      _uncertainSave = false;
      if (_conflict) error = ReturnKeys.changedElsewhere;
      await _recover();
    }
    return true;
  }

  Future<void> load() async {
    emit(const ReturnEditorLoading());
    try {
      if (id != null) {
        final saved = await repository.detail(id!, access());
        final savedLines = await repository.lines(saved, access());
        record = saved;
        lines = savedLines;
        draft = _fromRecord(saved, savedLines);
        if (canEdit && canWrite && access().can(ReturnAccess.invoiceRead)) {
          invoice = await repository.invoice(saved.invoiceId, access());
          await _loadStock();
          await _recover();
        }
      } else if (canWrite) {
        if (invoiceId != null) {
          invoice = await repository.invoice(invoiceId!, access());
          _checkOpeningVariant();
          await _resumeInvoice();
          await _loadStock();
        }
      } else {
        throw const PermissionFailure();
      }
      if (!_uncertainSave) _savedDraft = draft;
      if (record != null && invoice != null && canWrite && canEdit) {
        try {
          await _refreshQuote();
        } catch (failure) {
          error = _message(failure);
        }
      }
      _ready();
    } catch (failure) {
      if (!isClosed) emit(ReturnEditorUnavailable(_message(failure)));
    }
  }

  void _checkOpeningVariant() {
    if (variant != null &&
        invoice?.lines.any((l) => l.variantId == variant) != true) {
      invoice = null;
      throw const NotFoundFailure();
    }
  }

  Future<void> selectInvoice(int value) => _run(() async {
    if (record != null || locked || !canWrite) return;
    invoice = await repository.invoice(value, access());
    _checkOpeningVariant();
    if (await _resumeInvoice()) {
      await _loadStock();
      if (record != null && canEdit) await _refreshQuote();
      return;
    }
    if (!access()
        .warehouses(invoice!.option.branch)
        .any((w) => w.id == draft.warehouse)) {
      draft = draft.change(clearWarehouse: true);
    }
    draft = draft.change(quantities: const {});
    await _loadStock();
  });

  Future<void> selectWarehouse(int? value) => _run(() async {
    if (locked || !canWrite) return;
    draft = draft.change(warehouse: value, clearWarehouse: value == null);
    await _loadStock();
  });

  Future<void> _loadStock() async {
    balances = null;
    if (!access().can(ReturnAccess.stockRead)) return;
    if (invoice case final original?) {
      if (draft.warehouse case final id?) {
        if (access()
            .warehouses(original.option.branch)
            .any((w) => w.id == id)) {
          try {
            balances = await repository.stock(original, id, access());
          } catch (failure) {
            error = _message(failure);
          }
        }
      }
    }
  }

  void update(ReturnDraft value) {
    if (busy || locked || !canEdit || !canWrite) return;
    draft = value;
    error = null;
    _ready();
  }

  void discard() {
    if (_savedDraft case final baseline?) draft = baseline;
    if (record == null && invoice?.option.id != invoiceId) invoice = null;
    _ready();
  }

  void quantity(int item, String value) =>
      update(draft.change(quantities: {...draft.quantities, item: value}));

  void fillAvailable() {
    final original = invoice;
    if (original == null) return;
    final remaining = {...?balances};
    final values = <int, String>{};
    for (final line in original.lines) {
      if (variant != null && variant != line.variantId) continue;
      final stock = remaining[line.variantId] ?? Decimal.zero;
      if (stock <= Decimal.zero || line.available <= Decimal.zero) continue;
      final amount = stock < line.available ? stock : line.available;
      remaining[line.variantId] = stock - amount;
      values[line.id] = amount.toString();
    }
    update(draft.change(quantities: values));
  }

  Future<void> advance(LaunchReturnRefund launch) => _run(() async {
    if (disabledReason != null) return;
    switch (action) {
      case ReturnAction.refreshQuote:
        await _refreshQuote();
        if (_available == false) error = ReturnKeys.stockChanged;
      case ReturnAction.save:
        await _save();
      case ReturnAction.checkRefund:
        await _recover();
      case ReturnAction.refund:
        await _checkLatest();
        await _recover();
        if (_refundUnknown) return;
        if (refund?.posted != true) {
          final saved = record!;
          await repository.checkRefundService(saved, access());
          if (isClosed || !access().canRefund(saved.branch)) return;
          final reserved = await repository.reserve(saved, access());
          refund = reserved;
          if (reserved.posted) {
            await _post();
            return;
          }
          await _checkLatest();
          if (isClosed) return;
          await launch(
            saved.id,
            preview!.total,
            saved.branch,
            saved.supplierId,
            reserved.id,
          );
          if (isClosed) return;
          await _recover();
        }
        if (refund?.posted == true) await _post();
      case ReturnAction.post:
      case ReturnAction.retryPost:
        await _post();
    }
  });

  Future<void> _save() async {
    final original = invoice!;
    if (record?.settlement == ReturnSettlement.cashRefund) {
      await _recover();
      if (locked) return;
    }
    if (_uncertainSave) {
      if (record == null) {
        _savedId = await repository.findRequest(
          draft.requestId,
          original.option.branch,
          access(),
        );
      } else {
        final latest = await repository.detail(record!.id, access());
        if (latest.version != record!.version) _savedId = latest.id;
      }
      _uncertainSave = false;
    }
    _quote = null;
    _uncertainSave = true;
    _savedId ??= await repository.save(
      draft,
      original,
      access(),
      record: record,
    );
    _uncertainSave = false;
    final saved = await repository.detail(_savedId!, access());
    final savedLines = await repository.lines(saved, access());
    if (repository case final ReturnRecovery recovery) {
      await recovery.acknowledgeReturn(original, draft.requestId);
    }
    record = saved;
    lines = savedLines;
    _savedId = null;
    final persisted = _fromRecord(saved, savedLines);
    if (persisted != draft || saved.invoiceId != original.option.id) {
      _conflict = true;
      error = ReturnKeys.changedElsewhere;
      return;
    }
    _savedDraft = draft;
    await _refreshQuote();
    if (_available == false) error = ReturnKeys.stockChanged;
  }

  ReturnDraft _fromRecord(PurchaseReturn saved, List<ReturnLine> savedLines) =>
      ReturnDraft(
        date: saved.date.toUtc(),
        requestId: draft.requestId,
        warehouse: saved.warehouse,
        reason: saved.reason ?? '',
        notes: saved.notes ?? '',
        settlement: saved.settlement,
        quantities: {
          for (final line in savedLines)
            line.invoiceItem: line.quantity.toString(),
        },
      );

  Future<void> _recover() async {
    final saved = record;
    if (saved == null || saved.settlement != ReturnSettlement.cashRefund)
      return;
    if (!access().canRefund(saved.branch)) {
      _refundUnknown = true;
      error = ReturnKeys.refundPermission;
      return;
    }
    try {
      final allocated = await repository.refund(saved, access());
      if (allocated != null || refund?.posted == true) refund = allocated;
      _refundUnknown = false;
    } catch (failure) {
      _refundUnknown = true;
      error = _message(failure);
    }
  }

  Future<void> _checkLatest() async {
    final saved = record!;
    final current = await repository.detail(saved.id, access());
    if (current.status == ReturnStatus.posted) {
      record = current;
      throw const ValidationFailure(messageKey: ReturnKeys.posted);
    }
    if (current.version != saved.version) {
      // The crashed step may have linked the same voucher before its response was lost.
      if (current.refundId != refund?.id || current.refundId == null) {
        _conflict = true;
        throw const ValidationFailure(messageKey: ReturnKeys.changedElsewhere);
      }
      record = current;
    }
    final original = await repository.invoice(saved.invoiceId, access());
    invoice = original;

    if (!draft.validFor(original))
      throw const ValidationFailure(messageKey: ReturnKeys.stockChanged);
    final previous = _quote;
    await _refreshQuote();
    if (_available != true)
      throw const ValidationFailure(messageKey: ReturnKeys.stockChanged);
    if (previous != _quote)
      throw const ValidationFailure(messageKey: ReturnKeys.reviewQuote);
    if (isClosed || !canWrite) throw const PermissionFailure();
  }

  Future<void> _post() async {
    await _checkLatest();
    final saved = record!;
    if (saved.settlement == ReturnSettlement.cashRefund) {
      await _recover();
      final funded = refund;
      if (_refundUnknown || funded?.posted != true) return;
      if (saved.refundId == null) {
        await repository.link(saved, funded!, access());
        record = await repository.detail(saved.id, access());
      }
    }
    try {
      await repository.post(record!, access());
    } catch (failure) {
      final latest = await repository.detail(saved.id, access());
      if (latest.status != ReturnStatus.posted) rethrow;
    }
    record = await repository.detail(saved.id, access());
  }

  Future<void> _run(Future<void> Function() work) async {
    if (busy || isClosed) return;
    busy = true;
    error = null;
    _ready();
    try {
      await work();
    } catch (failure) {
      if (failure is ReturnSaveUnavailable) _saveUnavailable = true;
      error = _message(failure);
    } finally {
      busy = false;
      _ready();
    }
  }

  AppKey _message(Object failure) => switch (failure) {
    Failure() => failure.messageKey,
    ReturnSaveUnavailable() => ReturnKeys.missingRpc,
    ReturnRefundConflict() => ReturnKeys.refundConflict,
    _ => ErrorKeys.server,
  };
}
