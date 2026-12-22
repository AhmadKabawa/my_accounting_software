import 'package:accounting_software/app/core/foundation/costs/accounting_cost_operations.dart';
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
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_date_picker_field/app_date_picker_field.dart';
import 'package:accounting_software/app/features/costs/presentation/localization/costs_keys.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/costs/domain/cost_adjustment.dart';
import 'package:accounting_software/app/features/costs/domain/cost_change_preview.dart';
import 'package:accounting_software/app/features/costs/domain/cost_currency.dart';
import 'package:accounting_software/app/features/costs/domain/cost_entry.dart';
import 'package:accounting_software/app/features/costs/domain/costs_query.dart';
import 'package:accounting_software/app/features/costs/domain/costs_repository.dart';
import 'package:accounting_software/app/features/costs/presentation/costs_history_screen.dart';
import 'package:accounting_software/app/features/costs/presentation/cubit/costs_history_cubit.dart';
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

class _CostsRepository implements CostsRepository {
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
  final entry = const CostEntry(
    variantId: 7,
    productId: 4,
    productName: 'Shirt',
    sku: 'SKU-7',
    currencyId: 1,
    currencyCode: 'USD',
    averageCost: '12.34',
    updatedAt: null,
  );
  final history = [
    CostAdjustment(
      id: 10,
      targetType: 'VARIANT',
      targetId: 7,
      targetName: 'Shirt · SKU-7',
      oldCostBase: '10.00',
      newCostBase: '12.50',
      inputCost: '12.50',
      inputCurrencyId: 1,
      inputCurrencyCode: 'USD',
      reason: 'Initial cost',
      createdAt: DateTime.utc(2026, 12, 1),
    ),
    CostAdjustment(
      id: 11,
      targetType: 'MISC',
      targetId: 99,
      oldCostBase: null,
      newCostBase: '2.00',
      inputCost: '2.00',
      inputCurrencyId: 1,
      inputCurrencyCode: 'USD',
      reason: 'Correction',
      createdAt: DateTime.utc(2026, 12, 2),
    ),
  ];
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
      items: [entry],
      totalCount: 1,
      currentPage: query.page,
      totalPages: 1,
    ),
  );
  @override
  Future<Either<Failure, PagedResult<CostAdjustment>>> getHistory({
    required int page,
    required int pageSize,
    String? targetType,
    DateTime? from,
    DateTime? to,
  }) async => Right(
    PagedResult(
      items: history,
      totalCount: history.length,
      currentPage: page,
      totalPages: 1,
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
  sl.registerFactory<CostsHistoryCubit>(
    () => CostsHistoryCubit(repository: repository, flashMessages: sl()),
  );
  await access.load();
  return access;
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
      for (final dark in [false, true]) {
        testWidgets('cost history screen $width $direction dark=$dark', (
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
                child: const CostsHistoryScreen(),
              ),
            ),
          );
          expect(find.text('Shirt · SKU-7'), findsOneWidget);
          expect(find.text('Variant'), findsWidgets);
          expect(find.text('Unknown target'), findsOneWidget);
          expect(find.text('#99'), findsOneWidget);
          expect(find.textContaining('USD'), findsWidgets);
          expect(find.byTooltip('Edit cost'), findsNothing);
          expect(find.byTooltip('More actions'), findsNothing);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('phone date filter sheet refreshes the other date boundary', (
    tester,
  ) async {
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
        body: BlocProvider.value(
          value: access,
          child: const CostsHistoryScreen(),
        ),
      ),
    );

    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    AppDatePickerField field(CostsKeys label) =>
        tester.widget<AppDatePickerField>(
          find.byWidgetPredicate(
            (widget) => widget is AppDatePickerField && widget.label == label,
          ),
        );

    final from = DateTime(2026, 12, 1);
    final to = DateTime(2026, 12, 2);
    field(CostsKeys.dateFrom).onChanged(from);
    await tester.pumpAndSettle();
    expect(field(CostsKeys.dateTo).firstDate, from);
    field(CostsKeys.dateTo).onChanged(to);
    await tester.pumpAndSettle();
    expect(field(CostsKeys.dateFrom).lastDate, to);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(find.textContaining('From date'), findsOneWidget);
    expect(find.textContaining('To date'), findsOneWidget);
  });

  testWidgets('cost history screen fails closed without costs.view', (
    tester,
  ) async {
    final access = await _register({});
    await sl.unregister<CostsHistoryCubit>();
    addTearDown(() async {
      await access.close();
      await sl.reset();
    });
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: BlocProvider.value(
            value: access,
            child: const CostsHistoryScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('You do not have permission to view cost data'),
      findsOneWidget,
    );
    expect(find.text('Shirt · SKU-7'), findsNothing);
  });
}
