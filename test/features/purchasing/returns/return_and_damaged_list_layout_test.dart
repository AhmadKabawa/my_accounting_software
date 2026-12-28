import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/app_settings_manager.dart';
import 'package:accounting_software/app/features/inventory/damaged/data/damaged_repository.dart';
import 'package:accounting_software/app/features/inventory/damaged/domain/damaged_stock.dart';
import 'package:accounting_software/app/features/inventory/damaged/presentation/damaged_page.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_models.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_supplier_lookup_cubit.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/purchase_return.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/return_access.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/return_draft.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/return_query.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/pages/return_list_page.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/localized_app.dart';
import '../../../helpers/screen_matrix.dart';
import 'return_fixture.dart';

class _Access extends Mock implements AccessRepository {}

class _Settings extends Mock implements AppSettingsManager {}

class _PurchaseReferences extends Fake
    implements PurchaseInvoiceReferenceRepository {
  @override
  Future<Either<Failure, PaginatedResult<PurchaseSupplierOption>>> suppliers({
    required String search,
    required int page,
    Set<int> currencyIds = const {},
    bool includeInactive = false,
  }) async => Right(
    PaginatedResult(
      items: const [],
      totalCount: 0,
      currentPage: page,
      totalPages: 1,
    ),
  );
}

class _Returns extends ReturnRepositoryFake {
  int listCalls = 0;

  _Returns() {
    savedDraft = ReturnDraft(
      date: DateTime.utc(2026, 12, 28),
      requestId: ReturnDraft.newRequestId(),
      warehouse: 2,
      reason: 'Damaged',
      quantities: const {10: '1'},
    );
  }

  @override
  Future<PaginatedResult<PurchaseReturn>> list(
    ReturnQuery q,
    ReturnAccess access, {
<<<<<<< HEAD
    CancelToken? token,
  }) async {
    listCalls++;
    return PaginatedResult(
      items: [await detail(7, access)],
      totalCount: 1,
      currentPage: q.page,
      totalPages: 1,
    );
  }
=======
    Future<void>? cancelled,
  }) async => PaginatedResult(
    items: [await detail(7, access)],
    totalCount: 1,
    currentPage: q.page,
    totalPages: 1,
  );
>>>>>>> 328da252d (refactor(inventory): use domain contracts for returns and damaged stock)

  @override
  Future<int?> count(ReturnQuery q, ReturnAccess access) async => 1;
}

class _Damaged extends DamagedRepository {
  _Damaged() : super(ReturnApiFake());
  int listCalls = 0;

  @override
  Future<PaginatedResult<DamagedStock>> list(
    DamagedQuery query,
    InventoryScope scope, {
<<<<<<< HEAD
    CancelToken? token,
  }) async {
    listCalls++;
    return PaginatedResult(
=======
    Future<void>? cancelled,
  }) async => PaginatedResult(
>>>>>>> 328da252d (refactor(inventory): use domain contracts for returns and damaged stock)
    items: [
      DamagedStock(
        variant: 20,
        warehouse: 2,
        branch: 1,
        sku: 'SKU-20',
        product: 'Coat',
        variantName: 'Blue / M',
        warehouseName: 'Damaged warehouse',
        color: 'Blue',
        size: 'M',
        available: Decimal.one,
      ),
    ],
    totalCount: 1,
    currentPage: query.page,
    totalPages: 1,
    );
  }

  @override
  Future<int?> count(DamagedQuery query, InventoryScope scope) async => 1;
}

void main() {
  for (final damaged in [false, true]) {
    testWidgets('equivalent access keeps the scoped list (damaged=$damaged)', (tester) async {
      useTranslations(const Locale('en'));
      final authorization = _Access();
      when(authorization.getMyAccess).thenAnswer((_) async => Right(returnSnapshot()));
      final access = AccessCubit(getMyAccess: GetMyAccessUseCase(authorization));
      await access.load();
      final settings = _Settings();
      when(() => settings.getViewMode(any(), deviceClass: any(named: 'deviceClass')))
          .thenAnswer((_) async => 'table');
      sl.registerSingleton<AppSettingsManager>(settings);
      sl.registerFactory(() => PurchaseSupplierLookupCubit(
        repository: _PurchaseReferences(), canRead: () => true,
      ));
      addTearDown(() async {
        await access.close();
        await sl.reset();
      });
      final returns = _Returns();
      final stock = _Damaged();
      final messages = FlashMessages();
      await pumpScreenMatrix(
        tester,
        width: 900,
        direction: TextDirection.ltr,
        dark: false,
        home: BlocProvider.value(
          value: access,
          child: Scaffold(body: damaged
              ? DamagedPage(repository: stock, access: access, messages: messages, query: const DamagedQuery())
              : ReturnListPage(repository: returns, access: access, messages: messages, query: const ReturnQuery())),
        ),
      );
      final list = find.byWidgetPredicate((widget) => widget is CrudListScreen);
      final original = tester.element(list);
      int requests() => damaged ? stock.listCalls : returns.listCalls;
      final initialRequests = requests();
      expect(initialRequests, greaterThan(0));
      when(authorization.getMyAccess).thenAnswer((_) async => Right(returnSnapshot(
        permissions: {...returnPermissions, const Permission('sales.view')},
      )));
      await access.retry();
      await tester.pumpAndSettle();
      expect(requests(), initialRequests);
      expect(tester.element(list), same(original));

      when(authorization.getMyAccess).thenAnswer((_) async => Right(returnSnapshot(permissions: const {})));
      await access.retry();
      await tester.pumpAndSettle();
      expect(list, findsNothing);
      expect(requests(), initialRequests);
    });
  }

  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('returns and damaged lists $width $direction dark=$dark', (
          tester,
        ) async {
          useTranslations(Locale(direction == TextDirection.rtl ? 'ar' : 'en'));
          final repo = _Access();
          when(repo.getMyAccess).thenAnswer(
            (_) async => Right(
              returnSnapshot(
                permissions: {
                  ...returnPermissions,
                  const Permission('inventory.adjust'),
                  const Permission('inventory.transfer'),
                },
              ),
            ),
          );
          final access = AccessCubit(getMyAccess: GetMyAccessUseCase(repo));
          await access.load();
          final settings = _Settings();
          when(
            () => settings.getViewMode(
              any(),
              deviceClass: any(named: 'deviceClass'),
            ),
          ).thenAnswer((_) async => width == 360 ? 'cards' : 'table');
          sl.registerSingleton<AppSettingsManager>(settings);
          sl.registerFactory(
            () => PurchaseSupplierLookupCubit(
              repository: _PurchaseReferences(),
              canRead: () => true,
            ),
          );
          addTearDown(() async {
            await access.close();
            await sl.reset();
          });
          final originalErrorHandler = FlutterError.onError;
          FlutterError.onError = (details) {
            FlutterError.presentError(details);
            originalErrorHandler?.call(details);
          };
          try {
            for (final screen in [
              ReturnListPage(
                repository: _Returns(),
                access: access,
                messages: FlashMessages(),
                query: const ReturnQuery(),
              ),
              DamagedPage(
                repository: _Damaged(),
                access: access,
                messages: FlashMessages(),
                query: const DamagedQuery(),
              ),
            ]) {
              await pumpScreenMatrix(
                tester,
                width: width,
                direction: direction,
                dark: dark,
                home: BlocProvider.value(
                  value: access,
                  child: Scaffold(body: screen),
                ),
              );
              expect(
                find.byWidgetPredicate((widget) => widget is CrudListScreen),
                findsOneWidget,
              );
              expect(
                find.text(screen is ReturnListPage ? 'RET-7' : 'Coat'),
                findsWidgets,
              );
              expect(tester.takeException(), isNull);
            }
          } finally {
            FlutterError.onError = originalErrorHandler;
          }
        });
      }
    }
  }
}
