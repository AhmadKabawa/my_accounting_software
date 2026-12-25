import 'package:flutter/widgets.dart';

import '../domain/purchase_invoice_reference_data.dart';

/// Creating a missing supplier from inside the invoice. The editor belongs to
/// the parties feature, so the application composition layer implements this.
abstract interface class PurchaseQuickCreate {
  bool get canCreateSupplier;

  /// The saved supplier, or null when cancelled.
  Future<PurchaseSupplierOption?> supplier(BuildContext context);
}
