import 'package:accounting_software/app/core/foundation/costs/accounting_cost_operations.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_cost_line_adapter.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/costs/domain/cost_adjustment.dart';
import 'package:accounting_software/app/features/costs/domain/cost_change_preview.dart';
import 'package:accounting_software/app/features/costs/domain/cost_currency.dart';
import 'package:accounting_software/app/features/costs/domain/cost_entry.dart';
import 'package:accounting_software/app/features/costs/domain/costs_query.dart';
import 'package:accounting_software/app/features/costs/domain/costs_repository.dart';
import 'package:accounting_software/app/features/costs/domain/product_cost_list_repository.dart';
import 'package:accounting_software/app/features/costs/presentation/costs_screen.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_form_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_history_cubit.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/product_cost_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_document_adapter_impl.dart';
import '../../../helpers/localized_app.dart';
import '../../../helpers/memory_storage.dart';
import '../../../helpers/screen_matrix.dart';

class _AccessRepository implements AccessRepository {
  _AccessRepository(this.permissions);
  final Set<Permission> permissions;
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: 'test',
      username: 'test',
      email: null,
      isSuperAdmin: false,
      roles: const [],
      permissions: permissions,
      branches: const [],
      warehouses: const [],
      posTerminals: const [],
    ),
  );
}

class _CostsRepository implements CostsRepository, ProductCostListRepository {
  @override
  Future<Either<Failure, PaginatedResult<ProductCostRow>>> page(
    CostsQuery query,
  ) async => Right(
    PaginatedResult(
      items: const [
        ProductCostRow(id: 4, name: 'Shirt', updatedAt: null, measures: []),
      ],
      totalCount: 1,
      currentPage: query.page,
      totalPages: 1,
    ),
  );

  @override
  Future<Either<Failure, ProductCostVariants>> variants(
    int productId, {
    required int? currencyId,
  }) async => Right((rows: [row], truncated: false));

  @override
  Future<Either<Failure, CostBatchResult>> setVariantsCost({
    required List<int> variantIds,
    required String cost,
    required int currencyId,
    required String reason,
  }) async =>
      Right(CostBatchResult(batchId: 'test', affectedCount: variantIds.length));
  @override
  bool get searchWasTruncated => false;
  final row = const CostEntry(
    variantId: 7,
    productId: 4,
    productName: 'Shirt',
    sku: 'SKU-7',
    currencyId: 1,
    currencyCode: 'USD',
    averageCost: '12.34',
    lastPurchaseCost: '8.12',
    variantName: 'Blue / M',
    updatedAt: null,
  );
  @override
  Future<Either<Failure, List<CostCurrency>>> getActiveCurrencies() async =>
      const Right([
        CostCurrency(id: 1, code: 'USD', name: 'US Dollar', isBase: true),
      ]);
  @override
  Future<Either<Failure, PagedResult<CostEntry>>> getCosts(
    CostsQuery query,
  ) async => Right(
    PagedResult(
      items: [row],
      totalCount: 1,
      currentPage: query.page,
      totalPages: 1,
    ),
  );
  @override
  Future<Either<Failure, PagedResult<CostAdjustment>>> getHistory({
    required int page,
    required int pageSize,
    int? productId,
    DateTime? from,
    DateTime? to,
  }) async => Right(
    PagedResult(
      items: const [],
      totalCount: 0,
      currentPage: page,
      totalPages: 0,
    ),
  );
  @override
  Future<Either<Failure, List<int>>> getProductVariantIds(
    int productId,
  ) async => const Right([7]);
  @override
  Future<Either<Failure, List<CostChangePreview>>> previewChange({
    required List<int> variantIds,
    required String newCost,
    CostCurrency? currency,
  }) async => const Right([]);
  @override
  Future<Either<Failure, Unit>> setVariantCost({
    required int variantId,
    required String cost,
    required int currencyId,
    required String reason,
  }) async => const Right(unit);
  @override
  Future<Either<Failure, Unit>> setModelCost({
    required int productId,
    required String cost,
    required int currencyId,
    required String reason,
  }) async => const Right(unit);
}

Future<AccessCubit> _register(Set<Permission> permissions) async {
  await sl.reset();
  sl.registerFactory<FlashMessages>(FlashMessages.new);
  sl.registerSingleton(AppSettingsManager(storage: MemoryStorage()));
  final access = AccessCubit(
    getMyAccess: GetMyAccessUseCase(_AccessRepository(permissions)),
  );
  sl.registerSingleton<AccessCubit>(access);
  final repository = _CostsRepository();
  sl.registerFactory<ProductCostListCubit>(
    () => ProductCostListCubit(repository, flashMessages: sl()),
  );
  sl.registerSingleton<ProductCostLineAdapter>(
    const ProductLineDocumentAdapterImpl(),
  );
  sl.registerFactory<CostsHistoryCubit>(
    () => CostsHistoryCubit(repository: repository, flashMessages: sl()),
  );
  sl.registerFactory<CostsFormCubit>(() => CostsFormCubit(repository));
  await access.load();
  return access;
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
      for (final dark in [false, true]) {
        testWidgets('costs screen $width $direction dark=$dark', (
          tester,
        ) async {
          final access = await _register({
            const Permission('costs.view'),
            const Permission('costs.manage'),
          });
          addTearDown(() async {
            await access.close();
            await sl.reset();
          });
          await pumpScreenMatrix(
            tester,
            width: width,
            direction: direction,
            dark: dark,
            home: Scaffold(
              body: BlocProvider.value(
                value: access,
                child: const CostsScreen(),
              ),
            ),
          );
          expect(find.text('Shirt'), findsOneWidget);
          expect(find.text('Blue / M'), findsNothing);
          expect(find.byTooltip('Cost change history'), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('expanded cost rows show one amount at a time', (tester) async {
    final access = await _register({const Permission('costs.view')});
    addTearDown(() async {
      await access.close();
      await sl.reset();
    });
    await pumpScreenMatrix(
      tester,
      width: 360,
      direction: TextDirection.ltr,
      dark: false,
      home: Scaffold(
        body: BlocProvider.value(value: access, child: const CostsScreen()),
      ),
    );
    await tester.tap(find.byTooltip('Show variants'));
    await tester.pumpAndSettle();
    expect(find.textContaining('12.34'), findsOneWidget);
    expect(find.textContaining('8.12'), findsNothing);
    await tester.tap(find.text('Last purchase cost'));
    await tester.pumpAndSettle();
    expect(find.textContaining('12.34'), findsNothing);
    expect(find.textContaining('8.12'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('costs screen fails closed without costs.view', (tester) async {
    final access = await _register({});
    await sl.unregister<ProductCostListCubit>();
    addTearDown(() async {
      await access.close();
      await sl.reset();
    });
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BlocProvider.value(value: access, child: const CostsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('You do not have permission to view cost data'),
      findsOneWidget,
    );
    expect(find.text('Shirt'), findsNothing);
  });

  testWidgets('edit actions are hidden without costs.manage', (tester) async {
    final access = await _register({const Permission('costs.view')});
    addTearDown(() async {
      await access.close();
      await sl.reset();
    });
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BlocProvider.value(value: access, child: const CostsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Edit cost'), findsNothing);
    expect(find.byTooltip('More actions'), findsNothing);
    expect(
      find.text('Read only; you do not have permission to change costs'),
      findsWidgets,
    );
  });
}
