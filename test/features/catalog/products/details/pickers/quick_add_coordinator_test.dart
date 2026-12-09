import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_page.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/catalog_lookup_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/quick_add_coordinator.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/product_details_quick_add.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import '../../../../../helpers/localized_app.dart';

class _LookupRepository implements CatalogLookupRepository {
  @override
  Future<Either<Failure, List<CatalogLookup>>> getLookup(
    CatalogLookupKind kind, {
    bool activeOnly = true,
  }) async => const Right([CatalogLookup(id: 12, name: 'New country')]);

  @override
  Future<Either<Failure, CatalogLookup?>> getLookupById(
    CatalogLookupKind kind,
    int id,
  ) async => id == 12
      ? const Right(CatalogLookup(id: 12, name: 'New country'))
      : const Right(null);

  @override
  Future<Either<Failure, LookupPage>> searchLookup(
    CatalogLookupKind kind,
    LookupQuery query,
  ) async => Right(LookupPage(items: [], totalCount: 0, page: 1, pageSize: 25));
}

class _AccessRepository implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: 'test-user',
      username: 'Test',
      email: null,
      isSuperAdmin: false,
      roles: const [],
      permissions: {Permissions.masterData.manage},
      branches: const [
        AccessBranch(
          id: 1,
          code: 'MAIN',
          name: 'Main',
          canView: true,
          canOperate: true,
        ),
      ],
      warehouses: const [],
      posTerminals: const [],
    ),
  );
}

Future<void> _grantMasterDataPermission() async {
  final access = AccessCubit(
    getMyAccess: GetMyAccessUseCase(_AccessRepository()),
  );
  await access.load();
  sl.registerSingleton<AccessCubit>(access);
}

void main() {
  test(
    'maps only lookup kinds with a complete editor to the shared Core launcher',
    () async {
      final launched = <QuickCreateKind>[];
      final coordinator = QuickAddCoordinator(
        canManage: true,
        launcher: _Launcher((kind) async {
          launched.add(kind);
          return 1;
        }),
        refreshAfterReturn: () async {},
      );
      for (final kind in CatalogLookupKind.values) {
        await coordinator.add(kind);
      }
      expect(launched, [
        QuickCreateKind.productType,
        QuickCreateKind.brand,
        QuickCreateKind.country,
        QuickCreateKind.category,
        QuickCreateKind.gender,
        QuickCreateKind.color,
        QuickCreateKind.unit,
        QuickCreateKind.ageGroup,
        QuickCreateKind.season,
        QuickCreateKind.collection,
        QuickCreateKind.sport,
        QuickCreateKind.tag,
        QuickCreateKind.material,
        QuickCreateKind.fabricType,
        QuickCreateKind.careInstruction,
      ]);
    },
  );

  test('does not expose quick add without catalog.manage', () async {
    var launched = false;
    final coordinator = QuickAddCoordinator(
      canManage: false,
      launcher: _Launcher((_) async {
        launched = true;
        return 12;
      }),
      refreshAfterReturn: () async {},
    );
    expect(await coordinator.add(CatalogLookupKind.brands), isNull);
    expect(launched, isFalse);
  });

  test('does not navigate away when the Core dialog is unavailable', () async {
    var refreshed = false;
    final coordinator = QuickAddCoordinator(
      canManage: true,
      launcher: null,
      refreshAfterReturn: () async => refreshed = true,
    );
    expect(await coordinator.add(CatalogLookupKind.brands), isNull);
    expect(refreshed, isFalse);
  });

  test('refreshes options after a successful Core creation', () async {
    var refreshed = false;
    final coordinator = QuickAddCoordinator(
      canManage: true,
      launcher: _Launcher((_) async => 12),
      refreshAfterReturn: () async => refreshed = true,
    );
    expect(await coordinator.add(CatalogLookupKind.brands), 12);
    expect(refreshed, isTrue);
  });

  testWidgets('entity picker launcher refreshes and selects created lookup', (
    tester,
  ) async {
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(900, 1000));
    await sl.reset();
    sl.registerSingleton<QuickCreateLauncher>(
      _Launcher((kind) async {
        expect(kind, QuickCreateKind.country);
        return 12;
      }),
    );
    await _grantMasterDataPermission();
    final repository = _LookupRepository();
    final cubit = LookupPickerCubit(
      kind: CatalogLookupKind.countries,
      searchLookup: SearchCatalogLookupUseCase(repository),
      getLookup: GetCatalogLookupUseCase(repository),
    );
    addTearDown(() async {
      await cubit.close();
      await sl.reset();
    });
    List<int>? selected;
    final quickAdd = ProductDetailsQuickAdd.quickAdd(
      label: 'Add country',
      kind: CatalogLookupKind.countries,
      cubit: cubit,
    );

    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: AppEntityPicker<int>(
            options: const [],
            label: 'Country',
            quickAdd: quickAdd,
            canQuickAdd: quickAdd != null,
            onChanged: (values) => selected = values,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'New country');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add country: New country'));
    await tester.pumpAndSettle();

    expect(
      cubit.state.items,
      contains(const CatalogLookup(id: 12, name: 'New country')),
    );
    expect(selected, [12]);
  });
}

class _Launcher implements QuickCreateLauncher {
  _Launcher(this.onLaunch);
  final Future<int?> Function(QuickCreateKind kind) onLaunch;
  @override
  Future<int?> launch(QuickCreateKind kind, {String? initialName}) =>
      onLaunch(kind);
}
