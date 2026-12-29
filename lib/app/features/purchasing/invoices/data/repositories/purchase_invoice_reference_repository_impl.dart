import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/datasources/purchase_invoice_reference_remote_data_source.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_repository.dart';

class PurchaseInvoiceReferenceRepositoryImpl
    implements PurchaseInvoiceReferenceRepository {
  const PurchaseInvoiceReferenceRepositoryImpl(this._remote);

  final PurchaseInvoiceReferenceRemoteDataSource _remote;

  @override
  Future<Either<Failure, PaginatedResult<PurchaseSupplierOption>>> suppliers({
    required String search,
    required int page,
    Set<int> currencyIds = const {},
    bool includeInactive = false,
  }) async => (await _remote.suppliers(
    search: search,
    page: page,
    currencyIds: currencyIds,
    includeInactive: includeInactive,
  )).toEither();

  @override
  Future<Either<Failure, PurchaseProductOption>> product(int id) async =>
      (await _remote.product(id)).toEither();

  @override
  Future<Either<Failure, PaginatedResult<PurchaseProductOption>>> products({
    required String search,
    required int page,
    Set<int> brandIds = const {},
    Set<int> typeIds = const {},
  }) async => (await _remote.products(
    search: search,
    page: page,
    brandIds: brandIds,
    typeIds: typeIds,
  )).toEither();

  @override
  Future<Either<Failure, PaginatedResult<PurchaseVariantOption>>> variants({
    required String search,
    required int page,
    int? productId,
  }) async => (await _remote.variants(
    search: search,
    page: page,
    productId: productId,
  )).toEither();

  @override
  Future<Either<Failure, PurchaseVariantOption>> variantForBarcode(
    String code,
  ) async => (await _remote.variantForBarcode(code)).toEither();

  @override
  Future<Either<Failure, PaginatedResult<PurchaseCurrencyOption>>> currencies({
    required String search,
    required int page,
  }) async => (await _remote.currencies(search: search, page: page)).toEither();

  @override
  Future<Either<Failure, PurchaseCurrencyOption>> baseCurrency() async =>
      (await _remote.baseCurrency()).toEither();

  @override
  Future<Either<Failure, PaginatedResult<PurchaseWarehouseOption>>> warehouses({
    required Set<int> allowedIds,
    required int page,
    required String search,
  }) async => (await _remote.warehouses(
    allowedIds: allowedIds,
    page: page,
    search: search,
  )).toEither();

  @override
  Future<Either<Failure, PaginatedResult<PurchaseAccountOption>>> accounts({
    required int branchId,
    required int currencyId,
    required int page,
    required String search,
  }) async => (await _remote.accounts(
    branchId: branchId,
    currencyId: currencyId,
    page: page,
    search: search,
  )).toEither();

  @override
  Future<Either<Failure, PurchaseProductFilters>> productFilters() async =>
      (await _remote.productFilters()).toEither();
}
