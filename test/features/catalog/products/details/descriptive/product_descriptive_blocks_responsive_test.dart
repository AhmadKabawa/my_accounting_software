import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/sections/product_blocks.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/data/datasources/product_descriptive_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/data/repositories/product_descriptive_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/domain/repositories/product_descriptive_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_params.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_page.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/catalog_lookup_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import '../../../support/fake_catalog_api_client.dart';
import '../../../../../helpers/localized_app.dart';
import '../../../../../helpers/screen_matrix.dart';

class _LookupRepository implements CatalogLookupRepository {
  @override
  Future<Either<Failure, List<CatalogLookup>>> getLookup(
    CatalogLookupKind kind, {
    bool activeOnly = true,
  }) async => Right([
    CatalogLookup(id: kind.index + 1, name: 'Example ${kind.name}'),
  ]);

  @override
  Future<Either<Failure, CatalogLookup?>> getLookupById(
    CatalogLookupKind kind,
    int id,
  ) async => Right(CatalogLookup(id: id, name: 'Example ${kind.name}'));

  @override
  Future<Either<Failure, LookupPage>> searchLookup(
    CatalogLookupKind kind,
    LookupQuery query,
  ) async => Right(
    LookupPage(items: const [], totalCount: 0, page: 1, pageSize: 25),
  );
}

void _registerDependencies() {
  final repository = _LookupRepository();
  sl.registerSingleton<IApiClient>(FakeCatalogApiClient());
  sl.registerLazySingleton<ProductDescriptiveRepository>(
    () => ProductDescriptiveRepositoryImpl(
      ProductDescriptiveRemoteDataSourceImpl(sl<IApiClient>()),
    ),
  );
  sl.registerLazySingleton<CatalogLookupRepository>(() => repository);
  sl.registerLazySingleton(
    () => GetCatalogLookupUseCase(sl<CatalogLookupRepository>()),
  );
  sl.registerLazySingleton(
    () => SearchCatalogLookupUseCase(sl<CatalogLookupRepository>()),
  );
  sl.registerFactoryParam<LookupPickerCubit, CatalogLookupPickerParams, void>(
    (params, _) => LookupPickerCubit(
      searchLookup: sl<SearchCatalogLookupUseCase>(),
      getLookup: sl<GetCatalogLookupUseCase>(),
      kind: params.kind,
      selectedIds: params.selectedIds,
      parentId: params.parentId,
      activeOnly: params.activeOnly,
    ),
  );
}

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final width in const [390.0, 768.0, 1366.0]) {
      for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
        for (final dark in [false, true]) {
          testWidgets(
            'descriptive blocks render at $width, ${locale.languageCode}, $direction, dark=$dark',
            (tester) async {
              await sl.reset();
              _registerDependencies();
              useTranslations(locale);
              final scope = ProductDetailsScope(
                productId: 0,
                readOnly: true,
                canManage: false,
                registry: ProductDraftRegistry(),
              );
              await pumpScreenMatrix(
                tester,
                width: width,
                direction: direction,
                dark: dark,
                home: Scaffold(
                  body: ListView(
                    children: [
                      DescriptiveClassificationBlock(scope: scope),
                      MaterialsCompositionBlock(scope: scope),
                      FabricTypesBlock(scope: scope),
                    ],
                  ),
                ),
              );

              final expectedLabels = locale.languageCode == 'ar'
                  ? const [
                      'الفئات العمرية',
                      'المواسم',
                      'المجموعات',
                      'الرياضات',
                      'الوسوم',
                      'الخامات',
                      'أنواع الأقمشة',
                      'تعليمات العناية',
                    ]
                  : const [
                      'Age groups',
                      'Seasons',
                      'Collections',
                      'Sports',
                      'Tags',
                      'Materials',
                      'Fabric types',
                      'Care instructions',
                    ];
              for (final label in expectedLabels) {
                expect(find.text(label), findsOneWidget);
              }
              expect(tester.takeException(), isNull);

              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pumpAndSettle();
              await sl.reset();
            },
          );
        }
      }
    }
  }
}
