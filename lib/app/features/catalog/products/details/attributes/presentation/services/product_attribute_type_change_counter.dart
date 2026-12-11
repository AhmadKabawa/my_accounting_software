import 'package:accounting_software/app/features/catalog/products/details/attributes/domain/repositories/product_attributes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class ProductAttributeTypeChangeCounterImpl
    implements ProductAttributeTypeChangeCounter {
  const ProductAttributeTypeChangeCounterImpl(this._repository);

  final ProductAttributesRepository _repository;

  @override
  Future<int?> count({
    required ProductDetailsScope scope,
    required int currentTypeId,
    required int nextTypeId,
  }) async {
    final source = scope.registry.section(ProductSectionKey.attributes);
    final ProductAttributeTypeImpactSource? impactSource =
        source is ProductAttributeTypeImpactSource
            ? source as ProductAttributeTypeImpactSource
            : null;
    final isCurrent = impactSource != null &&
        impactSource.isReadyForTypeChange &&
        impactSource.productTypeIdForImpact == currentTypeId;
    final result = await _repository.countValuesRemovedByTypeChange(
      productId: scope.productId ?? 0,
      nextProductTypeId: nextTypeId,
      currentAttributeIds: isCurrent
          ? impactSource.currentAttributeIdsForImpact
          : const <int>{},
      currentOptionSetIds: isCurrent
          ? impactSource.currentOptionSetIdsForImpact
          : const <int>{},
    );
    return result.fold((_) => null, (count) => count);
  }
}
