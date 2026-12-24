import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'cost_change_preview.dart';
import 'cost_currency.dart';

class CostBatchResult {
  const CostBatchResult({required this.batchId, required this.affectedCount});
  final String batchId;
  final int affectedCount;
}

/// A narrow injected port owned by no feature. The composition root supplies
/// the existing CostsRepository; no other feature implements cost RPCs.
abstract interface class AccountingCostOperations {
  Future<Either<Failure, List<CostCurrency>>> getActiveCurrencies();
  Future<Either<Failure, List<CostChangePreview>>> previewChange({
    required List<int> variantIds,
    required String newCost,
    CostCurrency? currency,
  });
  Future<Either<Failure, Unit>> setVariantCost({
    required int variantId,
    required String cost,
    required int currencyId,
    required String reason,
  });
  Future<Either<Failure, Unit>> setModelCost({
    required int productId,
    required String cost,
    required int currencyId,
    required String reason,
  });
  Future<Either<Failure, CostBatchResult>> setVariantsCost({
    required List<int> variantIds,
    required String cost,
    required int currencyId,
    required String reason,
  });
}
