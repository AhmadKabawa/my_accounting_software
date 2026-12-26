import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';

class PurchaseProposalLine {
  const PurchaseProposalLine({required this.variantId,required this.productId,
    required this.product,required this.variant,required this.sku,required this.quantity});
  final int variantId,productId;
  final String product,variant,sku;
  final Decimal quantity;
}

class PurchaseProposal {
  const PurchaseProposal({required this.warehouseId,required this.lines});
  final int warehouseId;
  final List<PurchaseProposalLine> lines;
}

/// Composition root supplies the implementation. Inventory never imports
/// purchasing and never creates an invoice or supplies a supplier/price.
typedef PurchaseProposalLauncher = Future<void> Function(BuildContext,PurchaseProposal);
