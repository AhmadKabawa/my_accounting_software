import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/costs/domain/cost_change_preview.dart';
import 'package:accounting_software/app/features/costs/domain/cost_currency.dart';
import 'package:accounting_software/app/features/costs/domain/costs_repository.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_form_cubit.dart';

class _CostsRepositoryFake implements CostsRepository {
  Future<Either<Failure, List<CostChangePreview>>> Function()? preview;
  Future<Either<Failure, Unit>> Function()? saveVariant;
  Future<Either<Failure, Unit>> Function()? saveModel;
  int previewCalls = 0;
  int variantSaveCalls = 0;
  int modelSaveCalls = 0;

  @override
  Future<Either<Failure, List<CostCurrency>>> getActiveCurrencies() async =>
      const Right([
        CostCurrency(id: 1, code: 'USD', name: 'US Dollar', isBase: true),
        CostCurrency(id: 2, code: 'EUR', name: 'Euro'),
      ]);

  @override
  Future<Either<Failure, List<int>>> getProductVariantIds(
    int productId,
  ) async => const Right([11, 12, 13]);

  @override
  Future<Either<Failure, List<CostChangePreview>>> previewChange({
    required List<int> variantIds,
    required String newCost,
    CostCurrency? currency,
  }) {
    previewCalls++;
    return preview?.call() ?? Future.value(const Right(<CostChangePreview>[]));
  }

  @override
  Future<Either<Failure, Unit>> setVariantCost({
    required int variantId,
    required String cost,
    required int currencyId,
    required String reason,
  }) {
    variantSaveCalls++;
    return saveVariant?.call() ?? Future.value(const Right(unit));
  }

  @override
  Future<Either<Failure, Unit>> setModelCost({
    required int productId,
    required String cost,
    required int currencyId,
    required String reason,
  }) {
    modelSaveCalls++;
    return saveModel?.call() ?? Future.value(const Right(unit));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('CostsFormCubit', () {
    test('loads active currencies and all model variant ids', () async {
      final repository = _CostsRepositoryFake();
      final cubit = CostsFormCubit(repository);

      await cubit.loadCurrencies();
      await cubit.loadModelVariants(5);

      expect(cubit.currencies.map((item) => item.code), ['USD', 'EUR']);
      expect(cubit.currencies.first.isBase, isTrue);
      expect(cubit.modelVariantIds, [11, 12, 13]);
      await cubit.close();
    });

    test('preview failure is retained without blocking a later save', () async {
      final repository = _CostsRepositoryFake()
        ..preview = () async => Left(NetworkFailure());
      final cubit = CostsFormCubit(repository);

      await cubit.previewChange([11], '10.25');
      expect(cubit.previewFailure, isNotNull);
      expect(cubit.state, CostsFormStatus.idle);

      await cubit.saveVariant(
        variantId: 11,
        cost: '10.25',
        currencyId: 1,
        reason: 'Correction',
      );
      expect(repository.variantSaveCalls, 1);
      expect(cubit.state, CostsFormStatus.idle);
      await cubit.close();
    });

    test('duplicate save is ignored while the first RPC is pending', () async {
      final repository = _CostsRepositoryFake();
      final pending = Completer<Either<Failure, Unit>>();
      repository.saveVariant = () => pending.future;
      final cubit = CostsFormCubit(repository);

      final first = cubit.saveVariant(
        variantId: 11,
        cost: '10',
        currencyId: 1,
        reason: 'Correction',
      );
      await cubit.saveVariant(
        variantId: 11,
        cost: '10',
        currencyId: 1,
        reason: 'Correction',
      );

      expect(repository.variantSaveCalls, 1);
      pending.complete(const Right(unit));
      await first;
      expect(cubit.state, CostsFormStatus.idle);
      await cubit.close();
    });

    test('model save uses the model RPC once', () async {
      final repository = _CostsRepositoryFake();
      final cubit = CostsFormCubit(repository);

      await cubit.saveModel(
        productId: 5,
        cost: '8.75',
        currencyId: 1,
        reason: 'Initial model cost',
      );

      expect(repository.modelSaveCalls, 1);
      expect(repository.variantSaveCalls, 0);
      await cubit.close();
    });
  });
}
