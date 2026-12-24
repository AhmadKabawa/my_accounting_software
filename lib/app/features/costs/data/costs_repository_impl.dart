import 'package:accounting_software/app/core/foundation/costs/cost_input_validator.dart';
import 'package:accounting_software/app/core/foundation/costs/accounting_cost_operations.dart';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/features/costs/data/costs_remote_data_source.dart';
import 'package:accounting_software/app/features/costs/domain/cost_adjustment.dart';
import 'package:accounting_software/app/features/costs/domain/cost_change_preview.dart';
import 'package:accounting_software/app/features/costs/domain/cost_entry.dart';
import 'package:accounting_software/app/features/costs/domain/cost_currency.dart';
import 'package:accounting_software/app/features/costs/domain/costs_query.dart';
import 'package:accounting_software/app/features/costs/domain/costs_repository.dart';

class CostsRepositoryImpl implements CostsRepository {
  const CostsRepositoryImpl(this._remote);
  final CostsRemoteDataSource _remote;
  @override
  bool get searchWasTruncated => _remote.searchWasTruncated;

  @override
  Future<Either<Failure, List<CostCurrency>>> getActiveCurrencies() async =>
      (await _remote.getActiveCurrencies()).toEither();

  @override
  Future<Either<Failure, PagedResult<CostEntry>>> getCosts(
    CostsQuery query,
  ) async {
    final result = await _remote.getCosts(query);
    return switch (result) {
      ApiSuccess(:final data) => Right(
        PagedResult(
          items: data.items,
          totalCount: data.totalCount,
          currentPage: data.currentPage,
          totalPages: data.totalPages,
        ),
      ),
      ApiFailure(:final exception) => Left(ExceptionMapper.map(exception)),
    };
  }

  @override
  Future<Either<Failure, PagedResult<CostAdjustment>>> getHistory({
    required int page,
    required int pageSize,
    int? productId,
    DateTime? from,
    DateTime? to,
  }) async {
    final result = await _remote.getHistory(
      page: page,
      pageSize: pageSize,
      productId: productId,
      from: from,
      to: to,
    );
    return switch (result) {
      ApiSuccess(:final data) => Right(
        PagedResult(
          items: data.items,
          totalCount: data.totalCount,
          currentPage: data.currentPage,
          totalPages: data.totalPages,
        ),
      ),
      ApiFailure(:final exception) => Left(ExceptionMapper.map(exception)),
    };
  }

  @override
  Future<Either<Failure, List<int>>> getProductVariantIds(
    int productId,
  ) async => (await _remote.getProductVariantIds(productId)).toEither();

  @override
  Future<Either<Failure, List<CostChangePreview>>> previewChange({
    required List<int> variantIds,
    required String newCost,
    CostCurrency? currency,
  }) async => (await _remote.previewChange(
    variantIds: variantIds,
    newCost: newCost,
    currency: currency,
  )).toEither();

  @override
  Future<Either<Failure, CostBatchResult>> setVariantsCost({
    required List<int> variantIds,
    required String cost,
    required int currencyId,
    required String reason,
  }) async {
    final ids = variantIds.toSet().toList();
    if (CostInputValidator.validateCost(cost) != null ||
        ids.isEmpty ||
        ids.length > 500 ||
        ids.any((id) => id <= 0) ||
        reason.trim().isEmpty ||
        reason.trim().runes.length > 500 ||
        currencyId <= 0) {
      return const Left(ValidationFailure());
    }
    return (await _remote.setVariantsCost(
      variantIds: ids,
      cost: cost,
      currencyId: currencyId,
      reason: reason,
    )).toEither();
  }

  @override
  Future<Either<Failure, Unit>> setVariantCost({
    required int variantId,
    required String cost,
    required int currencyId,
    required String reason,
  }) async => (await _remote.setVariantCost(
    variantId: variantId,
    cost: cost,
    currencyId: currencyId,
    reason: reason,
  )).toEither();

  @override
  Future<Either<Failure, Unit>> setModelCost({
    required int productId,
    required String cost,
    required int currencyId,
    required String reason,
  }) async => (await _remote.setModelCost(
    productId: productId,
    cost: cost,
    currencyId: currencyId,
    reason: reason,
  )).toEither();
}
