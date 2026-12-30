import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import '../domain/portal_catalog_models.dart';
import '../domain/portal_catalog_repository.dart';
import '../domain/portal_common.dart';
import '../domain/portal_product_models.dart';
import 'portal_catalog_mapper.dart';
import 'portal_rpc.dart';

final class PortalCatalogRepositoryImpl implements PortalCatalogRepository {
  const PortalCatalogRepositoryImpl(this.rpc);
  final PortalRpc rpc;
  @override
  Future<Either<Failure, PaginatedResult<PortalProductSummary>>> products(
    int branchId,
    PortalCatalogQuery query, {
    required PortalAudience audience,
  }) => rpc(
    'portal_catalog_products',
    {
      'p_branch': branchId,
      'p_query': PortalCatalogMapper.query(query),
      'p_audience': audience.name,
    },
    (j) =>
        portalPage(j, query.page, query.pageSize, PortalCatalogMapper.summary),
  );
  @override
  Future<Either<Failure, PortalFacets>> facets(
    int branchId,
    PortalCatalogQuery query, {
    required PortalAudience audience,
  }) => rpc('portal_catalog_facets', {
    'p_branch': branchId,
    'p_query': PortalCatalogMapper.query(query),
    'p_audience': audience.name,
  }, PortalCatalogMapper.facets);
  @override
  Future<Either<Failure, PortalProductDetails>> productDetails(
    int branchId,
    int productId, {
    required PortalAudience audience,
  }) => rpc('portal_product_details', {
    'p_branch': branchId,
    'p_product': productId,
    'p_audience': audience.name,
  }, PortalCatalogMapper.details);
  @override
  Future<Either<Failure, PortalScanResult>> scan(
    int branchId,
    String barcode, {
    required PortalAudience audience,
  }) => rpc(
    'portal_scan',
    {
      'p_branch': branchId,
      'p_barcode': barcode.trim(),
      'p_audience': audience.name,
    },
    (j) => PortalScanResult(
      found: j['found'],
      barcode: j['barcode'] ?? barcode.trim(),
      productId: optionalInt(j['product_id']),
      variantId: optionalInt(j['variant_id']),
      productColorId: optionalInt(j['product_color_id']),
      sizeId: optionalInt(j['size_id']),
    ),
  );
  @override
  Future<Either<Failure, List<PortalBranchStockRow>>> branchStock(
    int branchId,
    int variantId,
  ) => rpc(
    'portal_branch_stock',
    {'p_branch': branchId, 'p_variant': variantId},
    (j) => [
      for (final b in portalRows(j['branches']))
        (
          branchId: portalInt(b['branch_id']),
          branchName: b['branch_name'] as String,
          stock: PortalCatalogMapper.stock(b['stock']),
        ),
    ],
  );
}
