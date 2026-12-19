import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_command.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/get_product_brand_slug_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_brand_slug_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_slug_conflict_failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_slug_generator.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/product_definition_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_command.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/suggest_product_model_code_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_wizard_state.dart';

class _DraftRepository implements CreateProductDraftRepository {
  int calls = 0;
  final List<CreateProductDraftCommand> commands = [];
  int conflictsBeforeSuccess;

  _DraftRepository({this.conflictsBeforeSuccess = 0});

  @override
  Future<Either<Failure, CreateProductDraftResult>> create(
    CreateProductDraftCommand command,
  ) async {
    calls++;
    commands.add(command);
    if (calls <= conflictsBeforeSuccess) {
      return const Left(ProductSlugConflictFailure());
    }
    return Right(
      CreateProductDraftResult(
        productId: 91,
        slug: command.header['slug']! as String,
        updatedAt: DateTime.utc(2026, 12, 3),
      ),
    );
  }
}

class _BrandSlugRepository implements ProductBrandSlugRepository {
  @override
  Future<Either<Failure, String?>> getSlug(int brandId) async =>
      const Right('vaude');
}

class _ModelCodeRepository implements ProductDefinitionRepository {
  @override
  Future<Either<Failure, String>> suggestModelCode(int? brandId) async {
    return Right(brandId == null ? 'GEN-00001' : 'VAUDE-00001');
  }

  @override
  Future<Either<Failure, ProductDefinitionSaveResult>> save(
    ProductDefinitionSaveCommand command,
  ) async => Right(
    ProductDefinitionSaveResult(
      productId: 1,
      updatedAt: DateTime.utc(2026, 12, 3),
      colorIdMap: const {},
      variantIdMap: const {},
      barcodeIdMap: const {},
      generatedBarcodeMap: const {},
      productImageIdMap: const {},
      colorImageIdMap: const {},
      appliedSections: const [],
      storageCleanupPaths: const [],
    ),
  );
}

void main() {
  final modelCodeRepository = _ModelCodeRepository();
  ProductWizardCubit createCubit(_DraftRepository repository) =>
      ProductWizardCubit(
        createDraft: CreateProductDraftUseCase(repository),
        getBrandSlug: GetProductBrandSlugUseCase(_BrandSlugRepository()),
        slugGenerator: ProductSlugGenerator(),
        suggestModelCode: SuggestProductModelCodeUseCase(modelCodeRepository),
      );

  test(
    'requests model code suggestion and sends server allocation flag on create',
    () async {
      final repository = _DraftRepository();
      final cubit = createCubit(repository);
      cubit.updateName('Jacket');
      cubit.selectProductType(3, 'Outerwear');
      cubit.selectBrand(7, 'VAUDE');
      await cubit.generateModelCode();

      expect(cubit.state.modelCode, 'VAUDE-00001');
      expect(cubit.state.modelCodeGenerated, isTrue);
      expect(cubit.continueToCategories(), isTrue);
      await cubit.create();

      final header = repository.commands.single.header;
      expect(header['generate_model_code'], isTrue);
      expect(header.containsKey('model_code'), isFalse);
      await cubit.close();
    },
  );

  test(
    'primary category is required after removing it from multiple selections',
    () async {
      final repository = _DraftRepository();
      final cubit = createCubit(repository);
      cubit.updateName('Jacket');
      cubit.selectProductType(3, 'Outerwear');
      expect(cubit.continueToCategories(), isTrue);
      cubit.setCategories({10, 11, 12}, {10: 'A', 11: 'B', 12: 'C'}, 10);
      cubit.setCategories({11, 12}, {11: 'B', 12: 'C'}, 10);

      expect(cubit.state.primaryCategoryId, isNull);
      await cubit.create();
      expect(cubit.state.status, ProductWizardStatus.validationError);

      cubit.setPrimaryCategory(12);
      await cubit.create();
      expect(cubit.state.status, ProductWizardStatus.success);
      expect(
        repository.commands.single.categories.where(
          (item) => item['is_primary'] == true,
        ),
        hasLength(1),
      );
      await cubit.close();
    },
  );

  test('keeps W1 data when moving back from W2', () {
    final cubit = createCubit(_DraftRepository());
    cubit.updateName('Jacket');
    cubit.selectProductType(3, 'Outerwear');
    expect(cubit.continueToCategories(), isTrue);
    cubit.setGenders({1, 2});
    cubit.backToBasics();

    expect(cubit.state.step, 0);
    expect(cubit.state.name, 'Jacket');
    expect(cubit.state.productTypeId, 3);
    expect(cubit.state.genderIds, {1, 2});
    cubit.close();
  });

  test(
    'retries only slug collisions and sends the required category data',
    () async {
      final repository = _DraftRepository(conflictsBeforeSuccess: 2);
      final cubit = createCubit(repository);
      cubit.updateName('Jacket');
      cubit.updateModelCode('J-100');
      cubit.selectProductType(3, 'Outerwear');
      cubit.selectBrand(7, 'VAUDE');
      expect(cubit.continueToCategories(), isTrue);
      cubit.setCategories({10, 11}, {10: 'Men', 11: 'Women'}, 10);
      cubit.setGenders({1, 2});

      await cubit.create();

      expect(repository.calls, 3);
      final slugs = repository.commands
          .map((command) => command.header['slug'])
          .toSet();
      expect(slugs, hasLength(3));
      for (final command in repository.commands) {
        expect(command.header.containsKey('status'), isFalse);
        expect(command.header['product_type_id'], 3);
        expect(command.toJson()['p_copy_size_groups'], isTrue);
        expect(command.toJson()['p_copy_sizes'], isFalse);
        expect(
          command.categories.where((item) => item['is_primary'] == true).length,
          1,
        );
      }
      expect(cubit.state.status, ProductWizardStatus.success);
      expect(cubit.state.productId, 91);
      await cubit.close();
    },
  );

  test(
    'does not issue duplicate create calls while creation is in flight',
    () async {
      final repository = _DraftRepository();
      final cubit = createCubit(repository);
      cubit.updateName('Jacket');
      cubit.selectProductType(3, 'Outerwear');
      cubit.continueToCategories();

      await Future.wait([cubit.create(), cubit.create()]);
      expect(repository.calls, 1);
      await cubit.close();
    },
  );
}
