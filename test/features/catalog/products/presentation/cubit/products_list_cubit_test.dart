import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_rollup_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/products_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_products_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/products_list_cubit.dart';

class _ProductsRepository implements ProductsRepository {
  Either<Failure, PaginatedResult<Product>> response = Right(
    const PaginatedResult<Product>(
      items: [],
      totalCount: 0,
      currentPage: 1,
      totalPages: 1,
    ),
  );
  final queries = <ProductListQuery>[];
  @override
  Future<Either<Failure, PaginatedResult<Product>>> getProducts(
    ProductListQuery query,
  ) async {
    queries.add(query);
    return response;
  }
}

void main() {
  late _ProductsRepository repository;
  late ProductsListCubit cubit;
  setUp(() {
    repository = _ProductsRepository();
    cubit = ProductsListCubit(
      getProducts: GetProductsUseCase(repository),
      flashMessages: FlashMessages(),
      initialQuery: const ProductListQuery(),
    );
  });
  tearDown(() async => cubit.close());

  test('loads the server page into ready state', () async {
    repository.response = const Right(
      PaginatedResult<Product>(
        items: [Product(id: 5, name: 'Beach set', status: ProductStatus.draft)],
        totalCount: 13,
        currentPage: 1,
        totalPages: 2,
      ),
    );
    await cubit.load();
    expect(cubit.state.status, PagedListStatus.ready);
    expect(cubit.state.result?.totalCount, 13);
    expect(cubit.state.result?.items.single.id, 5);
  });

  test('keeps the catalog available when its rollup RPC is missing', () async {
    final catalog = ProductsListCubit(
      getProducts: GetProductsUseCase(repository),
      flashMessages: FlashMessages(),
      initialQuery: const ProductListQuery(),
      loadRollups: (ids) async {
        expect(ids, [5]);
        return const Left(NotFoundFailure());
      },
    );
    addTearDown(catalog.close);
    repository.response = const Right(
      PaginatedResult<Product>(
        items: [Product(id: 5, name: 'Beach set', status: ProductStatus.draft)],
        totalCount: 1,
        currentPage: 1,
        totalPages: 1,
      ),
    );

    await catalog.load();

    expect(catalog.state.status, PagedListStatus.ready);
    final product = catalog.state.result!.items.single;
    expect(product.name, 'Beach set');
    expect(product.rollupsUnavailable, isTrue);
    expect(product.rollups, isEmpty);
  });

  test('single-row refresh retains query, other row and selection', () async {
    final calls = <List<int>>[];
    final catalog = ProductsListCubit(
      getProducts: GetProductsUseCase(repository),
      flashMessages: FlashMessages(),
      initialQuery: const ProductListQuery(),
      loadRollups: (ids) async {
        calls.add(ids);
        return Right([
          if (ids.length == 1)
            const ProductRollup(
              productId: 5,
              measure: ProductRollupMeasure.price,
              distinctCount: 0,
              missingCount: 1,
              variantCount: 1,
              outOfStockCount: 0,
            ),
        ]);
      },
    );
    addTearDown(catalog.close);
    repository.response = const Right(
      PaginatedResult<Product>(
        items: [
          Product(id: 5, name: 'One', status: ProductStatus.draft),
          Product(id: 6, name: 'Two', status: ProductStatus.draft),
        ],
        totalCount: 2,
        currentPage: 1,
        totalPages: 1,
      ),
    );
    await catalog.load();
    final other = catalog.state.result!.items.last;
    final query = catalog.state.query;
    catalog.selection.toggle(6);
    await catalog.refreshProductRollups(5);
    expect(calls, [[5, 6], [5]]);
    expect(repository.queries, hasLength(1));
    expect(catalog.state.query, query);
    expect(catalog.selection.state, {6});
    expect(catalog.state.result!.items.first.rollups.single.missingCount, 1);
    expect(identical(catalog.state.result!.items.last, other), isTrue);
    expect(catalog.state.status, PagedListStatus.ready);
  });

  test('changing a filter resets the page and reloads from server', () async {
    await cubit.load();
    await cubit.setStatus(ProductStatusFilter.archived);
    expect(cubit.state.query.status, ProductStatusFilter.archived);
    expect(cubit.state.query.page, 1);
    expect(repository.queries.last.status, ProductStatusFilter.archived);
  });

  test(
    'product type and brand filters retain their labels and reset page',
    () async {
      await cubit.setProductType(const CatalogLookup(id: 3, name: 'Swimwear'));
      expect(cubit.state.query.productTypeId, 3);
      expect(cubit.state.query.productTypeLabel, 'Swimwear');
      await cubit.setBrand(const CatalogLookup(id: 2, name: 'VAUDE'));
      expect(cubit.state.query.brandId, 2);
      expect(cubit.state.query.brandLabel, 'VAUDE');
      expect(cubit.state.query.page, 1);
      await cubit.setProductType(null);
      expect(cubit.state.query.productTypeId, isNull);
      expect(cubit.state.query.productTypeLabel, isNull);
    },
  );

  test('page-size changes reset to the first page and reload', () async {
    await cubit.load();
    await cubit.setPageSize(50);
    expect(cubit.state.query.pageSize, 50);
    expect(cubit.state.query.page, 1);
    expect(repository.queries.last.pageSize, 50);
  });

  test('does not report a delete success from the read-only list', () async {
    final result = await cubit.deleteItem(
      const Product(id: 1, name: 'Test', status: ProductStatus.draft),
    );
    expect(result.isLeft(), isTrue);
  });

  test(
    'keeps permission failures as failed state instead of empty data',
    () async {
      repository.response = const Left(PermissionFailure());
      await cubit.load();
      expect(cubit.state.status, PagedListStatus.failed);
      expect(cubit.state.failure, isA<PermissionFailure>());
    },
  );
}
