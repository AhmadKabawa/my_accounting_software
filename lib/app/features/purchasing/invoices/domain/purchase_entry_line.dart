import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

class PurchaseEntryLine extends Equatable {
  const PurchaseEntryLine({
    required this.variantId,
    required this.warehouseId,
    required this.quantity,
    required this.unitCost,
  });

  final int variantId;
  final int warehouseId;
  final Decimal quantity;
  final Decimal unitCost;

  @override
  List<Object?> get props => [variantId, warehouseId, quantity, unitCost];
}
