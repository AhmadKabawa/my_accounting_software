import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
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
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_filter_lookups_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/products_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/widgets/products_filter_bar.dart';
import '../../../../../../helpers/localized_app.dart';

class _LookupRepository implements CatalogLookupRepository {
  final searches = <LookupQuery>[];
  int typeFailuresRemaining = 0;
  int brandFailuresRemaining = 0;

  @override
  Future<Either<Failure, List<CatalogLookup>>> getLookup(
    CatalogLookupKind kind, {
    bool activeOnly = true,
  }) async {
    if (kind == CatalogLookupKind.productTypes) {
      if (typeFailuresRemaining > 0) {
        typeFailuresRemaining--;
        return const Left(PermissionFailure());
      }
      return const Right([CatalogLookup(id: 3, name: 'Swimwear')]);
    }
    return const Right([]);
  }

  @override
  Future<Either<Failure, CatalogLookup?>> getLookupById(
    CatalogLookupKind kind,
    int id,
  ) async => const Right(null);

  @override
  Future<Either<Failure, LookupPage>> searchLookup(
    CatalogLookupKind kind,
    LookupQuery query,
  ) async {
    searches.add(query);
    if (kind == CatalogLookupKind.brands && brandFailuresRemaining > 0) {
      brandFailuresRemaining--;
      return const Left(PermissionFailure());
    }
    final items = query.search.isEmpty
        ? List.generate(
            25,
            (index) {
              final id = ((query.page - 1) * 25) + index + 1;
              return CatalogLookup(id: id, name: 'Brand $id');
            },
          )
        : [CatalogLookup(id: 80, name: 'North ${query.search}')];
    return Right(
      LookupPage(
        items: items,
        totalCount: query.search.isEmpty ? 50 : 1,
        page: query.page,
        pageSize: query.pageSize,
      ),
    );
  }
}

class _ProductsRepository implements ProductsRepository {
  final queries = <ProductListQuery>[];

  @override
  Future<Either<Failure, PaginatedResult<Product>>> getProducts(
    ProductListQuery query,
  ) async {
    queries.add(query);
    return const Right(
      PaginatedResult<Product>(
        items: [],
        totalCount: 0,
        currentPage: 1,
        totalPages: 1,
      ),
    );
  }
}

ProductFilterLookupsCubit _lookups(_LookupRepository repository) =>
    ProductFilterLookupsCubit(
      getLookup: GetCatalogLookupUseCase(repository),
      searchLookup: SearchCatalogLookupUseCase(repository),
    );

ProductsListCubit _products(_ProductsRepository repository) =>
    ProductsListCubit(
      getProducts: GetProductsUseCase(repository),
      flashMessages: FlashMessages(),
      initialQuery: const ProductListQuery(),
    );

Widget _filterHarness({
  required ProductFilterLookupsCubit lookups,
  required ProductsListCubit products,
  required ProductListQuery query,
  required TextDirection direction,
  required Locale locale,
}) => BlocProvider.value(
  value: lookups,
  child: Builder(
    builder: (context) => Scaffold(
      body: Wrap(
        children: ProductsFilterControls.controls(
          context: context,
          query: query,
          cubit: products,
        ),
      ),
    ),
  ),
);

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final width in [390.0, 768.0, 1366.0]) {
      for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
        testWidgets(
          'filter picker layout $width $direction ${locale.languageCode}',
          (tester) async {
            useTranslations(locale);
            setScreenSize(tester, Size(width, 900));
            final repository = _LookupRepository();
            final lookups = _lookups(repository);
            final products = _products(_ProductsRepository());
            addTearDown(lookups.close);
            addTearDown(products.close);
            await lookups.load();

            await tester.pumpWidget(
              buildTestApp(
                direction: direction,
                locale: locale,
                home: _filterHarness(
                  lookups: lookups,
                  products: products,
                  query: const ProductListQuery(),
                  direction: direction,
                  locale: locale,
                ),
              ),
            );

            expect(find.byType(AppEntityPicker<int>), findsNWidgets(2));
            expect(
              find.byType(SearchableDropdown<ProductStatusFilter>),
              findsOneWidget,
            );
            final pickers = tester.widgetList<AppEntityPicker<int>>(
              find.byType(AppEntityPicker<int>),
            );
            expect(pickers.every((picker) => !picker.canQuickAdd), isTrue);
            expect(pickers.first.clearable, isTrue);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  testWidgets('selecting and clearing lookup options updates product query', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(768, 900));
    final lookups = _lookups(_LookupRepository());
    final productsRepository = _ProductsRepository();
    final products = _products(productsRepository);
    addTearDown(lookups.close);
    addTearDown(products.close);
    await lookups.load();

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: _filterHarness(
          lookups: lookups,
          products: products,
          query: const ProductListQuery(),
          direction: TextDirection.ltr,
          locale: const Locale('en'),
        ),
      ),
    );

    final pickers = tester.widgetList<AppEntityPicker<int>>(
      find.byType(AppEntityPicker<int>),
    ).toList();
    pickers[0].onChanged(const [3]);
    await tester.pumpAndSettle();
    expect(products.state.query.productTypeId, 3);
    expect(products.state.query.productTypeLabel, 'Swimwear');
    pickers[0].onChanged(const []);
    await tester.pumpAndSettle();
    expect(products.state.query.productTypeId, isNull);

    pickers[1].onChanged(const [1]);
    await tester.pumpAndSettle();
    expect(products.state.query.brandId, 1);
    expect(products.state.query.brandLabel, 'Brand 1');
    pickers[1].onChanged(const []);
    await tester.pumpAndSettle();
    expect(products.state.query.brandId, isNull);
  });

  testWidgets('brand selection label remains visible outside searched pages', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(768, 900));
    final repository = _LookupRepository();
    final lookups = _lookups(repository);
    final products = _products(_ProductsRepository());
    addTearDown(lookups.close);
    addTearDown(products.close);
    await lookups.load();

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: _filterHarness(
          lookups: lookups,
          products: products,
          query: const ProductListQuery(
            brandId: 900,
            brandLabel: 'Saved brand',
          ),
          direction: TextDirection.ltr,
          locale: const Locale('en'),
        ),
      ),
    );
    expect(find.text('Saved brand'), findsOneWidget);

    await lookups.searchBrands('north');
    await tester.pumpAndSettle();
    expect(repository.searches.last.search, 'north');
    expect(find.text('Saved brand'), findsOneWidget);
    expect(find.text('North north'), findsOneWidget);
  });

  test('brand lookup remains server-paged when moving between pages', () async {
    final repository = _LookupRepository();
    final lookups = _lookups(repository);
    addTearDown(lookups.close);
    await lookups.load();
    expect(lookups.brandPicker.state.items, hasLength(25));
    expect(lookups.brandPicker.state.hasMore, isTrue);

    await lookups.searchBrands('north');
    expect(repository.searches.last.search, 'north');
    expect(repository.searches.last.page, 1);
    expect(lookups.brandPicker.state.items.single.name, 'North north');

    await lookups.brandPicker.applyQuery(search: '');
    await lookups.brandPicker.loadMore();
    expect(repository.searches.last.page, 2);
    expect(lookups.brandPicker.state.items, hasLength(50));
  });

  test('lookup retry recovers after initial server errors', () async {
    final repository = _LookupRepository()
      ..typeFailuresRemaining = 1
      ..brandFailuresRemaining = 1;
    final lookups = _lookups(repository);
    addTearDown(lookups.close);

    await lookups.load();
    expect(lookups.productTypePicker.state.status.name, 'error');
    expect(lookups.brandPicker.state.status.name, 'error');

    await lookups.retry();
    expect(lookups.productTypePicker.state.items.single.name, 'Swimwear');
    expect(lookups.brandPicker.state.items, hasLength(25));
  });
}
