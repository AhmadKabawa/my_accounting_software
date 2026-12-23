import 'package:decimal/decimal.dart';

enum ProductCostMeasureKind { average, lastPurchase }

typedef ProductCostMeasure = ({
  ProductCostMeasureKind kind,
  int? currencyId,
  Decimal? minimum,
  Decimal? maximum,
  int distinctCount,
  int missingCount,
  int variantCount,
  Set<int> variantIds,
});
