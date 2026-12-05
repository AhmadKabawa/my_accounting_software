import 'dart:math';

import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_contract.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_models.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/text/catalog_name_normalizer.dart';
import 'package:accounting_software/app/core/foundation/validation/slug.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/entity/brand.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/entity/brand_draft.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/entity/brand_list_query.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/failures/brand_failures.dart';
import 'package:accounting_software/app/features/catalog/brands/domain/failures/brand_failure_keys.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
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
    final name = draft.name.trim().replaceAll(RegExp(r'\\s+'), ' ');
    if (name.isEmpty) {
      return Left(ValidationFailure(messageKey: BrandFailureKeys.nameRequired));
    }

    final existing = await _findDuplicate(name);
    final duplicate = existing.fold<Brand?>(
      (failure) => null,
      (brand) => brand,
    );
    if (existing.isLeft()) {
      return existing.fold((failure) => Left(failure), (_) => Left(UnexpectedFailure()));
    }
    if (duplicate != null) return Right(_result(duplicate));

    final enteredCode = draft.code?.trim();
    if (enteredCode != null && enteredCode.isNotEmpty && !Slug.isValid(enteredCode)) {
      return Left(ValidationFailure(messageKey: BrandFailureKeys.slugInvalid));
    }
    final generated = brandSlugFrom(name);
    final slug = enteredCode?.isNotEmpty == true
        ? enteredCode!
        : (Slug.isValid(generated) ? generated : _fallbackSlug());

    final created = await _createBrand(BrandDraft(name: name, slug: slug));
    return created.fold(
      (failure) => Left(failure),
      (brand) => Right(_result(brand)),
    );
  }

  Future<Either<Failure, Brand?>> _findDuplicate(String name) async {
    // The server filters by name; only one bounded request is made.
    final result = await _getBrands(
      BrandListQuery(search: name, page: 1, pageSize: 100),
    );
    return result.fold(
      (failure) => Left(failure),
      (page) {
        for (final brand in page.items) {
          if (CatalogNameNormalizer.normalize(brand.name) !=
              CatalogNameNormalizer.normalize(name)) {
            continue;
          }
          if (!brand.isActive) return Left(BrandInactiveDuplicateFailure());
          return Right(brand);
        }
        return const Right(null);
      },
    );
  }

  String _fallbackSlug() {
    final suffix = Random.secure()
        .nextInt(0x100000000)
        .toRadixString(16)
        .padLeft(8, '0');
    final slug = 'brand-$suffix';
    if (!Slug.isValid(slug)) {
      throw StateError('Generated brand slug did not satisfy Slug rules.');
    }
    return slug;
  }

  QuickCreateResult _result(Brand brand) =>
      QuickCreateResult(id: brand.id, name: brand.name, code: brand.slug);
}
