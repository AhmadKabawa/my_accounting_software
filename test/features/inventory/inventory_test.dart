import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_document_adapter_impl.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_task_keys.dart';

import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/domain/product_reorder_repository.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_shell.dart';
import 'package:accounting_software/app/core/localization/keys/work_panel_keys.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/data/product_reorder_policy_repository.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/product_reorder_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/inventory/adjustments/presentation/count_keys.dart';
import 'package:accounting_software/app/features/inventory/presentation/routing/inventory_routes.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/routing/reorder_routes.dart';
import 'package:accounting_software/app/features/inventory/reorder_levels/presentation/reorder_keys.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/inventory/data/inventory_repository.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_models.dart';
import 'package:accounting_software/app/features/inventory/presentation/inventory_keys.dart';
import 'package:accounting_software/app/features/inventory/presentation/inventory_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/features/inventory/presentation/inventory_page.dart';
import '../../helpers/localized_app.dart';
import '../../helpers/product_line_evidence.dart';
import '../../helpers/memory_storage.dart';
import '../../helpers/screen_matrix.dart';
import 'reorder_levels/product_reorder_fixtures.dart';

class _Access extends Mock implements AccessRepository {}

class _Api extends Mock implements IApiClient {}

class _VariantApi extends _Api {
  int calls = 0;

  @override
  Future<ApiResult<T>> get<T>(
    AppEndpoint path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool? requiresAuth,
  }) async {
    calls++;
    expect(path.path, '/rest/v1/product_variants');
    expect(queryParameters?['id'], 'eq.2');
    expect(queryParameters?['limit'], '1');
    return ApiSuccess(fromJsonList!([
      {
        'id': 2, 'product_id': 1, 'sku': 'SKU-2', 'variant_name': '',
        'product': {'name': 'Shirt'},
        'color': {'name': 'Blue'},
        'size': {'name': 'Large'},
      },
    ]));
  }
}

class _ProductBalanceApi extends _Api {
  _ProductBalanceApi(this.rows, {this.exact = true});

  final List<StockRow> rows;
  final bool exact;
  int calls = 0;

  @override
  Future<ApiResult<PaginatedResult<T>>> getPaginated<T>(
    AppEndpoint path, {
    required JsonFactory<T> fromJson,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool? requiresAuth = true,
    PaginatedParser? parser = PaginatedParserPresets.supabase,
    int? page = 1,
    int? limit = 20,
  }) async {
    calls++;
    expect(path.path, '/rest/v1/v_stock_available');
    expect(queryParameters?['product_id'], 'eq.1');
    expect(queryParameters?['warehouse_id'], 'in.(2)');
    expect(requiresAuth, isTrue);
    expect(page, 1);
    expect(limit, 500);
    return ApiSuccess(
      PaginatedResult(
        items: rows.map(fromJson).toList(),
        totalCount: rows.length,
        currentPage: 1,
        totalPages: 1,
        totalIsExact: exact,
      ),
    );
  }
}

class _ProductPagingApi extends _Api {
  _ProductPagingApi({this.error});

  final ApiException? error;
  final requests = <Map<String, dynamic>>[];
  int legacyCalls = 0;

  @override
  Future<ApiResult<T>> post<T>(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool? requiresAuth = true,
  }) async {
    expect(path.path, '/rest/v1/rpc/get_inventory_product_balances');
    final query = (data as Map<String, dynamic>)['p_query'] as Map<String, dynamic>;
    requests.add(query);
    if (error case final failure?) return ApiFailure(failure);
    return ApiSuccess(fromJson!({
      'count': 1,
      'rows': [
        if (query['mode'] == 'products')
          {
            'product_id': 1,
            'product_name': 'Product on one row',
            'variant_count': 2,
            'quantities': [
              {
                'unit_id': 3,
                'unit_name': 'Piece',
                'quantity_available': '15.125',
                'quantity_reserved': '3',
              },
              {
                'unit_id': null,
                'unit_name': null,
                'quantity_available': '500',
              },
            ],
          }
        else
          {
            'product_id': 1,
            'variant_id': 2,
            'variant_name': 'Small variant',
            'sku': 'CAT-10-CHILD',
            'warehouse_id': 2,
            'warehouse_name': 'Main warehouse',
            'quantity_available': '7.125',
            'quantity_reserved': '1',
          },
      ],
    }));
  }

  @override
  Future<ApiResult<PaginatedResult<T>>> getPaginated<T>(
    AppEndpoint path, {
    required JsonFactory<T> fromJson,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool? requiresAuth = true,
    PaginatedParser? parser = PaginatedParserPresets.supabase,
    int? page = 1,
    int? limit = 20,
  }) async {
    if (path.path == '/rest/v1/v_stock_available') legacyCalls++;
    return ApiSuccess(PaginatedResult(
      items: const [],
      totalCount: 0,
      currentPage: page!,
      totalPages: 1,
    ));
  }
}

class _ProductPagingRepository extends InventoryRepository {
  const _ProductPagingRepository(super.api);

  @override
  Future<Either<Failure, StockLookups>> lookups(
    InventoryScope scope, {
    int? variant,
  }) async => const Right(_lookups);
}

StockRow _balanceRow(int variant, String available, String reserved) => {
  'product_id': 1,
  'variant_id': variant,
  'warehouse_id': 2,
  'quantity_available': available,
  'quantity_reserved': reserved,
};

const _lookups = StockLookups(
  [StockProduct(1, 'Extremely long product name in the inventory catalogue')],
  [
    StockVariant(
      2,
      1,
      'Dark blue with an unusually long size descriptor',
      'LONG-SKU-000001',
    ),
  ],
);
AccessSnapshot _snapshot({
  bool cost = false,
  bool central = false,
  bool read = true,
  bool unrelatedGrant = false,
  bool reorderManage = false,
}) =>
    AccessSnapshot(
      userId: 'u',
      username: 'test',
      email: null,
      isSuperAdmin: false,
      roles: const [],
      permissions: {
        if (read) const Permission('inventory.view'),
        if (reorderManage) const Permission('catalog.manage'),
        if (unrelatedGrant) const Permission('sales.view'),
        if (cost) const Permission('costs.view'),
        if (central) const Permission('warehouse.central.access'),
      },
      branches: [
        AccessBranch(
          id: 1,
          code: 'A',
          name: 'Branch',
          canView: true,
          canOperate: reorderManage,
        ),
      ],
      warehouses: const [
        AccessWarehouse(
          id: 2,
          code: 'W',
          name: 'Very long warehouse name',
          type: 'GENERAL',
          branchId: 1,
          isSellable: true,
        ),
        AccessWarehouse(
          id: 3,
          code: 'D',
          name: 'Damaged',
          type: 'DAMAGED',
          branchId: 1,
          isSellable: false,
        ),
        AccessWarehouse(
          id: 8,
          code: 'C',
          name: 'Central',
          type: 'CENTRAL',
          branchId: null,
          isSellable: true,
        ),
        AccessWarehouse(
          id: 9,
          code: 'N',
          name: 'Other branch',
          type: 'GENERAL',
          branchId: 7,
          isSellable: true,
        ),
      ],
      posTerminals: const [],
    );

class _Repository extends InventoryRepository {
  _Repository({this.adjustmentWarehouse, this.balance}) : super(_Api());
  final int? adjustmentWarehouse;
  final ({String available, String reserved})? balance;
  int lookupCalls = 0;
  int? lookupVariant;

  @override
  Future<Either<Failure, StockLookups>> lookups(
    InventoryScope scope, {
    int? variant,
  }) async {
    lookupCalls++;
    lookupVariant = variant;
    return const Right(_lookups);
  }
  @override
  Future<Either<Failure, String>> summary(
    int variant,
    InventoryScope scope,
  ) async => const Right('123456789012.1234');
  @override
  Future<Either<Failure, PaginatedResult<StockRow>>> read(
    InventoryQuery q,
    InventoryScope scope,
    StockLookups options,
  ) async => Right(
    PaginatedResult(
      items: [
        if (q.history)
          InventoryRepository.movementRow({
            'id': 5,
            'variant_id': 2,
            'warehouse_id': adjustmentWarehouse ?? 2,
            'movement_type': adjustmentWarehouse == null
                ? 'PURCHASE_IN'
                : 'ADJUSTMENT_IN',
            if (adjustmentWarehouse != null) ...{
              'reference_type': 'STOCK_ADJ',
              'reference_id': 41,
            },
            'direction': 'IN',
            'quantity': '123456789012.1234',
            'movement_date': '2026-12-25T10:00:00Z',
          })
        else if (q.tab == StockTab.transit)
          {
            'transfer_item_id': 9,
            'variant_id': 2,
            'sku': 'LONG-SKU-000001',
            'from_warehouse_id': 2,
            'to_warehouse_id': 3,
            'quantity_in_transit': '123456789012.1234',
          }
        else
          {
            'warehouse_id': 2,
            'variant_id': 2,
            'sku': 'LONG-SKU-000001',
            'product_name': options.products.first.name,
            'variant_name': options.variants.first.name,
            'quantity_available': balance?.available ?? '123456789012.1234',
            'quantity_reserved': balance?.reserved ?? '1234.1234',
            'min_quantity': '223456789012.1234',
          },
      ],
      totalCount: 1,
      currentPage: q.page,
      totalPages: 1,
    ),
  );
}

class _ProductBalanceRepository extends _Repository {
  _ProductBalanceRepository() : super(balance: _balance);

  static const _balance = (available: '42.125', reserved: '1');
  final requests = <InventoryQuery>[];

  @override
  Future<Either<Failure, StockProductBalance>> productBalance(
    InventoryQuery query,
    InventoryScope scope,
    StockLookups lookups,
  ) async {
    requests.add(query);
    return Right(
      StockProductBalance([
        (
          unit: (id: 1, name: 'Piece'),
          available: Decimal.parse(_balance.available),
          reserved: Decimal.parse(_balance.reserved),
        ),
      ], hasUnknownUnits: false),
    );
  }
}

class _CountingRepository extends _Repository {
  final reads = <InventoryQuery>[];
  bool failLow = false;
  bool inexactTransit = false;
  Completer<Either<Failure, PaginatedResult<StockRow>>>? pendingLow;

  @override
  Future<Either<Failure, PaginatedResult<StockRow>>> read(
    InventoryQuery q,
    InventoryScope scope,
    StockLookups options,
  ) async {
    reads.add(q);
    if (q.tab == StockTab.low) {
      if (pendingLow case final pending?) return pending.future;
      if (failLow) return const Left(NetworkFailure());
    }
    if (q.tab == StockTab.transit && inexactTransit) {
      return Right(PaginatedResult(
        items: const [],
        totalCount: 1,
        currentPage: q.page,
        totalPages: 1,
        totalIsExact: false,
      ));
    }
    return super.read(q, scope, options);
  }
}

class _PartialRepository extends _Repository {
  bool failSummary = true;
  bool failCosts = true;
  bool provideCost = true;
  int costCalls = 0;
  Completer<Either<Failure, Map<int, StockUnitCost>>>? pendingCosts;
  final costStarted = Completer<void>();
  static final StockUnitCost unitCost = (
    money: Money.fromRaw('12.50', 1),
    currency: const CurrencyDisplay(currencyId: 1, label: 'USD', decimalPlaces: 2),
  );

  @override
  Future<Either<Failure, String>> summary(int variant, InventoryScope scope) async =>
      failSummary ? const Left(NetworkFailure()) : const Right('123456789012.1234');

  @override
  Future<Either<Failure, Map<int, StockUnitCost>>> costs(
    InventoryScope scope,
    List<StockRow> rows,
    bool Function() current,
  ) async {
    costCalls++;
    if (!costStarted.isCompleted) costStarted.complete();
    if (pendingCosts case final pending?) return pending.future;
    return failCosts ? const Left(NetworkFailure()) : Right(provideCost ? {5: unitCost} : {});
  }
}

Finder _reorderButton(Object key) =>
    find.byWidgetPredicate((widget) => widget is AppButton && widget.labelKey == key);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadProductLineRouteEvidenceFonts);
  test('product RPC pages only permitted warehouses and preserves exact quantities', () async {
    final api = _ProductPagingApi();
    final repository = InventoryRepository(api);
    const query = InventoryQuery(warehouse: 2, sort: StockSort.variantCount);
    final scope = InventoryScope(_snapshot());
    final page = (await repository.read(query, scope, _lookups))
        .getOrElse(() => throw StateError('Expected product balances'));
    expect(api.requests.single['warehouse_ids'], [2]);
    expect(api.requests.single['sort'], 'variant_count');
    expect(page.totalCount, 1);
    expect(page.totalIsExact, isTrue);
    final balance = page.items.single['product_balance'] as StockProductBalance;
    expect(balance.partitions.single.available, Decimal.parse('15.125'));
    expect(balance.hasUnknownUnits, isTrue);
    final children = await repository.productVariants(query, scope, productId: 1, page: 2);
    expect(children.isRight(), isTrue);
    expect(api.requests.last['mode'], 'variants');
    expect(api.requests.last['product_id'], 1);
    expect(api.requests.last['warehouse_ids'], [2]);
    expect(api.requests.last['offset'], 25);
    expect(api.legacyCalls, 0);
  });

  test('only an absent product RPC calls the scoped legacy balances view', () async {
    for (final (error, legacyCalls) in [
      (ApiException.notFound(errorCode: 'PGRST202'), 1),
      (ApiException.forbidden(), 0),
    ]) {
      final api = _ProductPagingApi(error: error);
      final result = await InventoryRepository(api).read(
        const InventoryQuery(),
        InventoryScope(_snapshot()),
        _lookups,
      );
      expect(result.isRight(), legacyCalls == 1);
      expect(api.legacyCalls, legacyCalls);
    }
  });

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('paged product balances disclose scoped variants at $width $direction dark=$dark', (
          tester,
        ) async {
          final rtl = direction == TextDirection.rtl;
          final applyToAll = width == 1200 && !rtl && !dark;
          final evidence = productLineRouteEvidenceCase(width, rtl: rtl, dark: dark);
          final locale = Locale(rtl ? 'ar' : 'en');
          useTranslations(locale);
          setScreenSize(tester, Size(width, 900));
          final credentials = _Access();
          when(credentials.getMyAccess).thenAnswer((_) async => Right(_snapshot(reorderManage: true, central: applyToAll)));
          final access = AccessCubit(getMyAccess: GetMyAccessUseCase(credentials));
          await access.load();
          final api = _ProductPagingApi();
          final policyApi = ProductReorderTestApi();
          sl.registerSingleton<ProductReorderRepository>(ProductReorderPolicyRepository(policyApi));
          sl.registerFactory<FlashMessages>(FlashMessages.new);
          sl.registerSingleton<AppSettingsManager>(
            AppSettingsManager(storage: MemoryStorage()),
          );
          sl.registerSingleton<ProductLineDocumentAdapter>(
            const ProductLineDocumentAdapterImpl(),
          );
          final router = GoRouter(
            initialLocation: InventoryRoutes.balances.path,
            routes: [
              GoRoute(
                path: InventoryRoutes.balances.path,
                builder: (_, _) => Scaffold(body: InventoryPage(
                  repository: _ProductPagingRepository(api),
                  flashMessages: FlashMessages(),
                  access: access,
                )),
              ),
            ],
          );
          addTearDown(() async {
            router.dispose();
            await access.close();
            await sl.reset();
          });
          await tester.pumpWidget(RepaintBoundary(
            key: productLineRouteEvidenceKey,
            child: buildTestApp(
              router: router,
              locale: locale,
              direction: direction,
              debugShowCheckedModeBanner: evidence == null,
              theme: dark ? AppTheme.dark() : AppTheme.light(),
            ),
          ));
          await tester.pumpAndSettle();
          expect(find.text('Product on one row'), findsOneWidget);
          expect(find.text('15.125'), findsOneWidget);
          expect(find.text('500'), findsNothing);
          expect(api.requests.map((request) => request['mode']), ['products']);
          final disclosure = find.byTooltip(
            rtl ? ProductTaskKeys.expandVariants.ar : ProductTaskKeys.expandVariants.en,
          );
          await tester.ensureVisible(disclosure);
          await tester.tap(disclosure);
          await tester.pumpAndSettle();
          expect(find.text('Small variant · CAT-10-CHILD'), findsOneWidget);
          expect(api.requests.last['mode'], 'variants');
          expect(api.requests.last['product_id'], 1);
          expect(api.requests.last['warehouse_ids'], [2, 3, if (applyToAll) 8]);
          final openPolicy = _reorderButton(ProductReorderKeys.action);
          await tester.ensureVisible(openPolicy);
          await tester.tap(openPolicy);
          await tester.pumpAndSettle();
          expect(find.byType(WorkPanelShell), findsOneWidget);
          expect(policyApi.reads.single, {'product_id': 1});
          expect(policyApi.writes, isEmpty);

          final warehouseField = find.byWidgetPredicate(
            (widget) => widget is CoreEntityPickerField<int> &&
                widget.label == (rtl
                    ? ReorderKeys.warehouseLevelScope.ar
                    : ReorderKeys.warehouseLevelScope.en),
          );
          final chooser = find.descendant(of: warehouseField, matching: find.byType(InkWell)).first;
          await tester.tap(chooser);
          await tester.pumpAndSettle();
          final option = find.widgetWithText(ListTile, 'Main distribution warehouse');
          await tester.ensureVisible(option);
          await tester.tap(option);
          await tester.pumpAndSettle();
          expect(policyApi.reads.last['warehouse_id'], 2);
          final edit = _reorderButton(ProductReorderKeys.editDefault);
          await tester.ensureVisible(edit);
          await tester.tap(edit);
          await tester.pumpAndSettle();
          final minimum = find.byWidgetPredicate((widget) =>
            widget is AppTextField && widget.labelKey == ReorderKeys.minimum,
          );
          await tester.ensureVisible(minimum);
          await tester.enterText(minimum, rtl ? '٤٫٢٥' : '4.25');
          await tester.pumpAndSettle();
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.pumpAndSettle();
          if (evidence != null) {
            await captureProductLineEvidence(tester, 'inventory-reorder-policy-$evidence');
          }
          if (applyToAll) {
            final toggle = find.descendant(
              of: find.byType(WorkPanelShell), matching: find.byType(Switch),
            );
            await tester.ensureVisible(toggle);
            await tester.tap(toggle);
            await tester.pumpAndSettle();
            await tester.tap(_reorderButton(CommonKeys.save));
            await tester.pumpAndSettle();
            expect(policyApi.writes, isEmpty);
            final confirmation = find.byType(ConfirmDialogContent);
            expect(tester.widget<ConfirmDialogContent>(confirmation).severity,
                   ConfirmDialogSeverity.critical);
            expect(find.descendant(
              of: confirmation,
              matching: find.textContaining('Main distribution warehouse · Central distribution warehouse'),
            ), findsOneWidget);
            final confirm = find.descendant(
              of: confirmation, matching: _reorderButton(CommonKeys.save),
            );
            await tester.ensureVisible(confirm);
            await tester.tap(confirm);
            await tester.pumpAndSettle();
            expect(policyApi.writes.single['default'], containsPair('min_quantity', '4.25'));
            expect(policyApi.writes.single['warehouses'], [
              {'warehouse_id': 2, 'expected_revision': 4},
              {'warehouse_id': 8, 'expected_revision': 9},
            ]);
          } else {
            await tester.tap(_reorderButton(CommonKeys.cancel));
            await tester.pumpAndSettle();
            expect(_reorderButton(WorkPanelKeys.keepEditing), findsOneWidget);
            await tester.tap(_reorderButton(WorkPanelKeys.discard));
            await tester.pumpAndSettle();
            expect(find.byType(WorkPanelShell), findsNothing);
            expect(policyApi.writes, isEmpty);
          }

          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  test('balance badge and cards share exact counts across tab and page changes', () async {
    final authorization = _Access();
    when(authorization.getMyAccess).thenAnswer((_) async => Right(_snapshot()));
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(authorization));
    await access.load();
    addTearDown(access.close);
    final repository = _CountingRepository();
    final cubit = InventoryCubit(repository, access, _lookups, FlashMessages());
    addTearDown(cubit.close);

    await cubit.load();
    expect(await cubit.counts(cubit.state.query), [1, 1]);
    expect(cubit.lowCount, 1);
    expect(repository.reads.length, 3);
    await cubit.setPage(2);
    await cubit.setSort('quantity', false);
    await cubit.setQuery(cubit.state.query.change(tab: StockTab.low));
    expect(await cubit.counts(cubit.state.query), [1, 1]);
    expect(cubit.lowCount, 1);
    expect(repository.reads.length, 6);

    // Refresh reuses the selected low-stock page count and reads transit once.
    await cubit.refresh();
    expect(await cubit.counts(cubit.state.query), [1, 1]);
    expect(repository.reads.length, 8);
    expect(repository.reads.where((q) => q.tab == StockTab.low).length, 3);

    await cubit.setQuery(cubit.state.query.change(warehouse: 2));
    expect(await cubit.counts(cubit.state.query), [1, 1]);
    expect(repository.reads.length, 10);
    expect(repository.reads.skip(8).every((q) => q.warehouse == 2), isTrue);
  });

  test('balance metrics keep failed or inexact counts unknown and recover on refresh', () async {
    final authorization = _Access();
    when(authorization.getMyAccess).thenAnswer((_) async => Right(_snapshot()));
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(authorization));
    await access.load();
    addTearDown(access.close);
    final repository = _CountingRepository()
      ..failLow = true
      ..inexactTransit = true;
    final cubit = InventoryCubit(repository, access, _lookups, FlashMessages());
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state.result!.items, isNotEmpty);
    expect(await cubit.counts(cubit.state.query), [null, null]);
    expect(cubit.lowCount, isNull);
    expect(repository.reads.length, 3);
    repository.failLow = false;
    repository.inexactTransit = false;
    await cubit.refresh();
    expect(await cubit.counts(cubit.state.query), [1, 1]);
    expect(cubit.lowCount, 1);
    expect(repository.reads.length, 6);
  });

  test('late balance metrics cannot overwrite a newer warehouse filter', () async {
    final authorization = _Access();
    when(authorization.getMyAccess).thenAnswer((_) async => Right(_snapshot()));
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(authorization));
    await access.load();
    addTearDown(access.close);
    final repository = _CountingRepository();
    final pending = Completer<Either<Failure, PaginatedResult<StockRow>>>();
    repository.pendingLow = pending;
    final cubit = InventoryCubit(repository, access, _lookups, FlashMessages());
    addTearDown(cubit.close);

    final oldLoad = cubit.load();
    final oldMetrics = cubit.counts(cubit.state.query);
    final sameMetrics = cubit.counts(cubit.state.query);
    expect(repository.reads.length, 3);

    repository.pendingLow = null;
    await cubit.setQuery(cubit.state.query.change(warehouse: 2));
    expect(await cubit.counts(cubit.state.query), [1, 1]);
    expect(cubit.lowCount, 1);
    expect(repository.reads.length, 6);

    pending.complete(const Right(PaginatedResult(
      items: <StockRow>[],
      totalCount: 99,
      currentPage: 1,
      totalPages: 1,
    )));
    await oldLoad;
    expect(await oldMetrics, [null, null]);
    expect(await sameMetrics, [null, null]);
    expect(cubit.lowCount, 1);
    expect(cubit.state.query.warehouse, 2);
  });

  test('late balance metrics cannot expose counts after access is revoked', () async {
    final authorization = _Access();
    when(authorization.getMyAccess).thenAnswer((_) async => Right(_snapshot()));
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(authorization));
    await access.load();
    addTearDown(access.close);
    final repository = _CountingRepository();
    final pending = Completer<Either<Failure, PaginatedResult<StockRow>>>();
    repository.pendingLow = pending;
    final cubit = InventoryCubit(repository, access, _lookups, FlashMessages());
    addTearDown(cubit.close);

    final load = cubit.load();
    final metrics = cubit.counts(cubit.state.query);
    when(authorization.getMyAccess).thenAnswer((_) async => Right(_snapshot(read: false)));
    await access.load();
    pending.complete(const Right(PaginatedResult(
      items: <StockRow>[],
      totalCount: 99,
      currentPage: 1,
      totalPages: 1,
    )));
    await load;
    expect(await metrics, [null, null]);
    expect(cubit.lowCount, isNull);
    expect(cubit.state.failure, isA<PermissionFailure>());
  });

  test('history keeps movements and independently recovers supplementary reads', () async {
    final authorization = _Access();
    when(authorization.getMyAccess).thenAnswer((_) async => Right(_snapshot(cost: true)));
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(authorization));
    await access.load();
    addTearDown(access.close);
    final repository = _PartialRepository();
    final cubit = InventoryCubit(repository, access, _lookups, FlashMessages(), variant: 2);
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state.failure, isNull);
    expect(cubit.state.result!.items.single['id'], 5);
    expect(cubit.state.result!.items.single['display_cost'], isNull);
    expect(cubit.summary, isNull);
    expect(cubit.summaryUnavailable, isTrue);
    expect(cubit.costsUnavailable, isTrue);
    expect(repository.costCalls, 1);

    repository.failCosts = false;
    await cubit.refresh();
    expect(cubit.summaryUnavailable, isTrue);
    expect(cubit.costsUnavailable, isFalse);
    expect(cubit.state.result!.items.single['display_cost'], _PartialRepository.unitCost);

    repository.failSummary = false;
    repository.failCosts = true;
    await cubit.refresh();
    expect(cubit.state.result!.items.single['id'], 5);
    expect(cubit.state.result!.items.single['display_cost'], isNull);
    expect(cubit.summary, '123456789012.1234');
    expect(cubit.summaryUnavailable, isFalse);
    expect(cubit.costsUnavailable, isTrue);

    repository.failCosts = false;
    await cubit.refresh();
    expect(cubit.summaryUnavailable, isFalse);
    expect(cubit.costsUnavailable, isFalse);
  });

  test('history never requests restricted costs or exposes a cost failure', () async {
    final authorization = _Access();
    when(authorization.getMyAccess).thenAnswer((_) async => Right(_snapshot()));
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(authorization));
    await access.load();
    addTearDown(access.close);
    final repository = _PartialRepository();
    final cubit = InventoryCubit(repository, access, _lookups, FlashMessages(), variant: 2);
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state.result!.items.single['id'], 5);
    expect(cubit.summaryUnavailable, isTrue);
    expect(cubit.costsUnavailable, isFalse);
    expect(repository.costCalls, 0);
  });

  test('late supplementary failure cannot replace the current query details', () async {
    final authorization = _Access();
    when(authorization.getMyAccess).thenAnswer((_) async => Right(_snapshot(cost: true)));
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(authorization));
    await access.load();
    addTearDown(access.close);
    final repository = _PartialRepository();
    final pending = Completer<Either<Failure, Map<int, StockUnitCost>>>();
    repository.pendingCosts = pending;
    final cubit = InventoryCubit(repository, access, _lookups, FlashMessages(), variant: 2);
    addTearDown(cubit.close);

    final first = cubit.load();
    await repository.costStarted.future;
    repository.pendingCosts = null;
    repository.failSummary = false;
    repository.failCosts = false;
    await cubit.setQuery(cubit.state.query.change(direction: StockDirection.incoming));
    pending.complete(const Left(NetworkFailure()));
    await first;
    expect(cubit.summary, '123456789012.1234');
    expect(cubit.summaryUnavailable, isFalse);
    expect(cubit.costsUnavailable, isFalse);
    expect(cubit.state.result!.items.single['id'], 5);
  });

  test('history discards an in-flight cost response after scope is revoked', () async {
    final authorization = _Access();
    when(authorization.getMyAccess).thenAnswer((_) async => Right(_snapshot(cost: true)));
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(authorization));
    await access.load();
    addTearDown(access.close);
    final repository = _PartialRepository();
    final pending = Completer<Either<Failure, Map<int, StockUnitCost>>>();
    repository.pendingCosts = pending;
    final cubit = InventoryCubit(repository, access, _lookups, FlashMessages(), variant: 2);
    addTearDown(cubit.close);

    final first = cubit.load();
    await repository.costStarted.future;
    when(authorization.getMyAccess).thenAnswer((_) async => Right(_snapshot(read: false)));
    await access.load();
    pending.complete(Right({5: _PartialRepository.unitCost}));
    await first;
    expect(cubit.state.result, isNull);
    expect(cubit.state.failure, isA<PermissionFailure>());
    expect(cubit.summary, isNull);
    expect(cubit.costsUnavailable, isFalse);
  });

  for (final (width, direction, dark) in [
    (360.0, TextDirection.rtl, true),
    (1200.0, TextDirection.ltr, false),
  ]) {
    testWidgets('history partial failure and retry $width $direction', (tester) async {
      final arabic = direction == TextDirection.rtl;
      useTranslations(Locale(arabic ? 'ar' : 'en'));
      final authorization = _Access();
      when(authorization.getMyAccess).thenAnswer((_) async => Right(_snapshot(cost: true)));
      final access = AccessCubit(getMyAccess: GetMyAccessUseCase(authorization));
      await access.load();
      sl.registerFactory<FlashMessages>(FlashMessages.new);
      sl.registerSingleton<AppSettingsManager>(
        AppSettingsManager(storage: MemoryStorage()),
      );
      addTearDown(() async {
        await access.close();
        await sl.reset();
      });
      final repository = _PartialRepository()..provideCost = false;
      await pumpScreenMatrix(
        tester,
        width: width,
        direction: direction,
        dark: dark,
        home: Scaffold(body: InventoryPage(
          repository: repository,
          flashMessages: FlashMessages(),
          access: access,
          variant: 2,
        )),
      );
      final warning = find.text(arabic
          ? InventoryKeys.historyDetailsUnavailable.ar
          : InventoryKeys.historyDetailsUnavailable.en);
      expect(warning, findsOneWidget);
      expect(find.text(arabic ? InventoryKeys.purchaseIn.ar : InventoryKeys.purchaseIn.en), findsWidgets);
      final retry = find.widgetWithText(AppButton, arabic ? CommonKeys.retry.ar : CommonKeys.retry.en);
      expect(retry, findsOneWidget);
      repository.failSummary = false;
      repository.failCosts = false;
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(warning, findsNothing);
      expect(find.text(arabic ? InventoryKeys.purchaseIn.ar : InventoryKeys.purchaseIn.en), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  test(
    'selected product balances sum compatible units in the requested warehouse',
    () async {
      const lookups = StockLookups([], [
        StockVariant(1, 1, 'Small', '1', stockUnit: (id: 1, name: 'Piece')),
        StockVariant(2, 1, 'Large', '2', stockUnit: (id: 1, name: 'Piece')),
        StockVariant(3, 1, 'Box', '3', stockUnit: (id: 2, name: 'Box')),
        StockVariant(4, 1, 'Other', '4'),
      ]);
      final api = _ProductBalanceApi([
        _balanceRow(1, '9007199254740992.1', '0.75'),
        _balanceRow(2, '0.2', '0.5'),
        _balanceRow(3, '2', '0'),
        _balanceRow(4, '7', '1'),
      ]);
      final result = await InventoryRepository(api).productBalance(
        const InventoryQuery(product: 1, warehouse: 2, page: 3),
        InventoryScope(_snapshot()),
        lookups,
      );
      final balance = result.getOrElse(
        () => throw StateError('balance failed'),
      );
      expect(api.calls, 1);
      expect(balance.hasUnknownUnits, isTrue);
      expect(balance.partitions.map((entry) => entry.unit.name), [
        'Piece',
        'Box',
      ]);
      expect(balance.partitions.map((entry) => entry.available.toString()), [
        '9007199254740992.3',
        '2',
      ]);
      expect(balance.partitions.first.reserved.toString(), '1.25');
    },
  );

  test(
    'selected product balances reject unverified counts, duplicates and denied scope',
    () async {
      const query = InventoryQuery(product: 1, warehouse: 2);
      final row = _balanceRow(2, '2', '0');
      final inexact = _ProductBalanceApi([row], exact: false);
      final duplicate = _ProductBalanceApi([row, row]);
      for (final api in [inexact, duplicate]) {
        final result = await InventoryRepository(
          api,
        ).productBalance(query, InventoryScope(_snapshot()), _lookups);
        expect(result.isLeft(), isTrue);
      }
      final blocked = _ProductBalanceApi([row]);
      final result = await InventoryRepository(
        blocked,
      ).productBalance(query, InventoryScope(_snapshot(read: false)), _lookups);
      expect(
        result.fold((failure) => failure, (_) => null),
        isA<PermissionFailure>(),
      );
      expect(blocked.calls, 0);
    },
  );

  test('history reads the selected variant identity in one scoped request', () async {
    final api = _VariantApi();
    final repository = InventoryRepository(api);
    final denied = await repository.lookups(InventoryScope(_snapshot(read: false)), variant: 2);
    expect(denied.isLeft(), isTrue);
    expect(api.calls, 0);

    final result = await repository.lookups(InventoryScope(_snapshot()), variant: 2);
    final options = result.getOrElse(() => throw StateError('lookup failed'));
    expect(api.calls, 1);
    expect(options.products.single.name, 'Shirt');
    expect(options.variants.single.sku, 'SKU-2');
    expect(options.variants.single.displayName, 'Blue / Large');
  });

  test(
    'inventory search and sorting preserve warehouse scope before paging',
    () {
      final query = const InventoryQuery(
        tab: StockTab.transit,
        page: 3,
        sort: StockSort.quantity,
        ascending: false,
      ).withSearch('TR-42');
      expect(query.page, 1);
      final transit = InventoryRepository.parameters(query, [2, 3], _lookups);
      expect(transit['and'], contains('from_warehouse_id.in.(2,3)'));
      expect(transit['select'], contains('transfer_id,'));
      expect(transit['and'], contains('transfer_number.ilike."*TR-42*"'));
      expect(
        transit['order'],
        'quantity_in_transit.desc.nullslast,transfer_item_id.desc',
      );
      final history = InventoryRepository.parameters(
        const InventoryQuery(
          history: true,
          variant: 2,
          search: '42',
          direction: StockDirection.outgoing,
          sort: StockSort.date,
        ),
        [2],
        _lookups,
      );
      expect(history['direction'], 'eq.OUT');
      expect(history['or'], contains('reference_id.eq.42'));
      expect(history['warehouse_id'], 'in.(2)');
      expect(history['order'], 'movement_date.asc.nullslast,id.desc');
    },
  );

  test(
    'scope, server view and projections never expose costs without permission',
    () async {
      final scope = InventoryScope(_snapshot());
      expect(scope.ids(const InventoryQuery()), [2, 3]);
      expect(scope.ids(const InventoryQuery(damaged: true)), [3]);
      expect(scope.ids(const InventoryQuery(warehouse: 9)), isEmpty);
      expect(
        InventoryScope(_snapshot(central: true)).ids(const InventoryQuery()),
        [2, 3, 8],
      );
      final repo = _Api();
      expect(
        (await InventoryRepository(repo).costs(scope, [
          {'id': 5},
        ], () => true)).getOrElse(() => throw StateError('unexpected')),
        isEmpty,
      );
      verifyZeroInteractions(repo);
      for (final tab in StockTab.values) {
        final q = InventoryQuery(tab: tab, product: 1);
        final p = InventoryRepository.parameters(q, scope.ids(q), _lookups);
        expect(p['select'], isNot(contains('unit_cost')));
        expect(p['order'], isNotEmpty);
        if (tab == StockTab.transit) {
          expect(p['or'], contains('from_warehouse_id.in.(2,3)'));
          expect(p['variant_id'], 'in.(2)');
        } else {
          expect(p['warehouse_id'], 'in.(2,3)');
          expect(p['product_id'], 'eq.1');
        }
      }
      expect(InventoryRepository.movementColumns, isNot(contains('unit_cost')));
      expect(
        const StockVariant(
          2,
          1,
          '',
          'SKU',
          color: 'Blue',
          size: 'XL',
        ).displayName,
        'Blue / XL',
      );
      expect(
        InventoryRepository.endpoint(const InventoryQuery(tab: StockTab.low)),
        'v_low_stock',
      );
    },
  );
  testWidgets('inventory keeps its list through equivalent access refreshes', (tester) async {
    useTranslations(const Locale('en'));
    final authorization = _Access();
    when(authorization.getMyAccess).thenAnswer((_) async => Right(_snapshot()));
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(authorization));
    await access.load();
    sl.registerFactory<FlashMessages>(FlashMessages.new);
    sl.registerSingleton<AppSettingsManager>(
      AppSettingsManager(storage: MemoryStorage()),
    );
    addTearDown(() async {
      await access.close();
      await sl.reset();
    });
    final repository = _Repository();
    await pumpScreenMatrix(
      tester,
      width: 900,
      direction: TextDirection.ltr,
      dark: false,
      home: Scaffold(body: InventoryPage(
        repository: repository,
        flashMessages: FlashMessages(),
        access: access,
      )),
    );
    final list = find.byWidgetPredicate((widget) => widget is CrudListScreen);
    final original = tester.element(list);
    expect(repository.lookupCalls, 1);
    final pending = Completer<Either<Failure, AccessSnapshot>>();
    when(authorization.getMyAccess).thenAnswer((_) => pending.future);
    final refresh = access.load();
    await tester.pump();
    await tester.pump();
    expect(list, findsNothing);
    pending.complete(Right(_snapshot(unrelatedGrant: true)));
    await refresh;
    await tester.pumpAndSettle();
    expect(repository.lookupCalls, 1);
    expect(tester.element(list), same(original));

    when(authorization.getMyAccess).thenAnswer((_) async => Right(_snapshot(central: true)));
    await access.load();
    await tester.pumpAndSettle();
    expect(repository.lookupCalls, 2);
    expect(tester.element(list), isNot(same(original)));

    when(authorization.getMyAccess).thenAnswer((_) async => Right(_snapshot(read: false)));
    await access.load();
    await tester.pumpAndSettle();
    expect(list, findsNothing);
    expect(repository.lookupCalls, 2);
  });

  for (final warehouse in [2, 9]) {
    testWidgets(
      'adjustment source uses readable warehouse scope ($warehouse)',
      (tester) async {
        useTranslations(const Locale('en'));
        final repo = _Access();
        when(repo.getMyAccess).thenAnswer((_) async => Right(_snapshot()));
        final access = AccessCubit(getMyAccess: GetMyAccessUseCase(repo));
        await access.load();
        sl.registerFactory<FlashMessages>(FlashMessages.new);
        sl.registerSingleton<AppSettingsManager>(
          AppSettingsManager(storage: MemoryStorage()),
        );
        final router = GoRouter(
          initialLocation: InventoryRoutes.historyPath(2),
          routes: [
            GoRoute(
              path: InventoryRoutes.history.path,
              builder: (_, _) => Scaffold(
                body: InventoryPage(
                  repository: _Repository(adjustmentWarehouse: warehouse),
                  flashMessages: FlashMessages(),
                  access: access,
                  variant: 2,
                ),
              ),
            ),
            GoRoute(
              path: InventoryRoutes.adjustment.path,
              builder: (_, state) => Scaffold(
                body: Text('adjustment id ${state.pathParameters['id']}'),
              ),
            ),
          ],
        );
        addTearDown(() async {
          router.dispose();
          await access.close();
          await sl.reset();
        });
        setScreenSize(tester, const Size(1200, 900));
        await tester.pumpWidget(
          buildTestApp(
            router: router,
            direction: TextDirection.ltr,
            locale: const Locale('en'),
          ),
        );
        await tester.pumpAndSettle();
        final label = find.text(CountKeys.detail.en);
        final link = find.ancestor(of: label, matching: find.byType(AppButton));
        expect(label, findsOneWidget);
        if (warehouse == 2) {
          expect(link, findsOneWidget);
          await tester.tap(link);
          await tester.pumpAndSettle();
          expect(find.text('adjustment id 41'), findsOneWidget);
        } else {
          expect(link, findsNothing);
        }
      },
    );
  }

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('inventory product rollup $width $direction dark=$dark', (
          tester,
        ) async {
          final rtl = direction == TextDirection.rtl;
          final locale = Locale(rtl ? 'ar' : 'en');
          final evidence = productLineRouteEvidenceCase(
            width,
            rtl: rtl,
            dark: dark,
          );
          useTranslations(locale);
          final repo = _Access();
          when(repo.getMyAccess).thenAnswer((_) async => Right(_snapshot()));
          final access = AccessCubit(getMyAccess: GetMyAccessUseCase(repo));
          await access.load();
          final repository = _ProductBalanceRepository();
          final policyApi = width == 1200 && !rtl && !dark
              ? (ProductReorderTestApi()..version = 2)
              : null;
          if (policyApi != null) {
            sl.registerSingleton<ProductReorderRepository>(
              ProductReorderPolicyRepository(policyApi),
            );
          }
          sl.registerFactory<FlashMessages>(FlashMessages.new);
          sl.registerSingleton<AppSettingsManager>(
            AppSettingsManager(storage: MemoryStorage()),
          );
          sl.registerSingleton<ProductLineDocumentAdapter>(
            const ProductLineDocumentAdapterImpl(),
          );
          Uri? reorderLocation;
          final router = GoRouter(
            initialLocation: InventoryRoutes.balances.path,
            routes: [
              GoRoute(
                path: InventoryRoutes.balances.path,
                builder: (_, _) => Scaffold(
                  body: InventoryPage(
                    repository: repository,
                    flashMessages: FlashMessages(),
                    access: access,
                  ),
                ),
              ),
              GoRoute(
                path: ReorderRoutes.list.path,
                builder: (_, state) {
                  reorderLocation = state.uri;
                  return const Scaffold();
                },
              ),
            ],
          );
          addTearDown(() async {
            router.dispose();
            await access.close();
            await sl.reset();
          });
          setScreenSize(tester, Size(width, 900));
          await tester.pumpWidget(
            RepaintBoundary(
              key: productLineRouteEvidenceKey,
              child: buildTestApp(
                router: router,
                direction: direction,
                locale: locale,
                debugShowCheckedModeBanner: evidence == null,
                theme: dark ? AppTheme.dark() : AppTheme.light(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final filters = find.byWidgetPredicate(
            (widget) =>
                widget is AppButton && widget.labelKey == CatalogUiKeys.filters,
          );
          await tester.ensureVisible(filters);
          await tester.tap(filters);
          await tester.pumpAndSettle();
          final product = find.byWidgetPredicate(
            (widget) =>
                widget is CoreEntityPickerField<int> &&
                widget.label ==
                    (rtl ? InventoryKeys.product.ar : InventoryKeys.product.en),
          );
          final trigger = find
              .descendant(of: product, matching: find.byType(InkWell))
              .first;
          await tester.ensureVisible(trigger);
          await tester.tap(trigger);
          await tester.pumpAndSettle();
          final panel = find.byKey(
            const ValueKey<String>('app-entity-picker-panel'),
          );
          final option = find.descendant(
            of: panel,
            matching: find.widgetWithText(ListTile, _lookups.products.first.name),
          );
          expect(option, findsOneWidget);
          await tester.ensureVisible(option);
          await tester.tap(option);
          await tester.pumpAndSettle();
          final sheet = find.byType(BottomSheet);
          if (sheet.evaluate().isNotEmpty) {
            final apply = find.descendant(
              of: sheet,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is AppButton &&
                    widget.labelKey == CatalogUiKeys.apply,
              ),
            );
            await tester.ensureVisible(apply);
            await tester.tap(apply);
          } else {
            await tester.ensureVisible(filters);
            await tester.tap(filters);
          }
          await tester.pumpAndSettle();
          expect(
            repository.requests.single.product,
            _lookups.products.first.id,
          );
          final line = find.byType(ProductLine);
          expect(line, findsOneWidget);
          expect(
            find.descendant(of: line, matching: find.text('42.125')),
            findsOneWidget,
          );
          final sku = find.text('SKU: LONG-SKU-000001');
          expect(sku, findsNothing);
          if (evidence != null) {
            await tester.ensureVisible(line);
            await tester.pumpAndSettle();
            await captureProductLineEvidence(tester, 'inventory-product-balance-$evidence');
          }
          final expand = find.byTooltip(
            rtl
                ? ProductTaskKeys.expandVariants.ar
                : ProductTaskKeys.expandVariants.en,
          );
          await tester.ensureVisible(expand);
          await tester.tap(expand);
          await tester.pumpAndSettle();
          expect(sku, findsWidgets);
          if (evidence != null) {
            await tester.ensureVisible(sku.first);
            await tester.pumpAndSettle();
            await captureProductLineEvidence(
              tester,
              'inventory-product-variants-$evidence',
            );
          }
          if (policyApi != null) {
            final actions = find.byTooltip(InventoryKeys.stockActions.en);
            final policyAction = find.text(ProductReorderKeys.action.en);
            final policySheet = find.byType(WorkPanelShell);
            final selectedProduct = _lookups.products.first;

            Future<void> openActions() async {
              await tester.ensureVisible(actions);
              await tester.tap(actions);
              await tester.pumpAndSettle();
            }

            for (final missingEndpoint in [
              ApiException.notFound(errorCode: 'PGRST202'),
              null,
            ]) {
              policyApi.loadFailure = missingEndpoint;
              await openActions();
              expect(policyAction, findsOneWidget);
              await tester.tap(policyAction);
              await tester.pumpAndSettle();

              expect(policySheet, findsOneWidget);
              expect(
                find.descendant(
                  of: policySheet,
                  matching: find.text(selectedProduct.name),
                ),
                findsOneWidget,
              );
              expect(
                find.text(ProductReorderKeys.unavailable.en),
                findsOneWidget,
              );
              expect(
                tester.widget<WorkPanelShell>(policySheet).onExecute,
                isNull,
              );
              expect(policyApi.reads.last, {'product_id': selectedProduct.id});
              expect(policyApi.writes, isEmpty);

              await tester.tap(_reorderButton(WorkPanelKeys.close));
              await tester.pumpAndSettle();
              expect(policySheet, findsNothing);
            }

            expect(policyApi.reads, hasLength(2));
            await openActions();
            await tester.tap(find.text(ReorderKeys.editLevels.en));
            await tester.pumpAndSettle();
            expect(reorderLocation?.path, ReorderRoutes.list.path);
            expect(
              reorderLocation?.queryParameters['product'],
              '${_lookups.products.first.id}',
            );
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final variant in <int?>[null, 2]) {
        testWidgets('inventory $variant $width $direction', (tester) async {
          useTranslations(Locale(direction == TextDirection.rtl ? 'ar' : 'en'));
          final repo = _Access();
          when(repo.getMyAccess).thenAnswer((_) async => Right(_snapshot()));
          final access = AccessCubit(getMyAccess: GetMyAccessUseCase(repo));
          await access.load();
          sl.registerFactory<FlashMessages>(FlashMessages.new);
          sl.registerSingleton<AppSettingsManager>(
            AppSettingsManager(storage: MemoryStorage()),
          );
          addTearDown(() async {
            await access.close();
            await sl.reset();
          });
          final repository = _Repository();
          await pumpScreenMatrix(
            tester,
            width: width,
            direction: direction,
            dark: false,
            home: Scaffold(
              body: InventoryPage(
                repository: repository,
                flashMessages: FlashMessages(),
                access: access,
                variant: variant,
              ),
            ),
          );
          expect(
            find.byWidgetPredicate((w) => w is CrudListScreen),
            findsOneWidget,
          );
          expect(repository.lookupCalls, 1);
          expect(repository.lookupVariant, variant);
          if (variant == null) {
            void expectIdentity() {
              expect(find.text(_lookups.products.first.name), findsWidgets);
              expect(
                find.text(_lookups.variants.first.displayName),
                findsWidgets,
              );
              expect(find.text('SKU: LONG-SKU-000001'), findsWidgets);
            }

            expectIdentity();
            for (final key in [InventoryKeys.low, InventoryKeys.transit]) {
              final tab = find
                  .text(direction == TextDirection.rtl ? key.ar : key.en)
                  .first;
              await tester.ensureVisible(tab);
              await tester.tap(tab);
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              expectIdentity();
            }
          }
        });
      }
    }
  }
}
