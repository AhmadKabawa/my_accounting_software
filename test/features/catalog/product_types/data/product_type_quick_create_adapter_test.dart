import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_models.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/catalog/product_types/data/adapters/product_type_quick_create_adapter.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_draft.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_list_query.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/failures/product_type_failures.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/repositories/product_types_repository.dart';

class _ProductTypesRepository implements ProductTypesRepository {
  _ProductTypesRepository({this.items = const [], this.createFailure});

  final List<ProductType> items;
  final Failure? createFailure;
  int getCalls = 0;
  int createCalls = 0;
  ProductTypeListQuery? lastQuery;
  ProductTypeDraft? createdDraft;

  @override
  bool get usageCountsAvailable => true;

  @override
  Future<Either<Failure, ProductType>> getById(int id) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, PaginatedResult<ProductType>>> getPage(
    ProductTypeListQuery query,
  ) async {
    getCalls++;
    lastQuery = query;
    return Right(
      PaginatedResult<ProductType>(
        items: items,
        totalCount: items.length,
        currentPage: 1,
        totalPages: 1,
      ),
    );
  }

  @override
  Future<Either<Failure, ProductType>> create(ProductTypeDraft draft) async {
    createCalls++;
    createdDraft = draft;
    if (createFailure != null) return Left(createFailure!);
    return Right(
      ProductType(
        id: 41,
        name: draft.name,
        code: draft.code,
        sortOrder: 0,
        isActive: true,
      ),
    );
  }

  @override
  Future<Either<Failure, ProductType>> update({
    required int id,
    required ProductTypeDraft draft,
  }) => throw UnimplementedError();

  @override
  Future<Either<Failure, Unit>> setActive({
    required int id,
    required bool isActive,
  }) => throw UnimplementedError();

  @override
  Future<Either<Failure, Unit>> delete(int id) => throw UnimplementedError();
}

ProductType _productType({
  int id = 1,
  String name = 'Existing type',
  bool isActive = true,
}) => ProductType(
  id: id,
  name: name,
  code: 'existing-type',
  sortOrder: 0,
  isActive: isActive,
);

void main() {
  test('creates a product type and uses one server-side name query', () async {
    final repository = _ProductTypesRepository();
    final adapter = ProductTypeQuickCreateAdapter(repository: repository);

    final result = await adapter.create(
      QuickCreateDraft(name: '  New   Type  '),
    );

    expect(result.getOrElse(() => throw StateError('expected result')).id, 41);
    expect(repository.getCalls, 1);
    expect(repository.lastQuery?.search, 'New Type');
    expect(repository.lastQuery?.page, 1);
    expect(repository.createCalls, 1);
    expect(repository.createdDraft?.name, 'New Type');
    expect(repository.createdDraft?.code, 'new-type');
  });

  test(
    'returns Arabic normalized duplicate for alef, ya and ta marbuta',
    () async {
      final repository = _ProductTypesRepository(
        items: [_productType(name: 'آفاق هدى مدرسة')],
      );
      final adapter = ProductTypeQuickCreateAdapter(repository: repository);

      final result = await adapter.create(
        QuickCreateDraft(name: 'افاق هدي مدرسه'),
      );

      expect(result.getOrElse(() => throw StateError('expected result')).id, 1);
      expect(repository.getCalls, 1);
      expect(repository.createCalls, 0);
    },
  );

  test('rejects an inactive normalized duplicate', () async {
    final repository = _ProductTypesRepository(
      items: [_productType(isActive: false, name: 'آفاق هدى مدرسة')],
    );
    final adapter = ProductTypeQuickCreateAdapter(repository: repository);

    final result = await adapter.create(
      QuickCreateDraft(name: 'افاق هدي مدرسه'),
    );

    expect(
      result.swap().getOrElse(() => throw StateError('expected failure')),
      isA<ProductTypeInactiveDuplicateFailure>(),
    );
    expect(repository.createCalls, 0);
  });

  test('rejects an invalid code before querying or creating', () async {
    final repository = _ProductTypesRepository();
    final adapter = ProductTypeQuickCreateAdapter(repository: repository);

    final result = await adapter.create(
      QuickCreateDraft(name: 'New Type', code: 'رمز غير صالح'),
    );

    expect(result.isLeft(), isTrue);
    expect(repository.getCalls, 0);
    expect(repository.createCalls, 0);
  });

  test('rejects an empty name before querying or creating', () async {
    final repository = _ProductTypesRepository();
    final adapter = ProductTypeQuickCreateAdapter(repository: repository);

    final result = await adapter.create(QuickCreateDraft(name: '  '));

    expect(result.isLeft(), isTrue);
    expect(repository.getCalls, 0);
    expect(repository.createCalls, 0);
  });

  test('passes through the create Failure unchanged', () async {
    const failure = ServerFailure();
    final repository = _ProductTypesRepository(createFailure: failure);
    final adapter = ProductTypeQuickCreateAdapter(repository: repository);

    final result = await adapter.create(QuickCreateDraft(name: 'New Type'));

    expect(
      result.swap().getOrElse(() => throw StateError('expected failure')),
      same(failure),
    );
    expect(repository.getCalls, 1);
    expect(repository.createCalls, 1);
  });
}
