import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/core/presentation/state_management/base_cubit.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_access.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_save_failure.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoices_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_editor_state.dart';

part 'purchase_invoice_payment.dart';

class PurchaseInvoiceEditorCubit
    extends BaseCubit<PurchaseInvoiceEditorState, PurchaseInvoiceEditorEffect> {
  PurchaseInvoiceEditorCubit({
    required PurchaseInvoicesRepository repository,
    required AccessSnapshot? Function() readAccess,
  }) : _repository = repository,
       _readAccess = readAccess,
       super(const PurchaseInvoiceEditorInitial());

  final PurchaseInvoicesRepository _repository;
  final AccessSnapshot? Function() _readAccess;
  int _request = 0;
  Future<void> Function()? _payment;
  int? _paymentInvoice;
  void _startPayment(PurchaseInvoiceEditorReady current) =>
      emit(_busy(current, PurchaseInvoiceEditorOperation.posting));

  /// New forms may be incomplete; only save sends a complete validated draft.
  void startNew(int branchId) {
    if (_isBusy) return;
    ++_request;
    if (!_canEdit(branchId)) {
      emit(const PurchaseInvoiceEditorDenied());
      return;
    }
    emit(
      PurchaseInvoiceEditorReady(
        branchId: branchId,
        canEdit: true,
        canPost: false,
      ),
    );
  }

  Future<void> load(int id) async {
    if (_isBusy) return;
    final request = ++_request;
    if (!PurchaseInvoiceAccess.can(
      _readAccess(),
      PurchaseInvoiceAccess.viewPermission,
    )) {
      emit(const PurchaseInvoiceEditorDenied());
      return;
    }
    emit(const PurchaseInvoiceEditorLoading());
    final result = await _repository.getInvoice(id);
    if (!_isCurrent(request)) return;
    result.fold(
      (failure) => emit(PurchaseInvoiceEditorLoadFailed(failure)),
      (invoice) => _showInvoice(invoice),
    );
  }

  /// Caller owns incomplete inputs; a complete draft is preserved here when
  /// navigating within the editor. This method never writes to the server.
  void setDraft(PurchaseInvoiceDraft draft) {
    final current = state;
    if (current is! PurchaseInvoiceEditorReady ||
        current.isBusy ||
        current.requiresReview ||
        current.readOnly ||
        !_canEdit(draft.branchId)) {
      return;
    }
    emit(
      PurchaseInvoiceEditorReady(
        branchId: draft.branchId,
        canEdit: true,
        canPost: false,
        invoice: current.invoice,
        draft: draft,
      ),
    );
  }

  Future<void> save() async {
    final current = state;
    if (current is! PurchaseInvoiceEditorReady ||
        current.isBusy ||
        current.requiresReview ||
        current.readOnly) {
      return;
    }
    final draft = current.draft;
    if (draft == null) return;
    if (!_canEdit(draft.branchId) ||
        (current.invoice != null && !_canEdit(current.invoice!.branchId))) {
      emit(const PurchaseInvoiceEditorDenied());
      return;
    }
    final warehouses = PurchaseInvoiceAccess.receivingWarehouseIds(
      _readAccess(),
    );
    if (draft.lines.any((line) => !warehouses.contains(line.warehouseId))) {
      _showFailure(current, const PermissionFailure());
      return;
    }

    final request = ++_request;
    emit(_busy(current, PurchaseInvoiceEditorOperation.saving));
    final id = current.invoice?.id;
    final result = id == null
        ? await _repository.createDraft(draft)
        : await _repository.updateDraft(id, draft);
    if (!_isCurrent(request)) return;

    result.fold(
      (failure) {
        if (failure is PurchaseInvoiceSaveFailure) {
          final persisted = failure.current;
          if (persisted != null &&
              !PurchaseInvoiceAccess.canView(
                _readAccess(),
                persisted.branchId,
              )) {
            emit(const PurchaseInvoiceEditorDenied());
            return;
          }
          emit(
            PurchaseInvoiceEditorReady(
              branchId: persisted?.branchId ?? draft.branchId,
              canEdit: false,
              canPost: false,
              invoice: persisted,
              failure: failure,
              requiresReview: true,
              recoveryId: failure.invoiceId,
            ),
          );
        } else {
          _showFailure(current, failure);
        }
      },
      (invoice) {
        if (_showInvoice(invoice))
          emitEffect(PurchaseInvoiceEditorEffect.saved);
      },
    );
  }

  /// Explicit recovery action following a partial/ambiguous save.
  Future<void> reloadForReview() async {
    final current = state;
    if (current is! PurchaseInvoiceEditorReady || !current.requiresReview) {
      return;
    }
    final id = current.recoveryId;
    if (id != null) await load(id);
  }

  /// Credit posting only. Receipt-payment orchestration is a separate action
  /// and must never retry this invoice RPC after a successful posting.
  Future<void> postOnCredit() async {
    final current = state;
    if (current is! PurchaseInvoiceEditorReady ||
        current.isBusy ||
        current.requiresReview ||
        current.draft != null) {
      return;
    }
    final invoice = current.invoice;
    if (invoice == null || !invoice.isDraft || invoice.items.isEmpty) return;
    if (!_canPost(invoice.branchId)) {
      emit(const PurchaseInvoiceEditorDenied());
      return;
    }

    final request = ++_request;
    emit(_busy(current, PurchaseInvoiceEditorOperation.posting));
    final result = await _repository.postInvoice(invoice.id);
    if (!_isCurrent(request)) return;
    final failure = result.fold<Failure?>((error) => error, (_) => null);

    // Even a transport failure can occur after the RPC commits. Always reload
    // before offering another mutation; ERP02/ERP30 are covered too.
    final latest = await _repository.getInvoice(invoice.id);
    if (!_isCurrent(request)) return;
    latest.fold(
      (error) => emit(
        PurchaseInvoiceEditorReady(
          branchId: invoice.branchId,
          canEdit: false,
          canPost: false,
          invoice: invoice,
          failure: failure ?? error,
          requiresReview: true,
          recoveryId: invoice.id,
        ),
      ),
      (updated) {
        final accepted = _showInvoice(
          updated,
          failure:
              failure ??
              (updated.isPosted
                  ? null
                  : const ValidationFailure(
                      messageKey: ErpErrorKeys.docBadTransition,
                    )),
        );
        if (accepted && failure == null && updated.isPosted) {
          emitEffect(PurchaseInvoiceEditorEffect.posted);
        }
      },
    );
  }

  /// Deletes a saved draft. False leaves the document on screen for review.
  Future<bool> deleteDraft() async {
    final current = state;
    if (current is! PurchaseInvoiceEditorReady ||
        current.isBusy ||
        current.requiresReview ||
        current.readOnly) {
      return false;
    }
    final invoice = current.invoice;
    if (invoice == null || !_canEdit(invoice.branchId)) return false;
    final request = ++_request;
    emit(_busy(current, PurchaseInvoiceEditorOperation.deleting));
    final result = await _repository.deleteDraft(invoice.id);
    if (!_isCurrent(request)) return false;
    return result.fold((failure) {
      _showFailure(current, failure);
      return false;
    }, (_) => true);
  }

  bool _showInvoice(PurchaseInvoice invoice, {Failure? failure}) {
    final access = _readAccess();
    if (!PurchaseInvoiceAccess.canView(access, invoice.branchId)) {
      emit(
        PurchaseInvoiceEditorDenied(
          branchDenied: PurchaseInvoiceAccess.can(
            access,
            PurchaseInvoiceAccess.viewPermission,
          ),
        ),
      );
      return false;
    }
    emit(
      PurchaseInvoiceEditorReady(
        branchId: invoice.branchId,
        canEdit: invoice.isDraft && _canEdit(invoice.branchId),
        canPost: invoice.isDraft && _canPost(invoice.branchId),
        invoice: invoice,
        failure: failure,
      ),
    );
    return true;
  }

  PurchaseInvoiceEditorReady _busy(
    PurchaseInvoiceEditorReady current,
    PurchaseInvoiceEditorOperation operation,
  ) => PurchaseInvoiceEditorReady(
    branchId: current.branchId,
    canEdit: current.canEdit,
    canPost: current.canPost,
    invoice: current.invoice,
    draft: current.draft,
    operation: operation,
  );

  void _showFailure(PurchaseInvoiceEditorReady current, Failure failure) {
    if (!PurchaseInvoiceAccess.canView(_readAccess(), current.branchId)) {
      emit(const PurchaseInvoiceEditorDenied());
      return;
    }
    emit(
      PurchaseInvoiceEditorReady(
        branchId: current.branchId,
        canEdit: current.canEdit && _canEdit(current.branchId),
        canPost: false,
        invoice: current.invoice,
        draft: current.draft,
        failure: failure,
      ),
    );
  }

  bool _canEdit(int branchId) => PurchaseInvoiceAccess.canOperate(
    _readAccess(),
    branchId,
    PurchaseInvoiceAccess.createPermission,
  );

  bool _canPost(int branchId) => PurchaseInvoiceAccess.canOperate(
    _readAccess(),
    branchId,
    PurchaseInvoiceAccess.postPermission,
  );

  bool get _isBusy {
    final current = state;
    return current is PurchaseInvoiceEditorReady && current.isBusy;
  }

  bool _isCurrent(int request) => !isClosed && request == _request;
}
