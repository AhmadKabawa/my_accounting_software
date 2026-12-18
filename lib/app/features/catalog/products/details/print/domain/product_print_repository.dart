import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';

import 'product_print_data.dart';
import 'product_print_selection.dart';

abstract interface class ProductPrintRepository {
  Future<Either<Failure, ProductPrintData>> load({
    required List<int> variantIds,
    required ProductPrintSelection selection,
  });
}
