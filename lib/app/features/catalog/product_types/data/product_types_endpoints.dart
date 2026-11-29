import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_list_query.dart';

abstract final class ProductTypeEndpoints {
  static const collection = AppEndpoint('/rest/v1/product_types');
  static const selectWithCounts =
      'id,name,code,description,is_active,sort_order,updated_at,'
      'products(count),product_type_size_groups(count),'
      'product_type_attributes(count),product_type_option_sets(count),'
      'product_type_care_instructions(count)';
  static const selectWithoutCounts =
      'id,name,code,description,is_active,sort_order,updated_at';
}

class ProductTypesQueryPlan {
  const ProductTypesQueryPlan({required this.query, required this.withCounts});

  final ProductTypeListQuery query;
  final bool withCounts;

  String get select => withCounts
      ? ProductTypeEndpoints.selectWithCounts
      : ProductTypeEndpoints.selectWithoutCounts;

  String get order {
    final orderBy = <String>[
      for (final criterion in query.sortCriteria.criteria)
        if (criterion.field != ProductTypeSortField.usage || withCounts)
          '${_columnFor(criterion.field)}.'
              '${criterion.ascending ? 'asc' : 'desc'}.nullslast',
      'id.asc.nullslast',
    ];
    return orderBy.join(',');
  }

  String _columnFor(ProductTypeSortField field) => switch (field) {
    ProductTypeSortField.name => 'name',
    ProductTypeSortField.sortOrder => 'sort_order',
    ProductTypeSortField.usage => 'products(count)',
  };
}
