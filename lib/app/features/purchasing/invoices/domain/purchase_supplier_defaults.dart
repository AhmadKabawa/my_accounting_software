import 'package:equatable/equatable.dart';

class PurchaseSupplierDefaults extends Equatable {
  const PurchaseSupplierDefaults({
    required this.supplierId,
    required this.currencyId,
    required this.paymentTermsDays,
  });

  final int supplierId;
  final int? currencyId;
  final int? paymentTermsDays;

  DateTime? dueDateFor(DateTime invoiceDate) {
    final terms = paymentTermsDays;
    if (terms == null) return null;
    return DateTime(invoiceDate.year, invoiceDate.month, invoiceDate.day + terms);
  }

  @override
  List<Object?> get props => [supplierId, currencyId, paymentTermsDays];
}
