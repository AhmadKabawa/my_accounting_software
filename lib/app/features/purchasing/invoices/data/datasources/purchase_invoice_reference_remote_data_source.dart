import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/models/purchase_invoice_reference_models.dart';
import 'package:accounting_software/app/features/purchasing/invoices/data/purchase_invoice_reference_endpoints.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';

class PurchaseInvoiceReferenceRemoteDataSource {
  const PurchaseInvoiceReferenceRemoteDataSource(this._api);

  final IApiClient _api;

  Future<ApiResult<PaginatedResult<PurchaseSupplierOption>>> suppliers({
    required String search,
    required int page,
    Set<int> currencyIds = const {},
    bool includeInactive = false,
  }) => _page(
    PurchaseInvoiceReferenceEndpoints.suppliers,
    PurchaseInvoiceReferenceModels.supplier,
    page,
    {
      'select': PurchaseInvoiceReferenceEndpoints.supplierSelect,
      if (!includeInactive) 'is_active': 'eq.true',
      'order': 'company_name.asc.nullslast,id.asc',
      if (currencyIds.isNotEmpty)
        'default_currency_id': 'in.(${currencyIds.join(',')})',
      ..._search(search, ['company_name', 'supplier_code']),
    },
  );

  static const _productColumns =
      'id,name,model_code,brand_id,product_type_id,product_images(image_url,is_primary)';

  Future<ApiResult<PurchaseProductOption>> product(int id) => _single(
    PurchaseInvoiceReferenceEndpoints.products,
    PurchaseInvoiceReferenceModels.product,
    {
      'select': _productColumns,
      'id': 'eq.$id',
      'product_images.is_primary': 'eq.true',
    },
  );

  Future<ApiResult<PaginatedResult<PurchaseProductOption>>> products({
    required String search,
    required int page,
    Set<int> brandIds = const {},
    Set<int> typeIds = const {},
  }) => _page(
    PurchaseInvoiceReferenceEndpoints.products,
    PurchaseInvoiceReferenceModels.product,
    page,
    {
      'select': _productColumns,
      'product_images.is_primary': 'eq.true',
      'order': 'name.asc,id.asc',
      if (brandIds.isNotEmpty) 'brand_id': 'in.(${brandIds.join(',')})',
      if (typeIds.isNotEmpty) 'product_type_id': 'in.(${typeIds.join(',')})',
      ..._search(search, ['name', 'model_code']),
    },
  );

  Future<ApiResult<PurchaseProductFilters>> productFilters() async {
    final brands = await _choices(PurchaseInvoiceReferenceEndpoints.brands);
    if (brands case ApiFailure(:final exception)) return ApiFailure(exception);
    final types = await _choices(
      PurchaseInvoiceReferenceEndpoints.productTypes,
    );
    if (types case ApiFailure(:final exception)) return ApiFailure(exception);
    return ApiSuccess((
      brands: (brands as ApiSuccess<List<PurchaseFilterOption>>).data,
      types: (types as ApiSuccess<List<PurchaseFilterOption>>).data,
    ));
  }

  Future<ApiResult<List<PurchaseFilterOption>>> _choices(
    AppEndpoint endpoint,
  ) => _api.get(
    endpoint,
    queryParameters: {
      'select': 'id,name',
      'is_active': 'eq.true',
      'order': 'name.asc,id.asc',
      'limit': '200',
    },
    fromJsonList: (rows) => [
      for (final row in rows)
        PurchaseInvoiceReferenceModels.filterOption(
          row as Map<String, Object?>,
        ),
    ],
  );

  Future<ApiResult<PaginatedResult<PurchaseVariantOption>>> variants({
    required String search,
    required int page,
    int? productId,
  }) => _page(
    PurchaseInvoiceReferenceEndpoints.variants,
    PurchaseInvoiceReferenceModels.variant,
    page,
    {
      'select': PurchaseInvoiceReferenceEndpoints.variantSelect,
      'is_active': 'eq.true',
      'order': 'sku.asc,variant_id.asc',
      if (productId != null) 'product_id': 'eq.$productId',
      ..._search(search, ['sku', 'variant_name']),
    },
  );

  Future<ApiResult<PurchaseVariantOption>> variantForBarcode(
    String code,
  ) async {
    final barcode = code.trim();
    if (barcode.isEmpty) return ApiFailure(ApiException.validationError());
    final result = await _api.get<List<int>>(
      PurchaseInvoiceReferenceEndpoints.barcodes,
      queryParameters: {
        'select': 'variant_id',
        'barcode': 'eq."${PostgrestValue.escapeFilter(barcode)}"',
        'is_active': 'eq.true',
        'limit': '2',
      },
      fromJsonList: (rows) => [
        for (final row in rows)
          PurchaseInvoiceReferenceModels.barcodeVariantId(
            row as Map<String, Object?>,
          ),
      ],
    );
    if (result case ApiFailure<List<int>>(:final exception)) {
      return ApiFailure(exception);
    }
    final ids = (result as ApiSuccess<List<int>>).data;
    if (ids.length != 1) return ApiFailure(ApiException.notFound());
    return _single(
      PurchaseInvoiceReferenceEndpoints.variants,
      PurchaseInvoiceReferenceModels.variant,
      {
        'select': PurchaseInvoiceReferenceEndpoints.variantSelect,
        'variant_id': 'eq.${ids.single}',
        'is_active': 'eq.true',
      },
    );
  }

  Future<ApiResult<PaginatedResult<PurchaseCurrencyOption>>> currencies({
    required String search,
    required int page,
  }) => _page(
    PurchaseInvoiceReferenceEndpoints.currencies,
    PurchaseInvoiceReferenceModels.currency,
    page,
    {
      'select': PurchaseInvoiceReferenceEndpoints.currencySelect,
      'order': 'code.asc,id.asc',
      'is_active': 'eq.true',
      ..._search(search, ['code', 'name']),
    },
  );

  Future<ApiResult<PurchaseCurrencyOption>> baseCurrency() => _single(
    PurchaseInvoiceReferenceEndpoints.currencies,
    PurchaseInvoiceReferenceModels.currency,
    {
      'select': PurchaseInvoiceReferenceEndpoints.currencySelect,
      'is_base': 'eq.true',
      'is_active': 'eq.true',
    },
  );

  Future<ApiResult<PaginatedResult<PurchaseWarehouseOption>>> warehouses({
    required Set<int> allowedIds,
    required int page,
    required String search,
  }) {
    if (allowedIds.isEmpty) {
      return Future.value(
        ApiSuccess(
          PaginatedResult(
            items: const <PurchaseWarehouseOption>[],
            totalCount: 0,
            currentPage: page,
            totalPages: 0,
          ),
        ),
      );
    }
    return _page(
      PurchaseInvoiceReferenceEndpoints.warehouses,
      PurchaseInvoiceReferenceModels.warehouse,
      page,
      {
        'select': 'id,code,name,warehouse_type,branch_id',
        'id': 'in.(${allowedIds.join(',')})',
        'is_active': 'eq.true',
        'warehouse_type': 'in.(GENERAL,SHOP_FLOOR,CENTRAL)',
        'order': 'name.asc,id.asc',
        ..._search(search, ['name', 'code']),
      },
    );
  }

  Future<ApiResult<PaginatedResult<PurchaseAccountOption>>> accounts({
    required int branchId,
    required int currencyId,
    required int page,
    required String search,
  }) {
    final term = PostgrestValue.escapeLike(search.trim());
    return _page(
      PurchaseInvoiceReferenceEndpoints.accounts,
      PurchaseInvoiceReferenceModels.account,
      page,
      {
        'select': 'id,name,type,currency_id,branch_id,gl_account_id',
        'is_active': 'eq.true',
        'currency_id': 'eq.$currencyId',
        'or': '(branch_id.is.null,branch_id.eq.$branchId)',
        'order': 'name.asc,id.asc',
        if (term.isNotEmpty) 'name': 'ilike."*$term*"',
      },
    );
  }

  Future<ApiResult<PaginatedResult<T>>> _page<T>(
    AppEndpoint endpoint,
    T Function(Map<String, Object?>) map,
    int page,
    Map<String, String> filters,
  ) => _api.getPaginated(
    endpoint,
    fromJson: map,
    queryParameters: filters,
    parser: PaginatedParserPresets.supabase,
    page: page,
    limit: 25,
  );

  Future<ApiResult<T>> _single<T>(
    AppEndpoint endpoint,
    T Function(Map<String, Object?>) map,
    Map<String, String> filters,
  ) async {
    final result = await _api.get<List<T>>(
      endpoint,
      queryParameters: {...filters, 'limit': '2'},
      fromJsonList: (rows) => [
        for (final row in rows) map(row as Map<String, Object?>),
      ],
    );
    if (result case ApiFailure<List<T>>(:final exception)) {
      return ApiFailure(exception);
    }
    final values = (result as ApiSuccess<List<T>>).data;
    if (values.length != 1) return ApiFailure(ApiException.notFound());
    return ApiSuccess(values.single);
  }

  static Map<String, String> _search(String search, List<String> fields) {
    final term = PostgrestValue.escapeLike(search.trim());
    if (term.isEmpty) return const {};
    return {
      'or': '(${fields.map((field) => '$field.ilike."*$term*"').join(',')})',
    };
  }
}
