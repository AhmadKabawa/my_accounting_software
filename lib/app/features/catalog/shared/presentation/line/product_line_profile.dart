import '../../domain/product_rollup_repository.dart';

enum ProductLineDetail { variants, matrix, measureGrid }

/// The profile declares what a caller can render. It never grants access;
/// repositories must request only measurements authorized for the current scope.
class ProductLineProfile {
  const ProductLineProfile({
    required this.measures,
    required this.detail,
    this.editable = const {},
  });

  final Set<ProductRollupMeasure> measures;
  final ProductLineDetail detail;
  final Set<ProductRollupMeasure> editable;

  static const catalog = ProductLineProfile(
    measures: {ProductRollupMeasure.price, ProductRollupMeasure.quantity},
    detail: ProductLineDetail.variants,
  );

  static const details = ProductLineProfile(
    measures: {
      ProductRollupMeasure.price,
      ProductRollupMeasure.quantity,
      ProductRollupMeasure.averageCost,
    },
    detail: ProductLineDetail.measureGrid,
  );

  static const purchase = ProductLineProfile(
    measures: {
      ProductRollupMeasure.quantity,
      ProductRollupMeasure.purchaseUnitCost,
    },
    detail: ProductLineDetail.matrix,
  );

  static const costs = ProductLineProfile(
    measures: {
      ProductRollupMeasure.averageCost,
      ProductRollupMeasure.lastPurchaseCost,
    },
    detail: ProductLineDetail.measureGrid,
  );

  static const pricing = ProductLineProfile(
    measures: {ProductRollupMeasure.price},
    detail: ProductLineDetail.measureGrid,
  );
}
