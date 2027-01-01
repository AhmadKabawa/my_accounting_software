import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:dio/dio.dart' show Options, CancelToken;
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_document_adapter_impl.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/platform/scan/adapters/keyboard_only_scan_service.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/inventory/adjustments/data/count_repository.dart';
import 'package:accounting_software/app/features/inventory/adjustments/domain/stock_adjustment.dart';
import 'package:accounting_software/app/features/inventory/adjustments/presentation/count_document_page.dart';
import 'package:accounting_software/app/features/inventory/adjustments/presentation/count_editor_page.dart';
import 'package:accounting_software/app/features/inventory/damaged/domain/damaged_stock.dart';
import 'package:accounting_software/app/features/inventory/damaged/presentation/damaged_actions.dart';
import 'package:accounting_software/app/features/inventory/damaged/presentation/damaged_keys.dart';
import 'package:accounting_software/app/features/inventory/presentation/routing/inventory_routes.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart' show Mock, when;

import '../../../helpers/localized_app.dart';
import '../../purchasing/returns/return_fixture.dart';

class _Access extends Mock implements AccessRepository {}

class _PickerApi extends Fake implements IApiClient {
  @override
  Future<ApiResult<T>> post<T>(
    AppEndpoint endpoint, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    expect(endpoint.toStringPath(), endsWith('/search_inventory_picker_variants'));
    expect((data as Map)['p_warehouse_id'], 2);
    return ApiSuccess(fromJsonList!([
      <String, dynamic>{
        'id': 20,
        'product_id': 30,
        'product_name': 'Damaged product',
        'sku': 'B-M',
        'variant_name': 'Blue / M',
        'is_active': true,
      },
    ]));
  }
}

class _CountRepository extends CountRepository {
  _CountRepository() : super(_PickerApi());

  @override
  Future<Either<Failure, List<CountRow>>> all(
    String table,
    Map<String, dynamic> params,
  ) async => Right(switch (table) {
    'products' => [
      {'id': 30, 'name': 'Damaged product'},
    ],
    'product_variants' => [
      {
        'id': 20,
        'product_id': 30,
        'sku': 'B-M',
        'variant_name': 'Blue / M',
        'is_active': true,
      },
    ],
    _ => [],
  });

  @override
  Future<Either<Failure, Map<int, Decimal>>> balances(
    int warehouse,
    CountScope scope,
  ) async => Right({20: Decimal.fromInt(3)});
}

void main() {
  final row = DamagedStock(
    variant: 20,
    warehouse: 2,
    branch: 1,
    product: 'Damaged product',
    sku: 'B-M',
    variantName: 'Blue / M',
    warehouseName: 'Damaged warehouse',
    available: Decimal.one,
  );
  const allowed = {
    ...returnPermissions,
    Permission('inventory.adjust'),
    Permission('inventory.transfer'),
  };

  test(
    'each disposition has its own permission and preserves the opening context',
    () {
      final actions = damagedActions(row, returnSnapshot(permissions: allowed));
      expect(actions.map((a) => a.label), [
        DamagedKeys.dispose,
        DamagedKeys.returnSupplier,
        DamagedKeys.resell,
      ]);
      expect(Uri.parse(actions[0].path).queryParameters, {
        'warehouse': '2',
        'variant': '20',
        'reason': 'DAMAGE',
      });
      expect(Uri.parse(actions[1].path).queryParameters, {
        'warehouse': '2',
        'variant': '20',
      });
      expect(Uri.parse(actions[2].path).queryParameters, {
        'from': '2',
        'variant': '20',
      });
      expect(actions.every((a) => a.enabled), isTrue);
      expect(
        damagedActions(
          row,
          returnSnapshot(permissions: const {Permission('inventory.view')}),
        ),
        isEmpty,
      );
      expect(
        damagedActions(
          row,
          returnSnapshot(permissions: allowed, operate: false),
        ).every((a) => !a.enabled),
        isTrue,
      );
    },
  );

  testWidgets(
    'the damaged link seeds the opened adjustment editor with the variant and DAMAGE',
    (tester) async {
      useTranslations(const Locale('en'));
      final repo = _Access();
      when(
        repo.getMyAccess,
      ).thenAnswer((_) async => Right(returnSnapshot(permissions: allowed)));
      final access = AccessCubit(getMyAccess: GetMyAccessUseCase(repo));
      await access.load();
      sl.registerSingleton<ScanService>(const KeyboardOnlyScanService());
      sl.registerSingleton<ProductLineDocumentAdapter>(
        const ProductLineDocumentAdapterImpl(),
      );
      final link = damagedActions(
        row,
        returnSnapshot(permissions: allowed),
      ).first.path;
      final router = GoRouter(
        initialLocation: link,
        routes: [
          GoRoute(
            path: InventoryRoutes.newAdjustment.path,
            builder: (_, route) => Scaffold(
              body: CountDocumentPage.fromCreateRoute(
                route,
                repository: _CountRepository(),
                access: access,
                messages: FlashMessages(),
              ),
            ),
          ),
        ],
      );
      addTearDown(() async {
        router.dispose();
        await access.close();
        await sl.reset();
      });
      await tester.pumpWidget(buildTestApp(router: router));
      await tester.pumpAndSettle();
      final editor = tester
          .widget<CountEditorPage>(find.byType(CountEditorPage))
          .editor;
      expect(editor.draft.warehouse, 2);
      expect(editor.draft.reason, CountReason.damage);
      expect(editor.draft.lines.keys, [20]);
      expect(editor.draft.lines[20]?.expected, Decimal.fromInt(3));
      expect(editor.draft.lines[20]?.counted, isNull);
      expect(tester.takeException(), isNull);
    },
  );
}
