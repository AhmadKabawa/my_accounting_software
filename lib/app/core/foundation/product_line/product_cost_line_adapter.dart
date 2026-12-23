import 'package:flutter/widgets.dart';

import 'product_cost_measure.dart';

export 'product_cost_measure.dart';

/// Presents server-authorized cost partitions using the catalog's product line.
abstract interface class ProductCostLineAdapter {
  Widget costLine({
    required int productId,
    required Widget identity,
    required List<ProductCostMeasure> measures,
    required bool expanded,
    required VoidCallback onToggle,
    required ValueChanged<Set<int>>? onOpenCost,
  });
}
