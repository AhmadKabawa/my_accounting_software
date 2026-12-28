import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';

import 'product_price_alerts.dart';

abstract interface class PriceAlertsRepository {
  Future<Either<Failure, PriceAlertsPage>> readPage({
    required int priceListId,
    required String? type,
    required String search,
    required int offset,
    required int limit,
  });
}
