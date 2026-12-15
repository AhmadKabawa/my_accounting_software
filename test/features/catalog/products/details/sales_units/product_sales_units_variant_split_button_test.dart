import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_variant_split_button.dart';
import '../../../../../helpers/localized_app.dart';

class _FakeAccessRepository implements AccessRepository {
  _FakeAccessRepository(this.result);

  Either<Failure, AccessSnapshot> result;

  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => result;
}

AccessSnapshot _snapshot(Set<Permission> permissions) => AccessSnapshot(
  userId: 'test-user',
  username: 'test',
  email: null,
  isSuperAdmin: false,
  roles: const [],
  permissions: permissions,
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
);

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  late AccessCubit accessCubit;
  late _FakeAccessRepository accessRepository;

  setUp(() async {
    await sl.reset();
    accessRepository = _FakeAccessRepository(Left(NetworkFailure()));
    accessCubit = AccessCubit(
      getMyAccess: GetMyAccessUseCase(accessRepository),
    );
    sl.registerSingleton<AccessCubit>(accessCubit);
  });

  tearDown(() async {
    await sl.reset();
    await accessCubit.close();
  });

  ProductDetailsScope createScope({
    required bool canManage,
    bool readOnly = false,
  }) {
    final registry = ProductDraftRegistry();
    final scope = ProductDetailsScope(
      productId: 7,
      readOnly: readOnly,
      canManage: canManage,
      registry: registry,
    );
    addTearDown(() {
      scope.dispose();
      registry.dispose();
    });
    return scope;
  }

  testWidgets('read-only scope disables variant creation and hides mutation actions', (
    tester,
  ) async {
    final scope = createScope(canManage: true, readOnly: true);

    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductSalesUnitsVariantSplitButton(
            scope: scope,
            variants: null,
          ),
        ),
      ),
    );

    final splitButton = tester.widget<AppSplitButton>(
      find.byType(AppSplitButton),
    );
    expect(splitButton.onPressed, isNull);
    expect(splitButton.entries, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pricing permission exposes navigation without catalog mutations', (
    tester,
  ) async {
    accessRepository.result = Right(
      _snapshot(const {Permission('pricing.manage')}),
    );
    await accessCubit.load();

    final scope = createScope(canManage: false);
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductSalesUnitsVariantSplitButton(
            scope: scope,
            variants: null,
          ),
        ),
      ),
    );

    final splitButton = tester.widget<AppSplitButton>(
      find.byType(AppSplitButton),
    );
    expect(splitButton.onPressed, isNull);
    expect(
      splitButton.entries.map((entry) => entry.label).toList(),
      contains(SalesUnitsKeys.tabPrice),
    );
    expect(
      splitButton.entries.map((entry) => entry.label).toList(),
      isNot(contains(SalesUnitsKeys.addNewVariant)),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('cost viewers can navigate to pricing without mutation actions', (
    tester,
  ) async {
    accessRepository.result = Right(
      _snapshot(const {Permission('costs.view')}),
    );
    await accessCubit.load();

    final scope = createScope(canManage: false, readOnly: true);
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductSalesUnitsVariantSplitButton(
            scope: scope,
            variants: null,
          ),
        ),
      ),
    );

    final splitButton = tester.widget<AppSplitButton>(
      find.byType(AppSplitButton),
    );
    expect(splitButton.onPressed, isNull);
    expect(
      splitButton.entries.map((entry) => entry.label).toList(),
      [SalesUnitsKeys.tabPrice],
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('read-only scope retains permitted pricing navigation only', (
    tester,
  ) async {
    accessRepository.result = Right(
      _snapshot(const {
        Permission('pricing.manage'),
        Permission('costs.manage'),
      }),
    );
    await accessCubit.load();

    final scope = createScope(canManage: true, readOnly: true);
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: ProductSalesUnitsVariantSplitButton(
            scope: scope,
            variants: null,
          ),
        ),
      ),
    );

    final splitButton = tester.widget<AppSplitButton>(
      find.byType(AppSplitButton),
    );
    expect(splitButton.onPressed, isNull);
    expect(
      splitButton.entries.map((entry) => entry.label).toList(),
      [SalesUnitsKeys.tabPrice],
    );
    expect(tester.takeException(), isNull);
  });
}
