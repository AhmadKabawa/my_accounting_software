import 'package:equatable/equatable.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';

sealed class PurchaseInvoiceEditorState extends Equatable {
  const PurchaseInvoiceEditorState();

  @override
  List<Object?> get props => const [];
}

class PurchaseInvoiceEditorInitial extends PurchaseInvoiceEditorState {
  const PurchaseInvoiceEditorInitial();
}

class PurchaseInvoiceEditorLoading extends PurchaseInvoiceEditorState {
  const PurchaseInvoiceEditorLoading();
}

class PurchaseInvoiceEditorDenied extends PurchaseInvoiceEditorState {
  const PurchaseInvoiceEditorDenied({this.branchDenied = false});

  final bool branchDenied;

  @override
  List<Object?> get props => [branchDenied];
}

class PurchaseInvoiceEditorLoadFailed extends PurchaseInvoiceEditorState {
  const PurchaseInvoiceEditorLoadFailed(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

enum PurchaseInvoiceEditorOperation { idle, saving, posting, deleting }

class PurchaseInvoiceEditorReady extends PurchaseInvoiceEditorState {
  const PurchaseInvoiceEditorReady({
    required this.branchId,
    required this.canEdit,
    required this.canPost,
    this.invoice,
    this.draft,
    this.operation = PurchaseInvoiceEditorOperation.idle,
    this.failure,
    this.requiresReview = false,
    this.recoveryId,
  });

  final int branchId;
  final bool canEdit;
  final bool canPost;
  final PurchaseInvoice? invoice;
  final PurchaseInvoiceDraft? draft;
  final PurchaseInvoiceEditorOperation operation;
  final Failure? failure;

  /// When true, read the persisted document before another mutation.
  final bool requiresReview;
  final int? recoveryId;

  bool get isBusy => operation != PurchaseInvoiceEditorOperation.idle;
  bool get readOnly => !canEdit || invoice?.isPosted == true;

  @override
  List<Object?> get props => [
    branchId,
    canEdit,
    canPost,
    invoice,
    draft,
    operation,
    failure,
    requiresReview,
    recoveryId,
  ];
}

enum PurchaseInvoiceEditorEffect { saved, posted }
