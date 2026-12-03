import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/exceptions/app_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/create_product_draft_model.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/create_product_draft_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/data/create_product_draft_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_command.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/create_product_draft_result.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_slug_conflict_failure.dart';

class _Remote implements CreateProductDraftRemoteDataSource {
  _Remote(this.result);
  final ApiResult<CreateProductDraftModel> result;

  @override
  Future<ApiResult<CreateProductDraftModel>> create(
    CreateProductDraftCommand command,
  ) async => result;
}

CreateProductDraftCommand _command() => CreateProductDraftCommand(
  header: const {
    'name': 'Sample',
    'slug': 'sample-000001',
    'product_type_id': 2,
  },
);

void main() {
  test('maps SQLSTATE 23505 to the typed slug-conflict failure', () async {
    final repository = CreateProductDraftRepositoryImpl(
      _Remote(ApiFailure<CreateProductDraftModel>(
        ApiException.conflict(errorCode: '23505'),
      )),
    );

    final result = await repository.create(_command());

    expect(result.fold((failure) => failure, (_) => null), isA<ProductSlugConflictFailure>());
  });

  for (final code in ['ERP22', 'ERP29']) {
    test('maps $code through the shared translated error mapper', () async {
      final repository = CreateProductDraftRepositoryImpl(
        _Remote(ApiFailure<CreateProductDraftModel>(
          ApiException.erp(errorCode: code),
        )),
      );

      final result = await repository.create(_command());

      expect(result.isLeft(), isTrue);
      expect(result.fold((failure) => failure, (_) => null), isA<Failure>());
      expect(result.fold((failure) => failure.messageKey, (_) => null), isNotNull);
    });
  }

  test('maps a non-business exception without exposing server text', () async {
    final repository = CreateProductDraftRepositoryImpl(
      _Remote(ApiFailure<CreateProductDraftModel>(
        ApiException.badRequest(serverMessage: 'raw database detail'),
      )),
    );

    final result = await repository.create(_command());

    expect(result.isLeft(), isTrue);
    expect(
      result.fold((failure) => failure.messageKey.key, (_) => ''),
      isNot(contains('raw database detail')),
    );
  });

  test('does not treat an unrelated 409 as a slug collision', () async {
    final repository = CreateProductDraftRepositoryImpl(
      _Remote(ApiFailure<CreateProductDraftModel>(
        ApiException.conflict(errorCode: 'OTHER_CONFLICT'),
      )),
    );

    final result = await repository.create(_command());

    expect(result.fold((failure) => failure, (_) => null), isNot(isA<ProductSlugConflictFailure>()));
  });
}
