import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/basic_sections_loader.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/basic_sections_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/entities/basic_sections_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/get_basic_sections_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_categories_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_sections.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';

class _FakeBasicSectionsRepository implements BasicSectionsRepository {
  int calls = 0;
  BasicSectionsData data = BasicSectionsData(
    id: 91,
    name: 'Training shirt',
    slug: 'training-shirt',
    modelCode: 'TS-01',
    description: 'Training',
    authenticityStatus: 'original',
    productTypeId: 4,
    productTypeName: 'Shirt',
    brandId: 7,
    brandName: 'VAUDE',
    brandSlug: 'vaude',
    originCountryId: 3,
    originCountryName: 'Germany',
    categories: const [
      CatalogLookup(id: 11, name: 'Clothing'),
      CatalogLookup(id: 12, name: 'Shirts', parentId: 11),
    ],
    genders: const [CatalogLookup(id: 21, name: 'Men')],
    primaryCategoryId: 11,
    variantCount: 1,
    attributeValueCount: 0,
    optionValueCount: 0,
  );

  @override
  Future<Either<Failure, BasicSectionsData>> getProduct(int productId) async {
    calls++;
    return Right(data);
  }
}

ProductDefinitionSaveResult _savedResult() => ProductDefinitionSaveResult(
  productId: 91,
  updatedAt: DateTime.utc(2026, 12, 3),
  colorIdMap: const {},
  variantIdMap: const {},
  barcodeIdMap: const {},
  generatedBarcodeMap: const {},
  productImageIdMap: const {},
  colorImageIdMap: const {},
  appliedSections: const ['header'],
  storageCleanupPaths: const [],
);

void main() {
  late _FakeBasicSectionsRepository repository;
  late ProductDetailsScope scope;
  late ProductPreviewHub previewHub;
  late ProductDetailsEvents events;

  setUp(() async {
    await sl.reset();
    repository = _FakeBasicSectionsRepository();
    previewHub = ProductPreviewHub();
    events = ProductDetailsEvents();
    scope = ProductDetailsScope(
      productId: 91,
      readOnly: false,
      canManage: true,
      registry: ProductDraftRegistry(),
      previewHub: previewHub,
      events: events,
    );
    sl.registerFactoryParam<BasicSectionsLoader, int, void>(
      (id, _) => BasicSectionsLoader(
        productId: id,
        getSections: GetBasicSectionsUseCase(repository),
      ),
    );
  });

  tearDown(() async {
    for (final section in scope.loadedSections) {
      if (section is ProductHeaderSection) {
        await section.close();
      } else if (section is ProductCategoriesSection) {
        await section.close();
      }
    }
    await events.close();
    await previewHub.close();
    await sl.reset();
  });

  test('header and categories share one loader and one GET', () async {
    final first = BasicSections.ensure(scope);
    final second = BasicSections.ensure(scope);
    await first.header.loader.load();
    await Future<void>.delayed(Duration.zero);

    expect(identical(first.header, second.header), isTrue);
    expect(identical(first.categories, second.categories), isTrue);
    expect(identical(first.header.loader, first.categories.loader), isTrue);
    expect(repository.calls, 1);
  });

  test(
    'identity preview publishes the exact P4 keys and R10 steps 1 and 2',
    () async {
      final slices = <ProductPreviewSlice>[];
      final subscription = previewHub.stream.listen(slices.add);
      final sections = BasicSections.ensure(scope);
      await sections.header.loader.load();
      await Future<void>.delayed(Duration.zero);

      final identity = slices.whereType<IdentityPreviewSlice>().last.values;
      expect(identity.keys.toSet(), {
        'name',
        'model_code',
        'description',
        'product_type_id',
        'product_type_name',
        'brand_name',
        'gender_ids',
        'category_ids',
        'primary_category_id',
      });
      final steps = slices.whereType<StepStatusSlice>().map(
        (slice) => slice.step,
      );
      expect(steps, containsAll([1, 2]));
      expect(sections.header.state.typeLocked, isTrue);
      final originalType = sections.header.state.productTypeId;
      sections.header.updateProductType(99, 'Changed type');
      expect(sections.header.state.productTypeId, originalType);
      await subscription.cancel();
    },
  );

  test('header validates required name and Slug.pattern', () async {
    final header = BasicSections.ensure(scope).header;
    await header.loader.load();
    await Future<void>.delayed(Duration.zero);

    header.updateName('  ');
    expect(header.validate().single.messageKey, ProductBasicKeys.nameRequired);
    header.updateName('Training shirt');
    header.updateSlug('not a valid slug');
    expect(header.validate().single.messageKey, ProductBasicKeys.slugInvalid);
    header.updateSlug('training-shirt');
    expect(header.validate(), isEmpty);
  });

  test('header validates the 2000-character description limit', () async {
    final header = BasicSections.ensure(scope).header;
    await header.loader.load();
    await Future<void>.delayed(Duration.zero);

    header.updateDescription('a' * 2000);
    expect(header.validate(), isEmpty);
    header.updateDescription('a' * 2001);
    expect(
      header.validate().single.messageKey,
      ProductBasicKeys.descriptionTooLong,
    );
  });

  test('refreshes type-lock counts after SaveCompleted', () async {
    final header = BasicSections.ensure(scope).header;
    await header.loader.load();
    await Future<void>.delayed(Duration.zero);
    expect(header.state.typeLocked, isTrue);

    repository.data = BasicSectionsData(
      id: 91,
      name: 'Training shirt',
      slug: 'training-shirt',
      modelCode: 'TS-01',
      description: 'Training',
      authenticityStatus: 'original',
      productTypeId: 4,
      productTypeName: 'Shirt',
      brandId: 7,
      brandName: 'VAUDE',
      brandSlug: 'vaude',
      originCountryId: 3,
      originCountryName: 'Germany',
      categories: const [CatalogLookup(id: 11, name: 'Clothing')],
      genders: const [CatalogLookup(id: 21, name: 'Men')],
      primaryCategoryId: 11,
      variantCount: 0,
      attributeValueCount: 0,
      optionValueCount: 0,
    );
    events.publish(SaveCompleted(_savedResult()));
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(repository.calls, 2);
    expect(header.state.typeLocked, isFalse);
  });

  test(
    'header payload excludes server-owned fields and retains edits during save',
    () async {
      final header = BasicSections.ensure(scope).header;
      await header.loader.load();
      await Future<void>.delayed(Duration.zero);
      header.updateName('Submitted name');
      final submitted = header.buildPayload();
      final headerPayload = submitted['header']! as Map<String, Object?>;

      expect(headerPayload.keys.toSet(), {
        'name',
        'slug',
        'product_type_id',
        'brand_id',
        'origin_country_id',
        'authenticity_status',
        'description',
        'model_code',
      });
      expect(headerPayload.keys, isNot(contains('status')));
      expect(headerPayload.keys, isNot(contains('variant_key')));
      expect(headerPayload.keys, isNot(contains('updated_at')));

      header.updateName('Edited during save');
      header.onSaved(_savedResult(), submittedPayload: submitted);
      expect(header.isDirty, isTrue);
      expect(header.state.name, 'Edited during save');

      header.updateBrand(8, 'New brand', 'new-brand');
      header.updateOriginCountry(9, 'France');
      final submittedWithReferences = header.buildPayload();
      header.updateBrand(10, 'Changed during save', 'changed');
      header.updateOriginCountry(10, 'Italy');
      header.onSaved(_savedResult(), submittedPayload: submittedWithReferences);
      header.discard();
      expect(header.state.brandId, 8);
      expect(header.state.brandName, 'New brand');
      expect(header.state.brandSlug, 'new-brand');
      expect(header.state.originCountryId, 9);
      expect(header.state.originCountryName, 'France');
    },
  );

  test(
    'primary category stays within selected items and validates removed primary',
    () async {
      final categories = BasicSections.ensure(scope).categories;
      await categories.loader.load();
      await Future<void>.delayed(Duration.zero);

      categories.setCategories({11}, {11: 'Clothing'}, null);
      expect(categories.state.primaryCategoryId, 11);
      expect(categories.validate(), isEmpty);

      categories.setCategories({11, 12}, {11: 'Clothing', 12: 'Shirts'}, 11);
      expect(categories.state.primaryCategoryId, 11);

      categories.setCategories({12, 13}, {12: 'Shirts', 13: 'Shoes'}, 11);
      expect(categories.state.primaryCategoryId, isNull);
      expect(
        categories.validate().single.messageKey,
        ProductBasicKeys.primaryCategoryRequired,
      );

      categories.setCategories({12}, {12: 'Shirts'}, null);
      expect(categories.state.primaryCategoryId, 12);
      expect(categories.validate(), isEmpty);
    },
  );

  test(
    'categories section emits both required top-level payload keys',
    () async {
      final categories = BasicSections.ensure(scope).categories;
      await categories.loader.load();
      await Future<void>.delayed(Duration.zero);
      categories.setCategories({11, 12}, {11: 'Clothing', 12: 'Shirts'}, 12);
      categories.setGenders({21});

      final payload = categories.buildPayload();
      expect(payload.keys.toSet(), {'categories', 'genders'});
      final rows = payload['categories']! as List<Map<String, Object>>;
      expect(rows.where((row) => row['is_primary'] == true), hasLength(1));
      expect(payload['genders'], [21]);

      categories.setCategories({11}, {11: 'Clothing'}, 11);
      categories.setGenders({});
      categories.onSaved(_savedResult(), submittedPayload: payload);
      categories.discard();
      expect(categories.state.categoryIds, {11, 12});
      expect(categories.state.categoryNames, {11: 'Clothing', 12: 'Shirts'});
      expect(categories.state.primaryCategoryId, 12);
      expect(categories.state.genderIds, {21});
    },
  );
}
