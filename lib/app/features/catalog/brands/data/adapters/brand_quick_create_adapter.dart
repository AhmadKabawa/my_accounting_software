import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_contract.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_models.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/entity/brand.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/entity/brand_draft.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/entity/brand_list_query.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/usecase/create_brand_use_case.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/usecase/get_brands_use_case.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/utility/brand_slug_from.dart';

class BrandQuickCreateAdapter implements QuickCreateContract {
  BrandQuickCreateAdapter({
    required CreateBrandUseCase createBrand,
    required GetBrandsUseCase getBrands,
  }) : _createBrand = createBrand,
       _getBrands = getBrands;

  final CreateBrandUseCase _createBrand;
  final GetBrandsUseCase _getBrands;

  @override
  Future<Either<Failure, QuickCreateResult>> create(
    QuickCreateDraft draft,
  ) async {
    final name = draft.name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) {
      return Left(UnexpectedFailure());
    }

    final existing = await _findDuplicate(name);
    if (existing.isLeft()) {
      return existing.fold(
        (failure) => Left(failure),
        (_) => Left(UnexpectedFailure()),
      );
    }
    final duplicate = existing.getOrElse(() => null);
    if (duplicate != null) return Right(_result(duplicate));

    final brandDraft = BrandDraft(
      name: name,
      slug: draft.code?.trim().isNotEmpty == true
          ? draft.code!.trim()
          : brandSlugFrom(name),
    );
    final created = await _createBrand(brandDraft);
    return created.fold(
      (failure) => Left(failure),
      (brand) => Right(_result(brand)),
    );
  }

  Future<Either<Failure, Brand?>> _findDuplicate(String name) async {
    const pageSize = 100;
    var page = 1;
    var totalPages = 1;
    while (page <= totalPages) {
      final result = await _getBrands(
        BrandListQuery(page: page, pageSize: pageSize),
      );
      final failure = result.fold<Failure?>((value) => value, (_) => null);
      if (failure != null) return Left(failure);
      final data = result.getOrElse(
        () => const PaginatedResult<Brand>(
          items: [],
          totalCount: 0,
          currentPage: 1,
          totalPages: 1,
        ),
      );
      for (final brand in data.items) {
        if (_normalize(brand.name) == _normalize(name)) {
          return Right(brand);
        }
      }
      totalPages = data.totalPages;
      page++;
    }
    return const Right(null);
  }

  String _normalize(String value) => value
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ')
      .toLowerCase()
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه');

  QuickCreateResult _result(Brand brand) => QuickCreateResult(
    id: brand.id,
    name: brand.name,
    code: brand.slug,
  );
}
