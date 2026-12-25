import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stat_card/app_stat_card.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_page.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/catalog_lookup_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/products_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_products_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_catalog_stats_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_filter_lookups_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/products_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/pages/products_screen.dart';
import '../../../../../helpers/localized_app.dart';
import '../../../../../helpers/memory_storage.dart';
import '../../../../../helpers/screen_matrix.dart';

class _AccessRepository implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => const Right(
    AccessSnapshot(
      userId: 'test-user',
      username: 'test',
      email: null,
      isSuperAdmin: false,
      roles: [],
      permissions: {},
      branches: [],
      warehouses: [],
      posTerminals: [],
    ),
  );
}

class _ProductsRepository implements ProductsRepository {
  Either<Failure, PaginatedResult<Product>> response = const Right(
    PaginatedResult<Product>(
      items: [
        Product(
          id: 1,
          name: 'Beach set',
          modelCode: 'BEACH-01',
          status: ProductStatus.draft,
          brandName: 'VAUDE',
          productTypeName: 'Swimwear',
          variantCount: 3,
        ),
      ],
      totalCount: 1,
      currentPage: 1,
      totalPages: 1,
    ),
  );

  @override
  Future<Either<Failure, PaginatedResult<Product>>> getProducts(
    ProductListQuery query,
  ) async => response;
}

class _LookupRepository implements CatalogLookupRepository {
  @override
  Future<Either<Failure, List<CatalogLookup>>> getLookup(
    CatalogLookupKind kind, {
    bool activeOnly = true,
  }) async => Right(
    kind == CatalogLookupKind.brands
        ? const [CatalogLookup(id: 2, name: 'VAUDE')]
        : const [CatalogLookup(id: 3, name: 'Swimwear')],
  );

  @override
  Future<Either<Failure, CatalogLookup?>> getLookupById(
    CatalogLookupKind kind,
    int id,
  ) async {
    final items = kind == CatalogLookupKind.brands
        ? const [CatalogLookup(id: 2, name: 'VAUDE')]
        : const [CatalogLookup(id: 3, name: 'Swimwear')];
    for (final item in items) {
      if (item.id == id) return Right(item);
    }
    return const Right(null);
  }

  @override
  Future<Either<Failure, LookupPage>> searchLookup(
    CatalogLookupKind kind,
    LookupQuery query,
  ) async => Right(
    LookupPage(
      items: const [],
      totalCount: 0,
      page: query.page,
      pageSize: query.pageSize,
    ),
  );
}

void _registerDependencies(
  _ProductsRepository products,
  _LookupRepository lookups,
) {
  sl.registerFactory<FlashMessages>(FlashMessages.new);
  sl.registerSingleton<AppSettingsManager>(
    AppSettingsManager(storage: MemoryStorage()),
  );
  sl.registerFactoryParam<ProductsListCubit, ProductListQuery, void>(
    (query, _) => ProductsListCubit(
      getProducts: GetProductsUseCase(products),
      flashMessages: sl<FlashMessages>(),
      initialQuery: query,
    ),
  );
  sl.registerFactory<GetCatalogLookupUseCase>(
    () => GetCatalogLookupUseCase(lookups),
  );
  sl.registerFactory(
    () => ProductCatalogStatsCubit(getProducts: GetProductsUseCase(products)),
  );
  sl.registerFactory(
    () => ProductFilterLookupsCubit(
      getLookup: GetCatalogLookupUseCase(lookups),
      searchLookup: SearchCatalogLookupUseCase(lookups),
    ),
  );
}

Widget _screen() => BlocProvider<AccessCubit>(
  create: (_) =>
      AccessCubit(getMyAccess: GetMyAccessUseCase(_AccessRepository()))..load(),
  child: const Scaffold(body: ProductsScreen()),
);

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final width in [360.0, 600.0, 900.0, 1200.0]) {
      for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
        for (final dark in [false, true]) {
          final textScale = locale.languageCode == 'ar' && width <= 600
              ? 1.5
              : 1.0;
          testWidgets(
            'products list $locale $width $direction dark=$dark scale=$textScale',
            (tester) async {
              useTranslations(locale);
              _registerDependencies(_ProductsRepository(), _LookupRepository());
              addTearDown(() async => sl.reset());

              await pumpScreenMatrix(
                tester,
                width: width,
                direction: direction,
                dark: dark,
                textScale: textScale,
                home: _screen(),
              );

              expect(find.byType(ProductsScreen), findsOneWidget);
              expect(find.text('Beach set'), findsWidgets);
              expect(find.byType(AppStatCard), findsNWidgets(4));
              expect(find.text('New product'), findsNothing);
              expect(find.textContaining('{'), findsNothing);
              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    }
  }

  testWidgets('permission failure is rendered as an error, not an empty list', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    final products = _ProductsRepository()
      ..response = const Left(PermissionFailure());
    _registerDependencies(products, _LookupRepository());
    addTearDown(() async => sl.reset());

    await pumpScreenMatrix(
      tester,
      width: 1200,
      direction: TextDirection.ltr,
      dark: false,
      home: _screen(),
    );

    expect(find.text('No products'), findsNothing);
    expect(find.text('No matching products'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows a dedicated no-results state for an active search', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    final products = _ProductsRepository()
      ..response = const Right(
        PaginatedResult<Product>(
          items: [],
          totalCount: 0,
          currentPage: 1,
          totalPages: 0,
        ),
      );
    _registerDependencies(products, _LookupRepository());
    addTearDown(() async => sl.reset());

    await pumpScreenMatrix(
      tester,
      width: 900,
      direction: TextDirection.ltr,
      dark: false,
      home: BlocProvider<AccessCubit>(
        create: (_) =>
            AccessCubit(getMyAccess: GetMyAccessUseCase(_AccessRepository()))
              ..load(),
        child: const Scaffold(
          body: ProductsScreen(
            initialQuery: ProductListQuery(search: 'missing'),
          ),
        ),
      ),
    );

    expect(find.text('No matching products'), findsOneWidget);
    expect(find.text('No products'), findsNothing);
  });

  testWidgets('shows the empty state when the catalog has no products', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    final products = _ProductsRepository()
      ..response = const Right(
        PaginatedResult<Product>(
          items: [],
          totalCount: 0,
          currentPage: 1,
          totalPages: 0,
        ),
      );
    _registerDependencies(products, _LookupRepository());
    addTearDown(() async => sl.reset());

    await pumpScreenMatrix(
      tester,
      width: 900,
      direction: TextDirection.ltr,
      dark: false,
      home: _screen(),
    );

    expect(find.text('No products'), findsOneWidget);
  });

  testWidgets('long product names remain safe on compact RTL screens', (
    tester,
  ) async {
    useTranslations(const Locale('ar'));
    final longName = List.filled(40, 'منتج رياضي').join(' ');
    final products = _ProductsRepository()
      ..response = Right(
        PaginatedResult<Product>(
          items: [
            Product(id: 8, name: longName, status: ProductStatus.published),
          ],
          totalCount: 1,
          currentPage: 1,
          totalPages: 1,
        ),
      );
    _registerDependencies(products, _LookupRepository());
    addTearDown(() async => sl.reset());

    await pumpScreenMatrix(
      tester,
      width: 360,
      direction: TextDirection.rtl,
      dark: true,
      textScale: 1.5,
      home: _screen(),
    );

    expect(tester.takeException(), isNull);
  });
}
