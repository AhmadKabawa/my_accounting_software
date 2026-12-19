import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';

/// The request changed or might have changed the saved draft. The editor must
/// show the partial-save banner and use [current] rather than retry blindly.
class PurchaseInvoiceSaveFailure extends Failure {
  PurchaseInvoiceSaveFailure({
    required this.invoiceId,
    required this.cause,
    required this.current,
    required this.cleanupFailed,
  }) : super(messageKey: cause.messageKey);

  final int invoiceId;
  final Failure cause;

  /// Latest persisted state, null if the recovery read failed.
  final PurchaseInvoice? current;

  /// True if deleting a newly created, incomplete draft could not be confirmed.
  final bool cleanupFailed;

  @override
  List<Object?> get props => [
    ...super.props,
    invoiceId,
    cause,
    current,
    cleanupFailed,
  ];
}
