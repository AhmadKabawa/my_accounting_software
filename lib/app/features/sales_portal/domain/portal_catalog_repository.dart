import 'package:dartz/dartz.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';

import 'portal_catalog_models.dart';
import 'portal_common.dart';
import 'portal_product_models.dart';

abstract interface class PortalCatalogRepository {
  Future<Either<Failure, PaginatedResult<PortalProductSummary>>> products(
    int branchId,
    PortalCatalogQuery query, {
    required PortalAudience audience,
  });
  Future<Either<Failure, PortalFacets>> facets(
    int branchId,
    PortalCatalogQuery query, {
    required PortalAudience audience,
  });
  Future<Either<Failure, PortalProductDetails>> productDetails(
    int branchId,
    int productId, {
    required PortalAudience audience,
  });
  Future<Either<Failure, PortalScanResult>> scan(
    int branchId,
    String barcode, {
    required PortalAudience audience,
  });
  Future<Either<Failure, List<PortalBranchStockRow>>> branchStock(
    int branchId,
    int variantId,
  );
}
