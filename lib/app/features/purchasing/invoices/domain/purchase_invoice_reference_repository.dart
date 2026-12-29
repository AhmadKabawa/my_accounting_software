import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';

abstract interface class PurchaseInvoiceReferenceRepository {
  Future<Either<Failure, PaginatedResult<PurchaseSupplierOption>>> suppliers({
    required String search,
    required int page,
    Set<int> currencyIds = const {},
    bool includeInactive = false,
  });

  Future<Either<Failure, PurchaseProductOption>> product(int id);

  Future<Either<Failure, PaginatedResult<PurchaseProductOption>>> products({
    required String search,
    required int page,
    Set<int> brandIds,
    Set<int> typeIds,
  });

  Future<Either<Failure, PaginatedResult<PurchaseVariantOption>>> variants({
    required String search,
    required int page,
    int? productId,
  });

  Future<Either<Failure, PurchaseVariantOption>> variantForBarcode(String code);

  Future<Either<Failure, PaginatedResult<PurchaseCurrencyOption>>> currencies({
    required String search,
    required int page,
  });

  Future<Either<Failure, PurchaseCurrencyOption>> baseCurrency();

  Future<Either<Failure, PaginatedResult<PurchaseWarehouseOption>>> warehouses({
    required Set<int> allowedIds,
    required int page,
    required String search,
  });

  Future<Either<Failure, PaginatedResult<PurchaseAccountOption>>> accounts({
    required int branchId,
    required int currencyId,
    required int page,
    required String search,
  });

  /// Choices for the product picker's filters.
  Future<Either<Failure, PurchaseProductFilters>> productFilters();
}
