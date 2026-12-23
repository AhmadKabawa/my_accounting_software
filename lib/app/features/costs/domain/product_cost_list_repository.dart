import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_cost_measure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'cost_entry.dart';
import 'costs_query.dart';

class ProductCostRow {
  const ProductCostRow({
    required this.id,
    required this.name,
    required this.updatedAt,
    required this.measures,
  });

  final int id;
  final String name;
  final DateTime? updatedAt;
  final List<ProductCostMeasure> measures;
}

typedef ProductCostVariants = ({List<CostEntry> rows, bool truncated});

abstract interface class ProductCostListRepository {
  Future<Either<Failure, PaginatedResult<ProductCostRow>>> page(
    CostsQuery query,
  );

  Future<Either<Failure, ProductCostVariants>> variants(
    int productId, {
    required int? currencyId,
  });
}
