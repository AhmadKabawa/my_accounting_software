import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';

typedef PriceQuote = ({
  int currency, Decimal? current, Decimal proposed, Decimal? difference, DateTime asOf,
});
typedef PriceChange = ({
  int auditId, DateTime at, String operation, String priceId, int variant, int list,
  String? oldAmount, int? oldCurrency, String? newAmount, int? newCurrency, String? actor,
});

abstract interface class ManualPrices {
  Future<Either<Failure, Map<int, PriceQuote>>> preview(
    Set<int> ids, int list, String amount, int currency,
  );
  Future<Either<Failure, List<PriceChange>>> history(
    int product, {int? variant, int? list, int? before},
  );
}
