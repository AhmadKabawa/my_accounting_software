import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/domain/product_quick_setup.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/presentation/cubit/product_quick_setup_cubit.dart';

const _currency = (id: 5, code: 'EUR', decimals: 2);

class _Repository implements ProductQuickSetupRepository {
  bool completed = false;
  bool commitBeforeConnectionLoss = false;
  bool loseReply = true;
  int finishCalls = 0;

  ProductQuickSetup get setup => ProductQuickSetup(
    name: 'Model',
    draft: true,
    complete: completed,
    variantIds: const [5, 6, 8],
    baseCurrency: _currency,
    priceLists: const [
      (id: 10, name: 'Retail', currency: _currency, isDefault: true),
    ],
  );

  @override
  Future<Either<Failure, ProductQuickSetup>> load(
    int productId,
    int branchId,
  ) async {
    expect(productId, 17);
    expect(branchId, 9);
    return Right(setup);
  }

  @override
  Future<Either<Failure, ProductQuickSetup>> finish({
    required int productId,
    required int branchId,
    required List<int> variantIds,
    required int priceListId,
    required Decimal price,
    required Decimal cost,
    required String reason,
  }) async {
    finishCalls++;
    expect(variantIds, [5, 6, 8]);
    expect(priceListId, 10);
    expect(price, Decimal.parse('25.50'));
    expect(cost, Decimal.parse('10.25'));
    if (loseReply) {
      completed = commitBeforeConnectionLoss;
      return const Left(NetworkFailure());
    }
    completed = true;
    return Right(setup);
  }
}

void main() {
  late _Repository repository;
  late ProductQuickSetupCubit cubit;

  setUp(() async {
    repository = _Repository();
    cubit = ProductQuickSetupCubit(repository, productId: 17, branchId: 9);
    addTearDown(cubit.close);
    await cubit.load();
    cubit.setPrice('25.50');
    cubit.setCost('10.25');
  });

  test('a lost success reply is recovered from the saved checkpoint', () async {
    repository.commitBeforeConnectionLoss = true;
    await cubit.finish('Quick setup');
    expect(cubit.state.status, ProductQuickSetupStatus.review);
    await cubit.finish('Quick setup');
    expect(repository.finishCalls, 1);
    await cubit.load();
    expect(cubit.state.setup?.complete, isTrue);
    expect(cubit.state.canFinish, isFalse);
    expect(repository.finishCalls, 1);
  });

  test('a failed attempt retains the inputs for an explicit retry', () async {
    await cubit.finish('Quick setup');
    await cubit.load();
    expect(cubit.state.canFinish, isTrue);
    expect(cubit.state.price, '25.50');
    expect(cubit.state.cost, '10.25');
    repository.loseReply = false;
    await cubit.finish('Quick setup');
    expect(cubit.state.setup?.complete, isTrue);
    expect(repository.finishCalls, 2);
  });

  test('an overprecise amount never reaches the save method', () async {
    cubit.setPrice('25.555');
    expect(cubit.state.canFinish, isFalse);
    await cubit.finish('Quick setup');
    expect(repository.finishCalls, 0);
  });
}
