import 'package:accounting_software/app/core/foundation/costs/accounting_cost_operations.dart';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/features/costs/domain/cost_adjustment.dart';
import 'package:accounting_software/app/features/costs/domain/cost_change_preview.dart';
import 'package:accounting_software/app/features/costs/domain/cost_entry.dart';
import 'package:accounting_software/app/features/costs/domain/cost_currency.dart';
import 'package:accounting_software/app/features/costs/domain/costs_query.dart';

abstract interface class CostsRepository implements AccountingCostOperations {
  bool get searchWasTruncated;
  Future<Either<Failure, List<CostCurrency>>> getActiveCurrencies();
  Future<Either<Failure, PagedResult<CostEntry>>> getCosts(CostsQuery query);
  Future<Either<Failure, PagedResult<CostAdjustment>>> getHistory({
    required int page,
    required int pageSize,
    int? productId,
    DateTime? from,
    DateTime? to,
  });
  Future<Either<Failure, List<int>>> getProductVariantIds(int productId);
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
}
