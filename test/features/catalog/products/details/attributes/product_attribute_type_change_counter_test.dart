import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/domain/entities/product_attributes_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/domain/repositories/product_attributes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/cubit/product_attributes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/presentation/services/product_attribute_type_change_counter.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class _Repository implements ProductAttributesRepository {
  Set<int> currentAttributeIds = const {};
  Set<int> currentOptionSetIds = const {};
  int? productId;
  int? nextProductTypeId;

  @override
  Future<Either<Failure, ProductAttributesData>> load({
    required int productId,
    required int productTypeId,
  }) async => const Left(UnexpectedFailure());

  @override
  Future<Either<Failure, int>> countValuesRemovedByTypeChange({
    required int productId,
    required int nextProductTypeId,
    required Set<int> currentAttributeIds,
    required Set<int> currentOptionSetIds,
  }) async {
    this.productId = productId;
    this.nextProductTypeId = nextProductTypeId;
    this.currentAttributeIds = currentAttributeIds;
    this.currentOptionSetIds = currentOptionSetIds;
    return const Right(1);
  }
}

void main() {
  test(
    'uses loaded attribute impact and keeps option-set IDs separate',
    () async {
      final repository = _Repository();
      final registry = ProductDraftRegistry();
      final scope = ProductDetailsScope(
        productId: 91,
        readOnly: false,
        canManage: true,
        registry: registry,
      );
      final section =
          ProductAttributesSection(productId: 91, repository: repository)
            ..loading = false
            ..failed = false
            ..productTypeId = 4
            ..definitions = const [
              AttributeDefinition(
                id: 11,
                name: 'Fabric',
                code: 'fabric',
                dataType: 'text',
                isRequired: false,
                optionSetId: null,
              ),
              AttributeDefinition(
                id: 12,
                name: 'Season',
                code: 'season',
                dataType: 'text',
                isRequired: false,
                optionSetId: null,
                isTypeLinked: false,
              ),
            ]
            ..values = const {11: 'Cotton', 12: 'Summer'};
      registry.register(section);
      addTearDown(registry.dispose);
      addTearDown(section.dispose);

      final counter = ProductAttributeTypeChangeCounterImpl(repository);
      expect(
        await counter.count(scope: scope, currentTypeId: 4, nextTypeId: 5),
        1,
      );
      expect(repository.productId, 91);
      expect(repository.nextProductTypeId, 5);
      expect(repository.currentAttributeIds, {11});
      expect(repository.currentOptionSetIds, isEmpty);
    },
  );

  test(
    'uses empty impact sets before the attributes section is loaded',
    () async {
      final repository = _Repository();
      final scope = ProductDetailsScope(
        productId: 92,
        readOnly: false,
        canManage: true,
        registry: ProductDraftRegistry(),
      );
      addTearDown(scope.registry.dispose);

      final counter = ProductAttributeTypeChangeCounterImpl(repository);
      expect(
        await counter.count(scope: scope, currentTypeId: 4, nextTypeId: 5),
        1,
      );
      expect(repository.productId, 92);
      expect(repository.currentAttributeIds, isEmpty);
      expect(repository.currentOptionSetIds, isEmpty);
    },
  );
}
