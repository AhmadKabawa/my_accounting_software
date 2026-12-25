import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'purchase_invoice_print_data.dart';

abstract interface class PurchaseInvoicePrintRepository {
  Future<Either<Failure, PurchaseInvoicePrintData>> load(int id, List<int> currencyIds);
}
