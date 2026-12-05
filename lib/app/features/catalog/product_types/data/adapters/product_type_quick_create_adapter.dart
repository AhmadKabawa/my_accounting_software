import 'dart:math';

import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_contract.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_models.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/text/catalog_name_normalizer.dart';
import 'package:accounting_software/app/core/foundation/validation/slug.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_draft.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_list_query.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/failures/product_type_failure_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/failures/product_type_failures.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/repositories/product_types_repository.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';

class ProductTypeQuickCreateAdapter implements QuickCreateContract {
  ProductTypeQuickCreateAdapter({required ProductTypesRepository repository})
    : _repository = repository;

  final ProductTypesRepository _repository;

  @override
  Future<Either<Failure, QuickCreateResult>> create(
    QuickCreateDraft draft,
  ) async {
    final name = draft.name.trim().replaceAll(RegExp(r'\\s+'), ' ');
    if (name.isEmpty) {
      return Left(
        ValidationFailure(
          messageKey: ProductTypesKeys.quickCreateNameRequired,
        ),
      );
    }

    final enteredCode = draft.code?.trim();
    if (enteredCode != null &&
        enteredCode.isNotEmpty &&
        (!Slug.isValid(enteredCode) || enteredCode.length > 50)) {
      return Left(
        ValidationFailure(
          messageKey: ProductTypesKeys.quickCreateCodeInvalid,
        ),
      );
    }

    final duplicateResult = await _findDuplicate(name);
    Failure? duplicateFailure;
    ProductType? duplicate;
    duplicateResult.fold(
      (failure) => duplicateFailure = failure,
      (value) => duplicate = value,
    );
    if (duplicateFailure != null) return Left(duplicateFailure!);
    if (duplicate != null) {
      if (!duplicate!.isActive) {
        return const Left(ProductTypeInactiveDuplicateFailure());
      }
      return Right(_result(duplicate!));
    }

    final generated = Slug.from(name);
    final code = enteredCode?.isNotEmpty == true
        ? enteredCode!
        : (Slug.isValid(generated) ? generated : _fallbackCode());
    final created = await _repository.create(
      ProductTypeDraft(name: name, code: code),
    );
    return created.fold(
      (failure) => Left(failure),
      (value) => Right(_result(value)),
    );
  }

  Future<Either<Failure, ProductType?>> _findDuplicate(String name) async {
    // ProductTypesRepository applies this filter on the server in one request.
    final result = await _repository.getPage(
      ProductTypeListQuery(search: name, page: 1, pageSize: 100),
    );
    return result.fold((failure) => Left(failure), (page) {
      for (final item in page.items) {
        if (CatalogNameNormalizer.normalize(item.name) ==
            CatalogNameNormalizer.normalize(name)) {
          return Right(item);
        }
      }
      return const Right(null);
    });
  }

  String _fallbackCode() {
    final suffix = Random.secure()
        .nextInt(0x100000000)
        .toRadixString(16)
        .padLeft(8, '0');
    return 'product-type-$suffix';
  }

  QuickCreateResult _result(ProductType value) => QuickCreateResult(
    id: value.id,
    name: value.name,
    code: value.code,
  );
}
