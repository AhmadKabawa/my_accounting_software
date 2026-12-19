import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit_provider.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_definition_save_result.dart';

class _EmptyPricingRepository implements ProductPricingRepository {
  static int activePriceListCalls = 0;
  @override
  Future<Either<Failure, String>> getProductName(int productId) async =>
      const Right('Test product');

  @override
  Future<Either<Failure, List<ProductPricingPriceList>>>
  getActivePriceLists() async {
    activePriceListCalls++;
    return const Right([]);
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() async {
    _EmptyPricingRepository.activePriceListCalls = 0;
    await sl.reset();
    sl.registerFactoryParam<ProductPricingCubit, int, void>(
      (productId, _) => ProductPricingCubit(
        productId: productId,
        productPricing: _EmptyPricingRepository(),
      ),
    );
  });

  tearDown(() async {
    await sl.reset();
  });

  test(
    'shares one Cubit between pricing and quantity tabs and closes it with scope events',
    () async {
      final events = ProductDetailsEvents();
      final registry = ProductDraftRegistry();
      final scope = ProductDetailsScope(
        productId: 7,
        readOnly: false,
        canManage: true,
        registry: registry,
        events: events,
      );

      final first = ProductPricingCubitProvider.obtain(scope);
      final second = ProductPricingCubitProvider.obtain(scope);
      expect(identical(first, second), isTrue);

      await Future<void>.delayed(Duration.zero);
      expect(_EmptyPricingRepository.activePriceListCalls, 1);

      events.publish(
        SaveCompleted(
          ProductDefinitionSaveResult(
            productId: 7,
            updatedAt: DateTime.utc(2026, 12, 17),
            colorIdMap: {},
            variantIdMap: {},
            barcodeIdMap: {},
            generatedBarcodeMap: {},
            productImageIdMap: {},
            colorImageIdMap: {},
            appliedSections: [],
            storageCleanupPaths: [],
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(_EmptyPricingRepository.activePriceListCalls, 2);

      scope.dispose();
      registry.dispose();
      await events.close();
      await Future<void>.delayed(Duration.zero);

      expect(first.isClosed, isTrue);
    },
  );
}
