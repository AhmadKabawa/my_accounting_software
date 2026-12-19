import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/basic_sections_loader.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/basic_sections_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/entities/basic_sections_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/get_basic_sections_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/pickers.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_categories_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/advanced_settings_block.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_info_block.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/catalog_placement_block.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_page.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/catalog_lookup_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import '../../../../../helpers/localized_app.dart';

class _BasicSectionsRepository implements BasicSectionsRepository {
  @override
  Future<Either<Failure, BasicSectionsData>> getProduct(int productId) async =>
      Right(
        BasicSectionsData(
          id: productId,
          name: 'Training shirt',
          slug: 'training-shirt',
          modelCode: 'TS-01',
          description: 'Training',
          authenticityStatus: 'original',
          productTypeId: 1,
          productTypeName: 'Shirt',
          brandId: 2,
          brandName: 'VAUDE',
          brandSlug: 'vaude',
          originCountryId: 3,
          originCountryName: 'Germany',
          categories: const [CatalogLookup(id: 4, name: 'Clothing')],
          genders: const [CatalogLookup(id: 5, name: 'Men')],
          primaryCategoryId: 4,
          variantCount: 0,
          attributeValueCount: 0,
          optionValueCount: 0,
        ),
      );
}

class _CatalogLookupRepository implements CatalogLookupRepository {
  List<CatalogLookup> _items(CatalogLookupKind kind) => switch (kind) {
    CatalogLookupKind.productTypes => const [
      CatalogLookup(id: 1, name: 'Shirt'),
    ],
    CatalogLookupKind.brands => const [CatalogLookup(id: 2, name: 'VAUDE')],
    CatalogLookupKind.countries => const [
      CatalogLookup(id: 3, name: 'Germany'),
    ],
    CatalogLookupKind.categories => const [
      CatalogLookup(id: 4, name: 'Clothing'),
    ],
    CatalogLookupKind.genders => const [CatalogLookup(id: 5, name: 'Men')],
    _ => const [],
  };

  @override
  Future<Either<Failure, List<CatalogLookup>>> getLookup(
    CatalogLookupKind kind, {
    bool activeOnly = true,
  }) async => Right(_items(kind));

  @override
  Future<Either<Failure, CatalogLookup?>> getLookupById(
    CatalogLookupKind kind,
    int id,
  ) async {
    for (final item in _items(kind)) {
      if (item.id == id) return Right(item);
    }
    return const Right(null);
  }

  @override
  Future<Either<Failure, LookupPage>> searchLookup(
    CatalogLookupKind kind,
    LookupQuery query,
  ) async {
    final items = _items(kind);
    return Right(
      LookupPage(
        items: items,
        totalCount: items.length,
        page: query.page,
        pageSize: query.pageSize,
      ),
    );
  }
}

void main() {
  testWidgets('basic blocks survive the responsive, direction and theme matrix', (
    tester,
  ) async {
    const widths = [390.0, 768.0, 1366.0];
    const directions = [TextDirection.ltr, TextDirection.rtl];
    final themes = [AppTheme.light(), AppTheme.dark()];

    for (final width in widths) {
      for (final direction in directions) {
        for (final theme in themes) {
          final locale = direction == TextDirection.rtl
              ? const Locale('ar')
              : const Locale('en');
          setScreenSize(tester, Size(width, 900));
          useTranslations(locale);
          await sl.reset();

          final previewHub = ProductPreviewHub();
          final scope = ProductDetailsScope(
            productId: 91,
            readOnly: false,
            canManage: true,
            registry: ProductDraftRegistry(),
            previewHub: previewHub,
          );
          final lookups = _CatalogLookupRepository();
          sl.registerFactoryParam<BasicSectionsLoader, int, void>(
            (id, _) => BasicSectionsLoader(
              productId: id,
              getSections: GetBasicSectionsUseCase(_BasicSectionsRepository()),
            ),
          );
          sl.registerSingleton<GetCatalogLookupUseCase>(
            GetCatalogLookupUseCase(lookups),
          );
          sl.registerSingleton<SearchCatalogLookupUseCase>(
            SearchCatalogLookupUseCase(lookups),
          );
          sl.registerFactoryParam<
            LookupPickerCubit,
            CatalogLookupPickerParams,
            void
          >(
            (params, _) => LookupPickerCubit(
              kind: params.kind,
              getLookup: sl<GetCatalogLookupUseCase>(),
              searchLookup: sl<SearchCatalogLookupUseCase>(),
            ),
          );

          await tester.pumpWidget(
            buildTestApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      BasicInfoBlock(scope: scope),
                      CatalogPlacementBlock(scope: scope),
                      AdvancedSettingsBlock(scope: scope),
                    ],
                  ),
                ),
              ),
              theme: theme,
              direction: direction,
              locale: locale,
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason:
                'Basic blocks width=$width direction=$direction theme=${theme.brightness}',
          );

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
          for (final section in scope.loadedSections) {
            if (section is ProductHeaderSection) {
              await section.close();
            } else if (section is ProductCategoriesSection) {
              await section.close();
            }
          }
          await previewHub.close();
          await sl.reset();
        }
      }
    }
  });
}
