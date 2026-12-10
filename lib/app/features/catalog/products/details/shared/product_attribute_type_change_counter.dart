import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class ProductAttributeTypeChangeCounter {
  const ProductAttributeTypeChangeCounter({
    required this.api,
    required this.scope,
  });

  final IApiClient api;
  final ProductDetailsScope scope;

  Future<int?> count(int currentTypeId, int nextTypeId) async {
    final source = scope.registry.section(ProductSectionKey.attributes);
    final impactSource = source is ProductAttributeTypeImpactSource
        ? source as ProductAttributeTypeImpactSource
        : null;
    Set<int>? currentIds;
    if (impactSource != null &&
        impactSource.isReadyForTypeChange &&
        impactSource.productTypeIdForImpact == currentTypeId) {
      currentIds = impactSource.currentAttributeIdsForImpact;
    }

    final requests = <Future<ApiResult<List<int>>>>[
      api.get<List<int>>(
        const AppEndpoint('/rest/v1/v_product_type_attribute_defs'),
        queryParameters: {
          'select': 'item_id',
          'product_type_id': 'eq.$nextTypeId',
          'kind': 'eq.attribute',
          'is_active': 'eq.true',
        },
        fromJsonList: (rows) => rows
            .map((row) => int.tryParse(
                  '${(row as Map<String, dynamic>)['item_id']}',
                ) ?? 0)
            .where((id) => id > 0)
            .toList(growable: false),
        requiresAuth: true,
      ),
    ];
    if (currentIds == null) {
      requests.add(
        api.get<List<int>>(
          const AppEndpoint('/rest/v1/v_product_attributes'),
          queryParameters: {
            'select': 'item_id',
            'product_id': 'eq.${scope.productId}',
            'kind': 'eq.attribute',
          },
          fromJsonList: (rows) => rows
              .map((row) => int.tryParse(
                    '${(row as Map<String, dynamic>)['item_id']}',
                  ) ?? 0)
              .where((id) => id > 0)
              .toList(growable: false),
          requiresAuth: true,
        ),
      );
    }

    final results = await Future.wait(requests);
    List<int>? allowedIds;
    results.first.when(
      success: (ids) => allowedIds = ids,
      failure: (_) => allowedIds = null,
    );
    if (allowedIds == null) return null;
    if (currentIds == null) {
      List<int>? persistedIds;
      results.last.when(
        success: (ids) => persistedIds = ids,
        failure: (_) => persistedIds = null,
      );
      if (persistedIds == null) return null;
      currentIds = persistedIds!.toSet();
    }
    return currentIds.difference(allowedIds!.toSet()).length;
  }
}
