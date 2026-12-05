import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_models.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/brands/data/adapters/brand_quick_create_adapter.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/entity/brand.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/entity/brand_draft.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/entity/brand_list_query.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/usecase/create_brand_use_case.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/usecase/get_brands_use_case.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/failures/brand_failures.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/repositories/brands_repository.dart';
import 'package:accounting_software/app/core/foundation/image/image_upload.dart';
import 'package:accounting_software/app/core/foundation/validation/slug.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/entity/brand_stats.dart';

class _Repository implements BrandsRepository {
  _Repository({this.brands = const [], this.createFailure});
  final List<Brand> brands;
  final Failure? createFailure;
  int createCalls = 0;
  int getCalls = 0;
  BrandListQuery? lastQuery;
  BrandDraft? createdDraft;

  @override
  Future<Either<Failure, PaginatedResult<Brand>>> getBrands(
    BrandListQuery q,
  ) async {
    getCalls++;
    lastQuery = q;
    return Right(
      PaginatedResult(
        items: brands,
        totalCount: brands.length,
        currentPage: 1,
        totalPages: 1,
      ),
    );
  }

  @override
  Future<Either<Failure, BrandStats>> getBrandStats() async =>
      const Right(BrandStats(total: 0, active: 0, inactive: 0));
  @override
  Future<Either<Failure, Brand>> createBrand(BrandDraft draft) async {
    createCalls++;
    createdDraft = draft;
    if (createFailure != null) return Left(createFailure!);
    return Right(
      const Brand(id: 9, name: 'New Brand', slug: 'new-brand', isActive: true),
    );
  }

  @override
  Future<Either<Failure, Brand>> updateBrand({
    required int id,
    required BrandDraft draft,
  }) => throw UnimplementedError();
  @override
  Future<Either<Failure, Unit>> setBrandActive({
    required int id,
    required bool isActive,
  }) => throw UnimplementedError();
  @override
  Future<Either<Failure, Unit>> deleteBrand(int id) =>
      throw UnimplementedError();
  @override
  Future<Either<Failure, String>> uploadLogo(ImageUpload upload) =>
      throw UnimplementedError();
}

void main() {
  test('creates a brand from the quick-create draft', () async {
    final repository = _Repository();
    final adapter = BrandQuickCreateAdapter(
      createBrand: CreateBrandUseCase(repository),
      getBrands: GetBrandsUseCase(repository),
    );

    final result = await adapter.create(
      const QuickCreateDraft(name: 'New Brand'),
    );

    expect(result.getOrElse(() => throw StateError('expected result')).id, 9);
    expect(repository.createCalls, 1);
    expect(repository.createdDraft?.name, 'New Brand');
    expect(repository.createdDraft?.slug, 'new-brand');
  });

  test('returns a normalized duplicate without creating', () async {
    final repository = _Repository(
      brands: const [
        Brand(id: 3, name: 'آفاق   للتجارة', slug: 'afaq', isActive: true),
      ],
    );
    final adapter = BrandQuickCreateAdapter(
      createBrand: CreateBrandUseCase(repository),
      getBrands: GetBrandsUseCase(repository),
    );

    final result = await adapter.create(
      const QuickCreateDraft(name: 'افاق للتجاره'),
    );

    expect(result.getOrElse(() => throw StateError('expected result')).id, 3);
    expect(repository.createCalls, 0);
  });

  test(
    'generates a valid non-empty fallback slug for Arabic-only names',
    () async {
      final repository = _Repository();
      final adapter = BrandQuickCreateAdapter(
        createBrand: CreateBrandUseCase(repository),
        getBrands: GetBrandsUseCase(repository),
      );

      await adapter.create(const QuickCreateDraft(name: 'شركة عربية'));

      final slug = repository.createdDraft?.slug;
      expect(slug, isNotEmpty);
      expect(Slug.isValid(slug), isTrue);
      expect(slug, startsWith('brand-'));
    },
  );

  test('keeps a valid slug for a mixed Arabic and English name', () async {
    final repository = _Repository();
    final adapter = BrandQuickCreateAdapter(
      createBrand: CreateBrandUseCase(repository),
      getBrands: GetBrandsUseCase(repository),
    );

    await adapter.create(const QuickCreateDraft(name: 'Acme شركة'));

    expect(repository.createdDraft?.slug, 'acme');
    expect(Slug.isValid(repository.createdDraft?.slug), isTrue);
  });

  test(
    'rejects an invalid user-provided code before database access',
    () async {
      final repository = _Repository();
      final adapter = BrandQuickCreateAdapter(
        createBrand: CreateBrandUseCase(repository),
        getBrands: GetBrandsUseCase(repository),
      );

      final result = await adapter.create(
        const QuickCreateDraft(name: 'New Brand', code: 'كود غير صالح'),
      );

      expect(result.isLeft(), isTrue);
      expect(repository.getCalls, 0);
      expect(repository.createCalls, 0);
    },
  );

  test(
    'returns a failure for an inactive duplicate instead of selecting it',
    () async {
      final repository = _Repository(
        brands: const [
          Brand(id: 8, name: 'Acme', slug: 'acme', isActive: false),
        ],
      );
      final adapter = BrandQuickCreateAdapter(
        createBrand: CreateBrandUseCase(repository),
        getBrands: GetBrandsUseCase(repository),
      );

      final result = await adapter.create(const QuickCreateDraft(name: 'Acme'));

      expect(result.isLeft(), isTrue);
      expect(repository.createCalls, 0);
    },
  );

  test('uses one server-side name query for duplicate detection', () async {
    final repository = _Repository();
    final adapter = BrandQuickCreateAdapter(
      createBrand: CreateBrandUseCase(repository),
      getBrands: GetBrandsUseCase(repository),
    );

    await adapter.create(const QuickCreateDraft(name: 'New Brand'));

    expect(repository.getCalls, 1);
    expect(repository.lastQuery?.search, 'New Brand');
    expect(repository.lastQuery?.page, 1);
  });

  test('returns a validation failure for an empty name', () async {
    final repository = _Repository();
    final adapter = BrandQuickCreateAdapter(
      createBrand: CreateBrandUseCase(repository),
      getBrands: GetBrandsUseCase(repository),
    );

    final result = await adapter.create(const QuickCreateDraft(name: '  '));

    expect(result.isLeft(), isTrue);
    expect(repository.getCalls, 0);
    expect(repository.createCalls, 0);
  });

  test('preserves a create Failure', () async {
    const failure = BrandDuplicateFailure();
    final repository = _Repository(createFailure: failure);
    final adapter = BrandQuickCreateAdapter(
      createBrand: CreateBrandUseCase(repository),
      getBrands: GetBrandsUseCase(repository),
    );

    final result = await adapter.create(
      const QuickCreateDraft(name: 'New Brand'),
    );

    expect(
      result.swap().getOrElse(() => throw StateError('expected failure')),
      same(failure),
    );
  });
}
