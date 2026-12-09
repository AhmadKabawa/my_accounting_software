import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/basic_sections_loader.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/basic_sections_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/entities/basic_sections_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/get_basic_sections_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_categories_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import '../../../../../helpers/localized_app.dart';
import '../../../../../helpers/screen_matrix.dart';

class _DescriptionRepository implements BasicSectionsRepository {
  _DescriptionRepository(this.description);

  String description;
  int calls = 0;

  @override
  Future<Either<Failure, BasicSectionsData>> getProduct(int productId) async {
    calls++;
    return Right(
      BasicSectionsData(
        id: productId,
        name: 'Training shirt',
        slug: 'training-shirt',
        modelCode: 'TS-01',
        description: description,
        authenticityStatus: 'original',
        productTypeId: 4,
        productTypeName: 'Shirt',
        brandId: 7,
        brandName: 'VAUDE',
        brandSlug: 'vaude',
        originCountryId: 3,
        originCountryName: 'Germany',
        categories: const [],
        genders: const [],
        primaryCategoryId: null,
        variantCount: 0,
        attributeValueCount: 0,
        optionValueCount: 0,
      ),
    );
  }
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  late _DescriptionRepository repository;
  late ProductDetailsScope scope;
  late ProductPreviewHub previewHub;
  late ProductDetailsEvents events;

  setUp(() async {
    await sl.reset();
    repository = _DescriptionRepository('');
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
      if (section is ProductHeaderSection) await section.close();
      if (section is ProductCategoriesSection) await section.close();
    }
    await events.close();
    await previewHub.close();
    await sl.reset();
  });

  Future<void> pumpDescription(WidgetTester tester) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(body: ProductDescriptionBlock(scope: scope)),
      ),
    );
    await tester.pumpAndSettle();
  }

  TextFormField descriptionField(WidgetTester tester) =>
      tester.widget<TextFormField>(find.byType(TextFormField));

  ProductHeaderSection header() =>
      scope.loadedSections.whereType<ProductHeaderSection>().single;

  testWidgets('empty description loads as an empty field', (tester) async {
    await pumpDescription(tester);

    expect(find.byType(TextFormField), findsOneWidget);
    expect(descriptionField(tester).controller!.text, isEmpty);
  });

  testWidgets('description accepts exactly 2000 characters', (tester) async {
    await pumpDescription(tester);
    await tester.enterText(find.byType(TextFormField), 'a' * 2000);

    expect(header().state.description, hasLength(2000));
    expect(header().validate(), isEmpty);
  });

  testWidgets('description blocks input beyond 2000 characters', (
    tester,
  ) async {
    await pumpDescription(tester);
    await tester.enterText(find.byType(TextFormField), 'a' * 2001);

    expect(header().state.description, hasLength(2000));
    expect(descriptionField(tester).controller!.text, hasLength(2000));
  });

  testWidgets('description is included in the header save payload', (
    tester,
  ) async {
    await pumpDescription(tester);
    await tester.enterText(find.byType(TextFormField), 'Lightweight fabric');

    final payload = header().buildPayload()['header']! as Map<String, Object?>;
    expect(payload['description'], 'Lightweight fabric');
  });

  testWidgets('loaded description populates the editor field', (tester) async {
    repository.description = 'Existing product description';
    await pumpDescription(tester);

    expect(
      descriptionField(tester).controller!.text,
      'Existing product description',
    );
    expect(repository.calls, 1);
  });

  testWidgets(
    'description editor fits the CAT-02 responsive direction and theme matrix',
    (tester) async {
      for (final locale in const [Locale('en'), Locale('ar')]) {
        for (final width in const [390.0, 768.0, 1366.0]) {
          for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
            for (final dark in [false, true]) {
              useTranslations(locale);
              await pumpScreenMatrix(
                tester,
                width: width,
                direction: direction,
                dark: dark,
                home: Scaffold(
                  body: ProductDescriptionBlock(scope: scope),
                ),
              );
              expect(find.byType(TextFormField), findsOneWidget);
              expect(
                tester.takeException(),
                isNull,
                reason:
                    'description width=$width locale=$locale direction=$direction dark=$dark',
              );
              await tester.pumpWidget(const SizedBox.shrink());
            }
          }
        }
      }
    },
  );

}
