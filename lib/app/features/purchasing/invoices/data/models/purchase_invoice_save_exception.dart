import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/models/purchase_invoice_model.dart';

class PurchaseInvoiceSaveException extends AppException {
  const PurchaseInvoiceSaveException({
    required this.invoiceId,
    required this.cause,
    required this.current,
    required this.cleanupFailed,
  }) : super(message: 'Purchase invoice save requires reconciliation');

  final int invoiceId;
  final AppException cause;
  final PurchaseInvoiceModel? current;
  final bool cleanupFailed;
}
